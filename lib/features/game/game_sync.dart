import 'dart:math';

import '../../state/track.dart';
import '../practice/question.dart';
import '../review/review_store.dart';
import 'game_store.dart';
import 'rewards.dart';

/// The share of questions that counts as knowing a topic, in a check and in review.
const passShare = 0.8;

/// Right answers needed out of [total]: 80%, rounded up.
int neededToPass(int total) => (total * passShare).ceil();

/// Turns finished lessons and answered questions into XP and rooted topics.
class GameSync {
  GameSync({
    required this.track,
    required this.bank,
    required this.review,
    required this.game,
  }) {
    track.addListener(sync);
    review.onAnswer = _answered;
  }

  final Track track;
  final QuestionBank bank;
  final ReviewStore review;
  final GameStore game;

  /// Gives credit for everything done so far. Safe to run again: each lesson counts once.
  Future<void> sync() async {
    final first = !game.migrated;
    if (first) {
      await game.migrate(
        // Only a count of right answers was kept, not their days. A question that now
        // waits a week or more must have been recalled on different days; same-day
        // repeats do not get it there.
        recalls: {
          for (final e in review.recalls.entries)
            e.key: review.intervalDays(e.key) >= 7 ? e.value : min(e.value, 1),
        },
        knownTopics: {
          for (final id in track.done)
            if (_share(id, (q) => (review.recalls[q] ?? 0) >= 1)) id,
        },
      );
    }
    for (final id in track.done.toList()..sort()) {
      if (game.wasAwarded('read:$id')) continue;
      await game.awardOnce(
        'read:$id',
        xp: Xp.read,
        section: id.split('.').first,
        studied: !first,
      );
    }
    if (first) {
      for (final id in game.passed) {
        await _rootIfKnown(id, studied: false);
      }
    }
    // What was earned until now is there without an announcement.
    if (game.rewardsUntold) takeNewRewards(game, bank.content);
  }

  Future<void> _answered(ReviewAnswer a) async {
    await game.answered(a);
    final lesson = lessonOfQuestionId(a.id);
    if (lesson != null) await _rootIfKnown(lesson);
  }

  Future<void> _rootIfKnown(String id, {bool studied = true}) async {
    if (!game.passed.contains(id) || game.rooted.contains(id)) return;
    if (_share(id, game.isRecalledLater)) {
      await game.rootTopic(id, studied: studied);
    }
  }

  /// Whether enough of a lesson's questions satisfy [test]. False without questions.
  bool _share(String lessonId, bool Function(String questionId) test) {
    // Tests that never come up in the review must not keep a topic from being remembered.
    final questions = [
      for (final q in bank.questionsIfAny(lessonId))
        if (!review.skips(q.id)) q,
    ];
    return questions.isNotEmpty &&
        questions.where((q) => test(q.id)).length >=
            neededToPass(questions.length);
  }

  void dispose() {
    track.removeListener(sync);
    review.onAnswer = null;
  }
}
