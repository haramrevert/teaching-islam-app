import 'dart:math';

import 'rules.dart';
import 'tajweed_data.dart';

enum DrillKind {
  /// A letter is marked: which rule is it?
  name,

  /// A letter is marked: what does the reciter do?
  action,

  /// A rule is named: tap a word where it happens.
  find,
}

/// One exercise on a real verse.
class Drill {
  const Drill({
    required this.kind,
    required this.rule,
    required this.verse,
    required this.mark,
    required this.options,
    required this.from,
    required this.to,
  });

  final DrillKind kind;
  final TajweedRule rule;
  final MarkedVerse verse;

  /// The place that is asked about. For [DrillKind.find] one of the right places.
  final TajweedMark mark;

  /// The rules to choose from. Empty for [DrillKind.find].
  final List<TajweedRule> options;

  /// The words of the verse that are shown.
  final int from;
  final int to;

  bool isRightWord(int word) =>
      verse.words[word].marks.any((m) => m.rule == rule);
}

/// Makes exercises from the verses of the Quran.
class DrillMaker {
  DrillMaker(this.data, {Random? random}) : _random = random ?? Random();

  final TajweedData data;
  final Random _random;

  /// Longer verses are cut to about this many words around the marked place.
  static const window = 9;

  /// Exercises on [rules], more of those with a higher [need], of the kinds [among]. No verse
  /// comes twice.
  List<Drill> make(
    List<TajweedRule> rules,
    int count, {
    int Function(TajweedRule rule)? need,
    List<DrillKind> among = DrillKind.values,
  }) {
    final out = <Drill>[];
    final used = <String>{};
    final queue = <TajweedRule>[];
    while (out.length < count) {
      if (queue.isEmpty) queue.addAll(_round(rules, need));
      final rule = queue.removeLast();
      // With one rule only, naming it would be no question.
      final kinds = rules.length == 1 && among.contains(DrillKind.find)
          ? [DrillKind.find]
          : (among.toList()..shuffle(_random));
      for (final kind in kinds) {
        final drill = _drill(rule, kind, used);
        if (drill != null) {
          used.add(drill.verse.verse.ref);
          out.add(drill);
          break;
        }
      }
    }
    return out;
  }

  /// Every rule once, and the ones that need it again, in a mixed order.
  List<TajweedRule> _round(
    List<TajweedRule> rules,
    int Function(TajweedRule rule)? need,
  ) => [
    for (final r in rules) ...[r, if ((need?.call(r) ?? 1) >= 4) r],
  ]..shuffle(_random);

  Drill? _drill(TajweedRule rule, DrillKind kind, Set<String> used) {
    final refs = data.versesWith[rule]!;
    for (var attempt = 0; attempt < 60; attempt++) {
      final ref = refs[_random.nextInt(refs.length)];
      if (used.contains(ref)) continue;
      final verse = data.verse(ref);
      final marks = [
        for (final m in verse.marks)
          if (m.rule == rule && _alone(verse, m)) m,
      ];
      if (marks.isEmpty) continue;
      final mark = marks[_random.nextInt(marks.length)];
      final (from, to) = _window(verse, verse.wordOf(mark));
      if (kind == DrillKind.find) {
        if (to - from < 3 || !_clearCut(verse, rule, from, to)) continue;
        // The word that decides whether the last one is right must be in sight.
        if (to < verse.words.length &&
            verse.words[to - 1].marks.any((m) => m.rule == rule)) {
          continue;
        }
        final right = [
          for (var i = from; i < to; i++)
            if (verse.words[i].marks.any((m) => m.rule == rule)) i,
        ];
        // With too many right words, a guess would do.
        if (right.length * 3 > to - from) continue;
      }
      return Drill(
        kind: kind,
        rule: rule,
        verse: verse,
        mark: mark,
        options: kind == DrillKind.find ? const [] : _options(rule),
        from: from,
        to: to,
      );
    }
    return null;
  }

  /// Only one rule on this letter, so that the question has one answer.
  bool _alone(MarkedVerse verse, TajweedMark mark) => !verse.marks.any(
    (m) => m != mark && m.start < mark.end && mark.start < m.end,
  );

  /// Leaves out verses with a word that is close to the rule but not marked: an r that may
  /// be read both ways, or a doubled n or m that comes from a merging.
  bool _clearCut(MarkedVerse verse, TajweedRule rule, int from, int to) {
    for (var i = from; i < to; i++) {
      final w = verse.words[i];
      int count(TajweedRule r) => w.marks.where((m) => m.rule == r).length;
      if (rule == TajweedRule.raHeavy || rule == TajweedRule.raLight) {
        final letters = 'ر'.allMatches(w.text).length;
        final marked = count(TajweedRule.raHeavy) + count(TajweedRule.raLight);
        if (letters != marked) return false;
      }
      if (rule == TajweedRule.ghunna) {
        final doubled = RegExp('[نم][\u064b-\u0650]*\u0651');
        if (doubled.allMatches(w.text).length != count(rule)) return false;
      }
    }
    return true;
  }

  /// Keeps the word before and the word after in sight: the rules depend on them.
  (int, int) _window(MarkedVerse verse, int word) {
    final n = verse.words.length;
    if (n <= window + 3) return (0, n);
    final before = 1 + _random.nextInt(window - 2);
    final from = max(0, min(word - before, n - window));
    return (from, from + window);
  }

  /// Other rules of the same group first: telling those apart is the hard part.
  List<TajweedRule> _options(TajweedRule rule) {
    final options = {rule, ...rule.group.rules};
    if (rule.group == RuleGroup.weight) {
      // Heavy or light: the letter itself rules out the other two.
      final isR = rule == TajweedRule.raHeavy || rule == TajweedRule.raLight;
      return isR
          ? [TajweedRule.raHeavy, TajweedRule.raLight]
          : [TajweedRule.lamHeavy, TajweedRule.lamLight];
    }
    final others =
        TajweedRule.values
            .where((r) => r.group != rule.group && r.group != RuleGroup.weight)
            .toList()
          ..shuffle(_random);
    while (options.length < 4) {
      options.add(others.removeLast());
    }
    return TajweedRule.values.where(options.contains).toList();
  }
}
