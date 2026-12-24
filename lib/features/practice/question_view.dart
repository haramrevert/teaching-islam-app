import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../widgets/blocks.dart';
import 'exercises.dart';
import 'question.dart';
import '../../theme/app_colors.dart';
import '../../widgets/whole_words.dart';

const _rightBase = Color(0xFF047857);
const _rightTintBase = Color(0xFFE6F4EF);
const _wrongBase = Color(0xFFB91C1C);
const _wrongTintBase = Color(0xFFFCE9E9);

/// One question: the prompt, the options, and once answered, which were right, why,
/// and the quote it rests on.
class QuestionView extends StatefulWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.content,
    required this.color,
    required this.onAnswered,
  });

  final Question question;
  final ContentRepository content;
  final Color color;

  /// Called once, when the learner checks their answer.
  final ValueChanged<bool> onAnswered;

  @override
  State<QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<QuestionView> {
  final Set<int> _picked = {};
  bool _checked = false;

  /// For the kinds without options: whether the answer was right, once checked.
  bool _exerciseRight = false;

  Question get q => widget.question;

  void _tap(int i) {
    if (_checked) return;
    setState(() {
      if (q.multiple) {
        if (!_picked.remove(i)) _picked.add(i);
      } else {
        _picked
          ..clear()
          ..add(i);
      }
    });
  }

  void _check() {
    setState(() => _checked = true);
    widget.onAnswered(q.isRight(_picked));
  }

  void _exerciseChecked(bool right) {
    setState(() {
      _checked = true;
      _exerciseRight = right;
    });
    widget.onAnswered(right);
  }

  @override
  Widget build(BuildContext context) {
    final choosing = q.kind == QuestionKind.choose;
    final right = choosing ? q.isRight(_picked) : _exerciseRight;
    final lesson = widget.content.lessonNow(q.lessonId);
    final citation = q.ref?.citationIn(lesson);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          q.prompt,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: AppColors.of(context).ink,
          ),
        ),
        if (q.phrase != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.of(context).card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.of(context).line),
            ),
            child: _PhraseWithoutMeaning(phrase: q.phrase!),
          ),
        ],
        if (q.arabic != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.of(context).card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.of(context).line),
            ),
            child: ArabicText(
              q.arabic!,
              fontSize: 32,
              height: 1.8,
              textAlign: TextAlign.center,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(switch (q.kind) {
          QuestionKind.build => 'Tap the tiles in order, from right to left',
          QuestionKind.match => 'Tap an Arabic item, then what it goes with',
          QuestionKind.choose =>
            q.multiple ? 'Pick all that apply' : 'Pick one',
        }, style: TextStyle(fontSize: 13, color: AppColors.of(context).muted)),
        const SizedBox(height: 10),
        if (q.kind == QuestionKind.build)
          BuildExercise(
            question: q,
            color: widget.color,
            onChecked: _exerciseChecked,
          ),
        if (q.kind == QuestionKind.match)
          MatchExercise(
            question: q,
            color: widget.color,
            onChecked: _exerciseChecked,
          ),
        for (final (i, option) in q.options.indexed) ...[
          _Option(
            text: option,
            arabic: q.arabicOptions,
            selected: _picked.contains(i),
            multiple: q.multiple,
            state: !_checked
                ? null
                : q.answers.contains(i)
                ? true
                : (_picked.contains(i) ? false : null),
            color: widget.color,
            onTap: () => _tap(i),
          ),
          const SizedBox(height: 8),
        ],
        if (!_checked && choosing)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.color,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _picked.isEmpty ? null : _check,
              child: const Text('Check'),
            ),
          ),
        if (_checked) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: right
                    ? AppColors.of(context).tint(_rightBase, _rightTintBase)
                    : AppColors.of(context).tint(_wrongBase, _wrongTintBase),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    right
                        ? 'Right'
                        : choosing && !q.arabicOptions
                        ? 'Not quite: ${_rightAnswers()}'
                        : 'Not quite',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: right
                          ? AppColors.of(context)
                                .readable(_rightBase, _rightTintBase)
                          : AppColors.of(context)
                                .readable(_wrongBase, _wrongTintBase),
                    ),
                  ),
                  if (!right && q.arabicOptions)
                    for (final i in q.answers.toList()..sort())
                      ArabicText(q.options[i], fontSize: 24, height: 1.8),
                  // The reveal below shows the whole word again, if there is one.
                  if (!right &&
                      q.kind == QuestionKind.build &&
                      q.reveal?['arabic'] != q.target)
                    ArabicText(q.target!, fontSize: 24, height: 1.8),
                  if (q.explain != null) ...[
                    const SizedBox(height: 6),
                    WholeWords(
                      q.explain!,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.of(context).ink,
                      ),
                    ),
                  ],
                  if (q.reveal != null) ...[
                    const SizedBox(height: 10),
                    ArabicTriad(phrase: q.reveal!),
                  ],
                  if (q.phrase != null) ...[
                    const SizedBox(height: 6),
                    // The Arabic is above, in the question.
                    Text(
                      q.phrase!['transliteration'] as String,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.of(context).body,
                      ),
                    ),
                    Text(
                      q.phrase!['translation'] as String,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.of(context).ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (citation != null) ...[
            const SizedBox(height: 10),
            CitationView(citation: citation, content: widget.content),
          ],
        ],
      ],
    );
  }

  String _rightAnswers() =>
      [for (final i in q.answers.toList()..sort()) q.options[i]]
          .join(q.multiple ? ' and ' : ', ');
}

