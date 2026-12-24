import 'package:material_ui/material_ui.dart';

import '../../state/track.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import 'review_store.dart';
import '../../theme/app_colors.dart';

const _accent = Color(0xFF7E22CE);
const _tint = Color(0xFFF3E8FD);

/// Keeps the review store in step with the lessons marked as done: every question of a
/// finished lesson becomes a review card, and from the next day so does each person it
/// introduces. Safe to run again; cards already there are kept.
class ReviewSync {
  ReviewSync({required this.track, required this.bank, required this.store}) {
    track.addListener(sync);
  }

  final Track track;
  final QuestionBank bank;
  final ReviewStore store;

  Future<void> sync() async {
    final done = track.done.toList()..sort();
    await store.enroll([
      for (final id in done) ...bank.questionsIfAny(id).map((q) => q.id),
    ]);
    // Several lessons can turn on the same person; one card for each person is enough.
    final asked = {for (final id in store.ids) ?bank.byId(id)?.personId};
    await store.enroll([
      for (final id in done)
        for (final q in bank.peopleOf(id))
          if (asked.add(q.personId!)) q.id,
    ], tomorrow: true);
  }

  void dispose() => track.removeListener(sync);
}

/// Opens a review session with every question due now.
Future<void> openReview(BuildContext context) {
  final store = ReviewScope.of(context);
  final bank = BankScope.of(context);
  final questions = [for (final id in store.due()) ?bank.byId(id)];
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PracticeScreen(
        title: 'Review',
        subtitle: '${questions.length} due today',
        color: _accent,
        questions: questions,
        retryWrong: true,
      ),
    ),
  );
}

/// About how long a review of [count] questions takes, as text.
String reviewMinutes(int count) {
  final minutes = (count * 20 / 60).ceil();
  return minutes <= 1 ? 'about a minute' : 'about $minutes minutes';
}

/// The review entry on My path. Shows how many questions are due, or when the next ones are.
class ReviewEntryCard extends StatelessWidget {
  const ReviewEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ReviewScope.maybeOf(context);
    final bank = BankScope.maybeOf(context);
    if (store == null || bank == null || store.total == 0) {
      return const SizedBox.shrink();
    }
    final due = store.due().where((id) => bank.byId(id) != null).length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: due > 0
            ? AppColors.of(context).card
            : AppColors.of(context).tint(_accent, _tint),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: AppColors.of(context).tint(_accent, const Color(0xFFE9D5FF)),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: due > 0 ? () => openReview(context) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Icon(
                  Icons.replay,
                  color: AppColors.of(context).readable(_accent, _tint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        due > 0
                            ? 'Review $due question${due == 1 ? '' : 's'}'
                            : 'Review: all done for now',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.of(context).ink,
                        ),
                      ),
                      Text(
                        due > 0
                            ? '${reviewMinutes(due)} · brings back what you learned before it fades'
                            : 'New questions come back here when they are due.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.of(context).muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (due > 0)
                  Icon(
                    Icons.arrow_forward,
                    color: AppColors.of(context).readable(_accent, _tint),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown at the end of a lesson that has questions: an optional short check.
class CheckYourselfCard extends StatelessWidget {
  const CheckYourselfCard({
    super.key,
    required this.lessonId,
    required this.title,
    required this.color,
  });

  final String lessonId;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final questions =
        BankScope.maybeOf(context)?.questionsIfAny(lessonId) ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.of(context).card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PracticeScreen(
                title: 'Check yourself',
                subtitle: title,
                color: color,
                questions: questions,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.quiz_outlined,
                  color: AppColors.of(context).readable(color),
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
                          color: AppColors.of(context).readable(color),
                        ),
                      ),
                      Text(
                        '${questions.length} question${questions.length == 1 ? '' : 's'}, '
                        '${reviewMinutes(questions.length)}. Optional, and it makes the lesson stick.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.of(context).muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward,
                  color: AppColors.of(context).readable(color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
