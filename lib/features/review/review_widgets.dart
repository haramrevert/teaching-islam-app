import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../state/track.dart';
import '../game/check_flow.dart';
import '../game/checks.dart';
import '../game/game_store.dart';
import '../game/game_sync.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import '../skills/skill_store.dart';
import 'review_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';

/// Keeps the review store in step with the lessons marked as done: every question of a
/// finished lesson becomes a review card, and from the next day so does each person it
/// introduces. Safe to run again; cards already there are kept.
class ReviewSync {
  ReviewSync({required this.track, required this.bank, required this.store}) {
    track.addListener(_changed);
  }

  final Track track;
  final QuestionBank bank;
  final ReviewStore store;

  Future<void> sync({bool tomorrow = false}) async {
    final done = track.done.toList()..sort();
    await store.enroll([
      for (final id in done) ...bank.questionsIfAny(id).map((q) => q.id),
    ], tomorrow: tomorrow);
    // Several lessons can turn on the same person; one card for each person is enough.
    final asked = {for (final id in store.ids) ?bank.byId(id)?.personId};
    await store.enroll([
      for (final id in done)
        for (final q in bank.peopleOf(id))
          if (asked.add(q.personId!)) q.id,
    ], tomorrow: true);
  }

  /// What a lesson brings comes back from the next day on: minutes after reading it there
  /// is nothing to recall yet.
  Future<void> _changed() => sync(tomorrow: true);

  void dispose() => track.removeListener(_changed);
}

/// Keeps tests that the learner put off or switched off out of the daily review.
class SkillReviewLink {
  SkillReviewLink({
    required this.skills,
    required this.bank,
    required this.store,
  }) {
    skills.addListener(_apply);
    _apply();
  }

  final SkillStore skills;
  final QuestionBank bank;
  final ReviewStore store;

  void _apply() => store.skipWhere((id) {
    final q = bank.byId(id);
    return q != null && skills.hides(q);
  });

  void dispose() => skills.removeListener(_apply);
}

/// Opens a review session with every question due now, or only the first [atMost].
Future<void> openReview(BuildContext context, {int? atMost}) {
  final store = ReviewScope.of(context);
  final bank = BankScope.of(context);
  final due = [for (final id in store.due()) ?bank.byId(id)];
  final screen = reviewScreen(
    context,
    due.take(atMost ?? due.length).toList(),
    due: due.length,
  );
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen));
}

/// The review of [questions], out of [due] that are due.
PracticeScreen reviewScreen(
  BuildContext context,
  List<Question> questions, {
  int? due,
  String doneLabel = 'Done',
}) => PracticeScreen(
  title: 'Review',
  subtitle: questions.length < (due ?? 0)
      ? '${questions.length} of $due due today'
      : '${questions.length} due today',
  color: AppColors.of(context).solid(AppColors.of(context).accent),
  questions: questions,
  retryWrong: true,
  doneLabel: doneLabel,
);

/// About how long a review of [count] questions takes, as text.
String reviewMinutes(int count) {
  final minutes = (count * 20 / 60).ceil();
  return minutes <= 1 ? 'about a minute' : 'about $minutes minutes';
}

/// Whether a lesson has questions to check yourself with.
bool hasCheck(BuildContext context, String lessonId) {
  final bank = BankScope.maybeOf(context);
  return bank != null &&
      CheckBuilder(
        ContentScope.of(context),
        bank,
        skip: SkillScope.maybeOf(context)?.leavesOut,
      ).hasQuestions(lessonId);
}

/// Shown at the end of a lesson that has questions: a short check that can be passed. Until
/// then it is the strongest button there, because answering from memory makes a lesson stay
/// far better than reading it again.
class CheckYourselfCard extends StatelessWidget {
  const CheckYourselfCard({
    super.key,
    required this.lessonId,
    required this.color,
  });

  final String lessonId;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bank = BankScope.maybeOf(context);
    if (bank == null) return const SizedBox.shrink();
    final count = CheckBuilder(
      ContentScope.of(context),
      bank,
      skip: SkillScope.maybeOf(context)?.leavesOut,
    ).lengthFor(lessonId);
    if (count == 0) return const SizedBox.shrink();
    final passed =
        GameScope.maybeOf(context)?.passed.contains(lessonId) ?? false;
    final c = AppColors.of(context);
    final ink = passed ? c.readable(color) : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: passed ? c.card : color,
        shape: RoundedRectangleBorder(
          borderRadius: AppLook.of(context).round(14),
          side: passed
              ? BorderSide(color: color.withValues(alpha: 0.4))
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: AppLook.of(context).round(14),
          onTap: () => openTopicCheck(context, lessonId),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  passed ? Icons.verified_outlined : Icons.quiz_outlined,
                  color: ink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check yourself',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: ink,
                        ),
                      ),
                      Text(
                        passed
                            ? 'Passed. Take it again any time.'
                            : '$count question${count == 1 ? '' : 's'}, '
                                  '${reviewMinutes(count)}. '
                                  '${neededToPass(count)} right to pass.',
                        style: TextStyle(
                          fontSize: 13,
                          color: passed ? c.muted : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
