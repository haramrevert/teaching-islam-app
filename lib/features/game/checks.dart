import 'dart:math';

import '../../data/content_repository.dart';
import '../practice/question.dart';
import '../search/search_index.dart' show fold;
import 'game_sync.dart';
import 'skill_tree.dart';

/// Questions in a check after one lesson, and in the mixed test of a branch.
const checkLength = 8;

/// A check keeps at least this many questions when tests are put off for later.
const fewestInCheck = 5;
const branchTestLength = 12;

/// In a branch test, at least this many questions come from topics passed in other
/// branches, when there are any; more when the branch itself has too few.
const _olderInBranchTest = 4;

/// Typing and speaking tests in the check of one topic. Without them a full check still has
/// the five questions it needs, so each of them can be put off for later.
const _mostToPutOff = checkLength - fewestInCheck;

/// Builds the sets of questions that decide whether a step is passed.
class CheckBuilder {
  CheckBuilder(this.content, this.bank, {this.skip, Random? random})
    : _random = random ?? Random();

  final ContentRepository content;
  final QuestionBank bank;

  /// Questions to leave out, such as speaking tests that the learner switched off.
  final bool Function(Question q)? skip;
  final Random _random;

  /// Questions of the last check on each topic, so that a retry can use others.
  static final Map<String, Set<String>> _lastAsked = {};

  /// Whether a topic has anything to ask. A lesson without questions is passed by reading.
  bool hasQuestions(String lessonId) => _pool(lessonId).isNotEmpty;

  /// How many questions the check of one lesson will have.
  int lengthFor(String lessonId) => min(checkLength, _pool(lessonId).length);

  /// How many different questions a lesson has, one per word.
  int differentQuestions(String lessonId) => _pool(lessonId).length;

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
    final seen = <Question>[];
    final mine = _spread(
      own,
      branchTestLength - (older.isEmpty ? 0 : _olderInBranchTest),
      seen: seen,
    );
    // A few of the older topics are enough, and quicker when hundreds are passed.
    final old = _spread(
      older.take(branchTestLength).toList(),
      branchTestLength - mine.length,
      seen: seen,
    );
    return [...mine, ...old]..shuffle(_random);
  }

  bool _isLesson(String id) => _written(id).isNotEmpty;

  List<Question> _written(String lessonId) {
    final all = bank.questionsIfAny(lessonId);
    final skip = this.skip;
    return skip == null
        ? all
        : [
            for (final q in all)
              if (!skip(q)) q,
          ];
  }

  /// [count] questions taken in turn from each lesson, as far as they go. A word that is
  /// already asked about in [seen], from another lesson, is not asked again.
  List<Question> _spread(
    List<String> lessonIds,
    int count, {
    List<Question>? seen,
  }) {
    final asked = seen ?? <Question>[];
    final piles = [
      for (final id in lessonIds) _pick(id, _pool(id).length).reversed.toList(),
    ];
    final out = <Question>[];
    while (out.length < count && piles.any((p) => p.isNotEmpty)) {
      for (final pile in piles) {
        if (out.length == count) break;
        while (pile.isNotEmpty) {
          final q = pile.removeLast();
          if (asked.any((a) => sameWord(a, q))) continue;
          asked.add(q);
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
    final own = _written(lessonId);
    final pool = own.where((q) => q.id.startsWith('q:')).toList();
    for (final q in [
      ...own.where((q) => !q.id.startsWith('q:')),
      ...wordQuestions(content, lessonId),
    ]) {
      if (!pool.any((p) => sameWord(p, q))) pool.add(q);
    }
    return pool;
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
    var waiting = 0;
    for (final q in pool) {
      if (q.canWait && ++waiting > _mostToPutOff ||
          !q.id.startsWith('q:') && ++generated > 3) {
        held.add(q);
      } else {
        picked.add(q);
      }
    }
    return [...picked, ...held].take(count).toList();
  }
}

/// Whether two questions ask about the same word, so that one would give the other away:
/// two that ask what it means, with or without "al-", or one of those and a written
/// question that names the word in its prompt or its right answer.
bool sameWord(Question a, Question b) {
  final wordA = _wordOf(a), wordB = _wordOf(b);
  if (wordA != null && wordB != null) return wordA == wordB;
  if (wordA != null) return _names(b, a);
  if (wordB != null) return _names(a, b);
  return false;
}

/// The word that a generated question asks the meaning of, or null for a written one.
String? _wordOf(Question q) {
  if (q.id.startsWith('q:')) return null;
  final arabic = q.phrase!['arabic'] as String;
  return _folded[arabic] ??= fold(arabic)
      .replaceFirst(RegExp('^\u0627\u0644'), '');
}

bool _names(Question written, Question word) {
  final name = _latin(word.phrase!['transliteration'] as String);
  final text = _latin(
    [
      written.prompt,
      for (final i in written.answers) written.options[i],
    ].join(' . '),
  );
  return name.isNotEmpty && ' $text '.contains(' $name ');
}

/// A text in plain letters, without the article: "al-Walāya" becomes "walaya".
String _latin(String text) =>
    _folded[text] ??= ' ${fold(text)} '.replaceAll(' al ', ' ').trim();

/// Texts already put in plain letters: a chapter test compares the same ones many times.
final Map<String, String> _folded = {};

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
