import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/content.dart';
import '../screens/word_screen.dart';
import '../theme/app_colors.dart';
import 'blocks.dart';

/// "Words in this lesson": the key words first, the rest behind one tap. Every word
/// opens its own page.
class LessonWords extends StatefulWidget {
  const LessonWords({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<LessonWords> createState() => _LessonWordsState();
}

class _LessonWordsState extends State<LessonWords> {
  static const _accent = Color(0xFF3730A3);
  static const _tint = Color(0xFFE8EDFF);

  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final colors = AppColors.of(context);
    final key = content.keyWordsOf(widget.lesson);
    final rest = [
      for (final t in widget.lesson.terms)
        if (!key.contains(t)) t,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rest.isEmpty ? 'Words in this lesson' : 'Words to learn first',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.muted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in [...key, if (_all) ...rest])
              ActionChip(
                label: _TermLabel(term: content.terms[t], id: t),
                backgroundColor: colors.tint(_accent, _tint),
                labelStyle: TextStyle(
                  color: colors.readable(_accent, _tint),
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide.none,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WordScreen(termId: t),
                  ),
                ),
              ),
          ],
        ),
        if (rest.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() => _all = !_all),
            icon: Icon(_all ? Icons.expand_less : Icons.expand_more),
            label: Text(
              _all
                  ? 'Show fewer words'
                  : '${rest.length} more word${rest.length == 1 ? '' : 's'}',
            ),
          ),
      ],
    );
  }
}

/// A word chip's label: the Arabic word above its transliteration, never a bare id.
class _TermLabel extends StatelessWidget {
  const _TermLabel({required this.term, required this.id});

  final Term? term;
  final String id;

  @override
  Widget build(BuildContext context) {
    final t = term;
    if (t == null) return Text(displayName(id));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(text: t.arabic, locale: ArabicText.locale),
          textDirection: TextDirection.rtl,
          locale: ArabicText.locale,
          style: const TextStyle(
            fontFamily: 'NotoNaskhArabic',
            // Arabic letters join, so the spacing setting never applies.
            letterSpacing: 0,
            wordSpacing: 0,
            fontSize: 17,
            height: 1.5,
          ),
        ),
        Text(
          t.transliteration,
          style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}
