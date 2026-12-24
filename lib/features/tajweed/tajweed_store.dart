import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rules.dart';

/// How well the learner knows each rule: the last ten answers. Saved on the phone.
class TajweedStore extends ChangeNotifier {
  static final TajweedStore shared = TajweedStore();

  static const _key = 'tajweed.answers';
  static const _kept = 10;

  final Map<TajweedRule, List<bool>> _answers = {};
  bool isLoaded = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _answers.clear();
    isLoaded = true;
    final saved = p.getString(_key);
    if (saved == null) return;
    (jsonDecode(saved) as Map<String, dynamic>).forEach((name, value) {
      final rule = TajweedRule.values.asNameMap()[name];
      if (rule == null) return; // a rule from another version of the app
      _answers[rule] = [for (final c in (value as String).split('')) c == '1'];
    });
    notifyListeners();
  }

  /// Forgets every answer.
  Future<void> reset() async {
    _answers.clear();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }

  int asked(TajweedRule rule) => _answers[rule]?.length ?? 0;

  int right(TajweedRule rule) =>
      _answers[rule]?.where((right) => right).length ?? 0;

  /// Eight of the last ten answers were right.
  bool knows(TajweedRule rule) => asked(rule) == _kept && right(rule) >= 8;

  /// How much a rule needs practice, from 1 (knows it) to 5 (new, or all wrong).
  int need(TajweedRule rule) =>
      asked(rule) == 0 ? 5 : 1 + (4 * (1 - right(rule) / asked(rule))).round();

  Future<void> answer(TajweedRule rule, {required bool right}) async {
    final list = _answers.putIfAbsent(rule, () => [])..add(right);
    if (list.length > _kept) list.removeAt(0);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        for (final e in _answers.entries)
          e.key.name: e.value.map((r) => r ? '1' : '0').join(),
      }),
    );
  }
}
