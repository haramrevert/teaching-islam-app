import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../widgets/blocks.dart';
import 'question.dart';

const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF475569);
const _right = Color(0xFF047857);
const _rightTint = Color(0xFFE6F4EF);
const _wrong = Color(0xFFB91C1C);
const _wrongTint = Color(0xFFFCE9E9);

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

  @override
  Widget build(BuildContext context) {
    final right = q.isRight(_picked);
    final lesson = widget.content.lessonNow(q.lessonId);
    final citation = q.ref?.citationIn(lesson);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          q.prompt,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: _ink,
          ),
        ),
        if (q.phrase != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: _PhraseWithoutMeaning(phrase: q.phrase!),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          q.multiple ? 'Pick all that apply' : 'Pick one',
          style: const TextStyle(fontSize: 13, color: _muted),
        ),
        const SizedBox(height: 10),
        for (final (i, option) in q.options.indexed) ...[
          _Option(
            text: option,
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
        if (!_checked)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.color,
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
                color: right ? _rightTint : _wrongTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    right ? 'Right' : 'Not quite: ${_rightAnswers()}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: right ? _right : _wrong,
                    ),
                  ),
                  if (q.explain != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      q.explain!,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: _ink,
                      ),
                    ),
                  ],
                  if (q.phrase != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${q.phrase!['transliteration']}: ${q.phrase!['translation']}',
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: _ink,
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
          style: const TextStyle(
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.selected,
    required this.multiple,
    required this.state,
    required this.color,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final bool multiple;

  /// After checking: true for a right option, false for a wrong one the learner picked.
  final bool? state;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = state == true
        ? _right
        : state == false
        ? _wrong
        : selected
        ? color
        : const Color(0xFFE2E8F0);
    final fill = state == true
        ? _rightTint
        : state == false
        ? _wrongTint
        : selected
        ? color.withValues(alpha: 0.08)
        : Colors.white;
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
        ? _right
        : state == false
        ? _wrong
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
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.35,
                        color: _ink,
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
