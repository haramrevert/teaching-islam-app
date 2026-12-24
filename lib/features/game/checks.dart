import 'dart:math';

import '../../data/content_repository.dart';
import '../practice/question.dart';
import 'game_sync.dart';
import 'skill_tree.dart';

/// Questions in a check after one lesson, and in the mixed test of a branch.
const checkLength = 8;
const branchTestLength = 12;

/// In a branch test, at least this many questions come from topics passed in other
/// branches, when there are any; more when the branch itself has too few.
const _olderInBranchTest = 4;

/// Builds the sets of questions that decide whether a step is passed.
class CheckBuilder {
  CheckBuilder(this.content, this.bank, {Random? random})
    : _random = random ?? Random();

  final ContentRepository content;
  final QuestionBank bank;
  final Random _random;

  /// Questions of the last check on each topic, so that a retry can use others.
  static final Map<String, Set<String>> _lastAsked = {};

  /// Whether a topic has anything to ask. A lesson without questions is passed by reading.
  bool hasQuestions(String lessonId) => _pool(lessonId).isNotEmpty;

  /// How many questions the check of one lesson will have.
  int lengthFor(String lessonId) => min(checkLength, _pool(lessonId).length);

  /// The check after one lesson.
  List<Question> forTopic(String lessonId) {
    final picked = _pick(lessonId, checkLength);
    _lastAsked[lessonId] = {for (final q in picked) q.id};
    return picked..shuffle(_random);
  }

  /// A test on several topics at once, to skip ahead to a later one: two to four questions
  /// each, fewer per topic when there are many.
  List<Question> forSkip(List<String> lessonIds) {
    final each = switch (lessonIds.length) {
      1 => checkLength,
      2 || 3 => 4,
      4 || 5 => 3,
      _ => 2,
    };
    return _spread(lessonIds, each * lessonIds.length);
  }

  /// The mixed test of a branch: its own topics, and some from older topics.
  List<Question> forBranch(TreeBranch branch, {required Set<String> passed}) {
    final own = [for (final t in branch.written) t.id];
    final older = [
      for (final id in passed)
        if (!own.contains(id) && _isLesson(id)) id,
    ]..shuffle(_random);
    final seen = <String>{};
    final mine = _spread(
      own,
      branchTestLength - (older.isEmpty ? 0 : _olderInBranchTest),
      seen: seen,
    );
    final old = _spread(older, branchTestLength - mine.length, seen: seen);
    return [...mine, ...old]..shuffle(_random);
  }

  bool _isLesson(String id) => bank.questionsIfAny(id).isNotEmpty;

  /// [count] questions taken in turn from each lesson, as far as they go. A word that is
  /// already in [seen], from another lesson, is not asked again.
  List<Question> _spread(
    List<String> lessonIds,
    int count, {
    Set<String>? seen,
  }) {
    final asked = seen ?? <String>{};
    final piles = [
      for (final id in lessonIds) _pick(id, _pool(id).length).reversed.toList(),
    ];
    final out = <Question>[];
    while (out.length < count && piles.any((p) => p.isNotEmpty)) {
      for (final pile in piles) {
        if (out.length == count) break;
        while (pile.isNotEmpty) {
          final q = pile.removeLast();
          if (!asked.add(_asks(q))) continue;
          out.add(q);
          break;
        }
      }
    }
    for (final id in lessonIds) {
      _lastAsked[id] = {
        for (final q in out)
          if (q.lessonId == id) q.id,
      };
    }
    return out..shuffle(_random);
  }

  /// Everything a lesson can be asked about, each word once. The words also give a second
  /// try something new when a lesson has few more questions than one check needs.
  List<Question> _pool(String lessonId) {
    final seen = <String>{};
    return [
      for (final q in [
        ...bank.questionsIfAny(lessonId),
        ...wordQuestions(content, lessonId),
      ])
        if (seen.add(_asks(q))) q,
    ];
  }

  /// Up to [count] questions of a lesson. Questions not asked last time come first, then
  /// written ones before generated ones; at most three are about what a phrase means.
  List<Question> _pick(String lessonId, int count) {
    final last = _lastAsked[lessonId] ?? const {};
    final pool = _pool(lessonId)..shuffle(_random);
    int rank(Question q) =>
        (last.contains(q.id) ? 10 : 0) + (q.id.startsWith('q:') ? 0 : 1);
    pool.sort((a, b) => rank(a).compareTo(rank(b)));
    final picked = <Question>[];
    final held = <Question>[];
    var generated = 0;
    for (final q in pool) {
      if (!q.id.startsWith('q:') && ++generated > 3) {
        held.add(q);
      } else {
        picked.add(q);
      }
    }
    return [...picked, ...held].take(count).toList();
  }
}

/// What a question is about: the word for one that asks a meaning, with or without "al-",
/// else the question itself.
String _asks(Question q) {
  final arabic = q.phrase?['arabic'] as String?;
  if (q.id.startsWith('q:') || arabic == null) return q.id;
  final plain = arabic.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  return plain.replaceFirst(RegExp('^[\u0627\u0671]\u0644'), '');
}

/// "What does this word mean?" for the words a lesson lists. They fill up a check when a
/// lesson has few questions of its own, and are not kept for the daily review.
List<Question> wordQuestions(ContentRepository content, String lessonId) {
  final lesson = content.lessonNow(lessonId);
  if (lesson.isPlaceholder) return [];
  final phrases = {
    for (final b in lesson.blocks)
      if (b['type'] == 'arabic')
        (b['phrase'] as Map<String, dynamic>)['arabic'] as String,
  };
  final out = <Question>[];
  for (final id in lesson.terms) {
    final term = content.terms[id];
    if (term == null || phrases.contains(term.arabic)) continue;
    final own = _words(term.translation);
    final others = [
      for (final t in content.terms.values)
        if (t.id != id && _words(t.translation).intersection(own).isEmpty)
          t.translation,
    ]..sort();
    if (others.length < 3) continue;
    others.shuffle(Random(_seed('$lessonId:$id')));
    final options = [term.translation, ...others.take(3)]
      ..shuffle(Random(_seed('o:$lessonId:$id')));
    out.add(
      Question(
        id: 't:$lessonId:$id',
        lessonId: lessonId,
        prompt: 'What does this word mean?',
        options: options,
        answers: {options.indexOf(term.translation)},
        phrase: {
          'arabic': term.arabic,
          'transliteration': term.transliteration,
          'translation': term.translation,
        },
      ),
    );
  }
  return out;
}

/// The words of a meaning, without short ones. Two meanings that share one ("a report of
/// what Muhammad said", "a report") are too close to be offered against each other.
Set<String> _words(String text) => {
  for (final w in text.toLowerCase().split(RegExp('[^a-z]+')))
    if (w.length >= 4 && !_common.contains(w))
      // "judge", "judging" and "judged" count as one word.
      w.length > 5 ? w.substring(0, 5) : w,
};

const _common = {'that', 'with', 'from', 'this', 'which', 'literally', 'some'};

int _seed(String id) =>
    id.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

/// Whether a set of answers is good enough.
bool isPass(int right, int total) => total > 0 && right >= neededToPass(total);
