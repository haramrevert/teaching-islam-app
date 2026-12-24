import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../game/game_store.dart';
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
  });

  final String title;
  final String subtitle;

  /// Colour of the header; each question still uses its own subject colour.
  final Color color;
  final List<Question> questions;
  final bool retryWrong;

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

  /// XP and level when the questions started, to show what was earned.
  ({int xp, int level})? _before;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final game = GameScope.maybeOf(context);
    _before ??= (xp: game?.xp ?? 0, level: game?.level ?? 0);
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
      await ReviewScope.maybeOf(context)?.record(q.id, remembered: right);
    }
    if (!right && widget.retryWrong && firstTry) {
      _retried.add(q.id);
      _queue.add(q);
    }
  }

  void _next() => setState(() {
    _index++;
    _answered = false;
  });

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
                  : '${widget.subtitle} · ${_index + 1} of $total',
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
              color: AppColors.of(context).readable(section.color),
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
  });

  final int right;
  final int total;
  final List<Question> missed;
  final Color color;
  final ({int xp, int level}) before;

  @override
  Widget build(BuildContext context) {
    final review = ReviewScope.maybeOf(context);
    final tomorrow = review?.dueCount ?? 0;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.check_circle,
          size: 56,
          color: AppColors.of(context).readable(color),
        ),
        const SizedBox(height: 12),
        Text(
          '$right of $total right',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.of(context).ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          missed.isEmpty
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
        XpEarnedCard(
          xp: (GameScope.maybeOf(context)?.xp ?? 0) - before.xp,
          oldLevel: before.level,
        ),
        if (tomorrow > 0) ...[
          const SizedBox(height: 8),
          Text(
            'Still due today: $tomorrow',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.of(context).muted),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
