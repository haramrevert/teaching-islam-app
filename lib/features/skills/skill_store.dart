import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../practice/question.dart';

/// What a learner of a language can be good at. Each has its own level.
enum Skill {
  reading('Reading'),
  writing('Writing'),
  listening('Listening'),
  speaking('Speaking');

  const Skill(this.label);

  final String label;
}

/// How far the learner is in one skill.
class SkillLevel {
  const SkillLevel(this.right);

  /// Different questions of this skill answered right, and exercises done, at least once.
  final int right;

  /// Questions needed for [level]: 5, 15, 30, 50, 75, ... Each level asks for five more
  /// than the one before it.
  static int needed(int level) => 5 * level * (level + 1) ~/ 2;

  int get level {
    var n = 0;
    while (right >= needed(n + 1)) {
      n++;
    }
    return n;
  }

  /// Whether the learner has answered anything of this skill right.
  bool get started => right > 0;

  /// Right answers still missing for the next level.
  int get toNext => needed(level + 1) - right;

  /// How much of the way from this level to the next is done, 0 to 1.
  double get progress =>
      (right - needed(level)) / (needed(level + 1) - needed(level));
}

/// The learner's Arabic skills: which questions they have answered right, which tests they
/// put off for later, and which kinds of test they switched off. Kept on the phone only.
class SkillStore extends ChangeNotifier {
  static const _key = 'skills.v1';

  final Map<Skill, Set<String>> _right = {for (final s in Skill.values) s: {}};
  final Set<String> _postponed = {};
  final Set<QuestionKind> _off = {};
  bool _phoneKeyboard = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    _clear();
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final right = json['right'] as Map<String, dynamic>;
        for (final s in Skill.values) {
          _right[s]!.addAll(((right[s.name] as List?) ?? const []).cast());
        }
        _postponed.addAll((json['postponed'] as List).cast());
        final off = (json['off'] as List).cast<String>();
        _off.addAll(QuestionKind.values.where((k) => off.contains(k.name)));
        _phoneKeyboard = json['phoneKeyboard'] as bool;
      } catch (_) {
        // A damaged store is dropped rather than blocking the app.
        _clear();
      }
    }
    notifyListeners();
  }

  void _clear() {
    for (final s in _right.values) {
      s.clear();
    }
    _postponed.clear();
    _off.clear();
    _phoneKeyboard = false;
  }

  Future<void> _changed() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        'right': {for (final e in _right.entries) e.key.name: e.value.toList()},
        'postponed': _postponed.toList(),
        'off': [for (final k in _off) k.name],
        'phoneKeyboard': _phoneKeyboard,
      }),
    );
  }

  SkillLevel levelOf(Skill skill) => SkillLevel(_right[skill]!.length);

  /// Ids of the tests put off for later, oldest first.
  List<String> get postponed => List.unmodifiable(_postponed);

  bool isOff(QuestionKind kind) => _off.contains(kind);

  Future<void> setOff(QuestionKind kind, {required bool off}) {
    off ? _off.add(kind) : _off.remove(kind);
    return _changed();
  }

  /// Whether typing is done with the phone's own keyboard instead of the app's.
  bool get phoneKeyboard => _phoneKeyboard;

  Future<void> setPhoneKeyboard(bool value) {
    _phoneKeyboard = value;
    return _changed();
  }

  Future<void> postpone(Question q) {
    _postponed.add(q.id);
    return _changed();
  }

  /// Records an answer to a question of the Arabic section.
  Future<void> record(Question q, {required bool right}) {
    _postponed.remove(q.id);
    if (right) _right[q.skill]!.add(q.id);
    return _changed();
  }

  /// Counts an exercise that is not a question, such as a letter traced in all its shapes.
  Future<void> practised(Skill skill, String id) {
    if (!_right[skill]!.add(id)) return Future.value();
    return _changed();
  }

  /// Whether [q] should be left out of checks and reviews because its kind is switched off.
  bool leavesOut(Question q) => _off.contains(q.kind);

  /// Whether [q] should stay out of the daily review for now.
  bool hides(Question q) => leavesOut(q) || _postponed.contains(q.id);

  Future<void> reset() {
    _clear();
    return _changed();
  }
}

class SkillScope extends InheritedNotifier<SkillStore> {
  const SkillScope({super.key, required SkillStore store, required super.child})
    : super(notifier: store);

  static SkillStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SkillScope>()?.notifier;
}