/// The Arabic and transliteration lines of a phrase, without its meaning (that is the
/// question). Each on its own line.
class _PhraseWithoutMeaning extends StatelessWidget {
  const _PhraseWithoutMeaning({required this.phrase});

  final Map<String, dynamic> phrase;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArabicText(phrase['arabic'] as String, fontSize: 26, height: 1.8),
        const SizedBox(height: 8),
        Text(
          phrase['transliteration'] as String,
          style: TextStyle(
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: AppColors.of(context).body,
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.arabic,
    required this.selected,
    required this.multiple,
    required this.state,
    required this.color,
    required this.onTap,
  });

  final String text;
  final bool arabic;
  final bool selected;
  final bool multiple;

  /// After checking: true for a right option, false for a wrong one the learner picked.
  final bool? state;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = state == true
        ? AppColors.of(context).readable(_rightBase, _rightTintBase)
        : state == false
        ? AppColors.of(context).readable(_wrongBase, _wrongTintBase)
        : selected
        ? color
        : AppColors.of(context).line;
    final fill = state == true
        ? AppColors.of(context).tint(_rightBase, _rightTintBase)
        : state == false
        ? AppColors.of(context).tint(_wrongBase, _wrongTintBase)
        : selected
        ? color.withValues(alpha: 0.08)
        : AppColors.of(context).card;
    final icon = state == true
        ? Icons.check_circle
        : state == false
        ? Icons.cancel
        : multiple
        ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
        : (selected
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked);
    final iconColor = state == true
        ? AppColors.of(context).readable(_rightBase, _rightTintBase)
        : state == false
        ? AppColors.of(context).readable(_wrongBase, _wrongTintBase)
        : selected
        ? color
        : const Color(0xFF94A3B8);
    return Semantics(
      selected: selected,
      button: true,
      label: state == true
          ? '$text, right answer'
          : (state == false ? '$text, wrong' : null),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: arabic
                        ? ArabicText(text, fontSize: 24, height: 1.7)
                        : WholeWords(
                            text,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.35,
                              color: AppColors.of(context).ink,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Icon(icon, color: iconColor, size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The colour a question is drawn in: its lesson's section colour.
Color questionColor(ContentRepository content, Question q) =>
    content.sectionOfLesson(q.lessonId).color;

/// Section of a question's lesson, for its subject chip.
Section questionSection(ContentRepository content, Question q) =>
    content.sectionOfLesson(q.lessonId);
