import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/lesson_screen.dart';
import '../game/game_store.dart';
import '../game/game_sync.dart';
import '../game/game_widgets.dart';
import '../people/people_store.dart';
import '../review/review_store.dart';
import 'question.dart';
import 'question_view.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';

/// Makes the question bank available to every screen.
class BankScope extends InheritedWidget {
  const BankScope({super.key, required this.bank, required super.child});

  final QuestionBank bank;

  static QuestionBank of(BuildContext context) => maybeOf(context)!;

  /// The bank, or null outside the app (for example when a test builds one screen alone).
  static QuestionBank? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BankScope>()?.bank;

  @override
  bool updateShouldNotify(BankScope oldWidget) => bank != oldWidget.bank;
}

/// What it takes to pass a set of questions, and what passing does.
class CheckGoal {
  const CheckGoal({
    required this.needed,
    required this.onPassed,
    required this.retry,
    required this.passedText,
  });

  /// Right answers needed.
  final int needed;
  final Future<void> Function() onPassed;

  /// Other questions for a new try.
  final List<Question> Function() retry;

  /// Said on the summary after passing.
  final String passedText;
}

/// A run of questions, one at a time. Used for "Check yourself" after a lesson and for
/// the daily review. Every answer is recorded in the review store, so questions the
/// learner got wrong come back sooner. In review, questions answered wrongly are asked
/// once more at the end.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.questions,
    this.retryWrong = false,
    this.goal,
    this.doneLabel = 'Done',
  });

  final String title;
  final String subtitle;

  /// Colour of the header; each question still uses its own subject colour.
  final Color color;
  final List<Question> questions;
  final bool retryWrong;

  /// Set for a check or test that can be passed; null for review.
  final CheckGoal? goal;

  /// The button on the summary. It closes the screen with `true`; leaving earlier does not.
  final String doneLabel;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final List<Question> _queue = [...widget.questions];
  final Set<String> _retried = {};
  int _index = 0;
  bool _answered = false;
  int _right = 0;
  int _firstTries = 0;
  final List<Question> _missed = [];

  /// XP when the questions started, to show what was earned.
  int? _before;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _before ??= GameScope.maybeOf(context)?.xp ?? 0;
  }

  Future<void> _onAnswered(Question q, bool right) async {
    setState(() => _answered = true);
    final firstTry = !_retried.contains(q.id);
    if (firstTry) {
      _firstTries++;
      if (right) _right++;
      if (!right) _missed.add(q);
      if (q.personId case final person? when right) {
        unawaited(PeopleScope.maybeOf(context)?.setKnown(person, true));
      }
      // Word questions only fill up a check, and exercises with sources are made anew each
      // time; neither is kept for the daily review.
      if (!q.id.startsWith('t:') && !q.id.startsWith('s:')) {
        await ReviewScope.maybeOf(context)?.record(q.id, remembered: right);
      }
    }
    if (!right && widget.retryWrong && firstTry) {
      _retried.add(q.id);
      _queue.add(q);
    }
  }

  /// Right answers needed to pass, fewer when tests were put off for later.
  int get _needed => math.min(widget.goal!.needed, neededToPass(_queue.length));

  /// A check keeps at least this many questions, so that it still shows something.
  static const _fewest = 5;

  bool get _canPostpone => widget.goal == null || _queue.length > _fewest;

  /// Takes the question off this round. It stays in the learner's list for later.
  Future<void> _postponed() async {
    _queue.removeAt(_index);
    if (_queue.isEmpty) return Navigator.of(context).pop(true);
    if (_index == _queue.length) {
      _index--;
      return _next();
    }
    setState(() {});
  }

  bool _finishing = false;

  Future<void> _next() async {
    if (_finishing) return;
    final goal = widget.goal;
    if (goal != null && _index + 1 == _queue.length && _right >= _needed) {
      // Saved before the summary opens, so that it can show the XP.
      _finishing = true;
      await goal.onPassed();
      if (!mounted) return;
    }
    setState(() {
      _index++;
      _answered = false;
    });
  }

  void _retry() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => PracticeScreen(
        title: widget.title,
        subtitle: widget.subtitle,
        color: widget.color,
        questions: widget.goal!.retry(),
        goal: widget.goal,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final done = _index >= _queue.length;
    final total = _queue.length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(widget.color),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OneLine(
              widget.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            OneLine(
              done
                  ? widget.subtitle
                  : '${widget.goal == null ? widget.subtitle : 'Pass with $_needed right'}'
                        ' · ${_index + 1} of $total',
              style: const TextStyle(fontSize: 12.5),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 1 : (_index + (_answered ? 1 : 0)) / total,
            minHeight: 4,
            color: AppColors.of(context).card,
            backgroundColor: Colors.white24,
          ),
        ),
      ),
      body: done
          ? _Summary(
              right: _right,
              total: _firstTries,
              missed: _missed,
              color: widget.color,
              before: _before!,
              goal: widget.goal,
              needed: widget.goal == null ? 0 : _needed,
              onRetry: _retry,
              doneLabel: widget.doneLabel,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                _SubjectLine(question: _queue[_index]),
                const SizedBox(height: 8),
                QuestionView(
                  key: ValueKey('${_queue[_index].id}#$_index'),
                  question: _queue[_index],
                  content: content,
                  color: questionColor(content, _queue[_index]),
                  onAnswered: (r) => _onAnswered(_queue[_index], r),
                  onPostponed: _canPostpone ? _postponed : null,
                ),
                if (_answered) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.color,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _next,
                    child: Text(
                      _index + 1 < total ? 'Next question' : 'Finish',
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// The subject and lesson a question comes from.
class _SubjectLine extends StatelessWidget {
  const _SubjectLine({required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final section = questionSection(content, question);
    final lesson = content.lessonNow(question.lessonId);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: section.tintIn(context),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            section.short,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: section.inkIn(context),
            ),
          ),
        ),
        Text(
          lesson.title,
          style: TextStyle(fontSize: 12.5, color: AppColors.of(context).muted),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.right,
    required this.total,
    required this.missed,
    required this.color,
    required this.before,
    required this.goal,
    required this.needed,
    required this.onRetry,
    required this.doneLabel,
  });

  final int right;
  final int total;
  final List<Question> missed;
  final Color color;
  final int before;
  final CheckGoal? goal;
  final int needed;
  final VoidCallback onRetry;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final review = ReviewScope.maybeOf(context);
    final tomorrow = review?.dueCount ?? 0;
    final failed = goal != null && right < needed;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          failed ? Icons.replay_circle_filled : Icons.check_circle,
          size: 56,
          color: AppColors.of(context).readable(color),
        ),
        const SizedBox(height: 12),
        Text(
          goal == null
              ? '$right of $total right'
              : failed
              ? 'Not yet: $right of $total right'
              : 'Passed: $right of $total right',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.of(context).ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          failed
              ? 'You need $needed to pass. You lose nothing, and you can try '
                    'again whenever you like.'
              : goal != null
              ? goal!.passedText
              : missed.isEmpty
              ? 'These questions come back in your daily review after a few days, '
                    'just before they would start to fade.'
              : 'The ${missed.length == 1 ? 'one' : '${missed.length}'} you missed '
                    'will come back in your daily review sooner than the others.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.of(context).muted,
          ),
        ),
        XpEarnedCard(xp: (GameScope.maybeOf(context)?.xp ?? 0) - before),
        if (tomorrow > 0) ...[
          const SizedBox(height: 8),
          Text(
            'Still due today: $tomorrow',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.of(context).muted),
          ),
        ],
        if (goal != null && missed.isNotEmpty) _ToReview(missed: missed),
        const SizedBox(height: 24),
        if (failed) ...[
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back'),
          ),
        ] else
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(doneLabel),
          ),
      ],
    );
  }
}

/// The questions that were missed, by lesson, with the lesson one tap away.
class _ToReview extends StatelessWidget {
  const _ToReview({required this.missed});

  final List<Question> missed;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final c = AppColors.of(context);
    final lessons = {for (final q in missed) q.lessonId};
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Worth another look',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          for (final id in lessons) ...[
            const SizedBox(height: 8),
            for (final q in missed.where((q) => q.lessonId == id))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  // A word question is only clear with its word.
                  q.phrase == null
                      ? q.prompt
                      : '${q.phrase!['transliteration']}: '
                            '${q.phrase!['translation']}',
                  style: TextStyle(fontSize: 14, height: 1.4, color: c.ink),
                ),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LessonScreen(
                    section: content.sectionOfLesson(id),
                    lesson: content.lessonNow(id),
                  ),
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: Text(
                content.lessonNow(id).title,
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
