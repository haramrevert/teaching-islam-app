import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../reading/reading_prefs.dart';
import 'rules.dart';
import 'tajweed_data.dart';

/// How the line under or above a marked letter looks.
TextStyle markStyle(BuildContext context, RuleGroup group) {
  final color = AppColors.of(context).readable(group.color);
  return TextStyle(
    color: color,
    decoration: TextDecoration.underline,
    decorationStyle: group.line,
    decorationColor: color,
    decorationThickness: group.thick
        ? 3.5
        : group.line == TextDecorationStyle.wavy
        ? 1
        : 1.6,
  );
}

TextStyle quranStyle(BuildContext context, double size) => TextStyle(
  fontFamily: 'AmiriQuran',
  fontFamilyFallback: const ['NotoNaskhArabic'],
  fontSize: arabicSize(context, size),
  height: 2,
  color: AppColors.of(context).ink,
);

/// A verse with its rules marked. Every word can be tapped when [onTap] is given.
class MarkedVerseText extends StatelessWidget {
  const MarkedVerseText({
    super.key,
    required this.verse,
    this.show,
    this.plain = false,
    this.onTap,
    this.selected,
    this.from = 0,
    this.to,
    this.fontSize = 28,
  });

  final MarkedVerse verse;

  /// Which marks are drawn. All of them when left out.
  final bool Function(TajweedMark mark)? show;

  /// Draws every mark in the same way, so that the look does not give the rule away.
  final bool plain;
  final void Function(int word)? onTap;
  final int? selected;

  /// The words shown, from [from] up to but not including [to].
  final int from;
  final int? to;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final words = verse.words;
    return Wrap(
      textDirection: TextDirection.rtl,
      spacing: 6,
      children: [
        for (var i = from; i < (to ?? words.length); i++)
          _word(context, i, words[i]),
      ],
    );
  }

  Widget _word(BuildContext context, int index, MarkedWord word) {
    final c = AppColors.of(context);
    final marks = [
      for (final m in word.marks)
        if (show?.call(m) ?? true) m,
    ];
    final text = Text.rich(
      TextSpan(children: _spans(context, word, marks)),
      textDirection: TextDirection.rtl,
      locale: const Locale('ar'),
      style: quranStyle(context, fontSize),
    );
    if (onTap == null) return text;
    final chosen = selected == index;
    return Semantics(
      button: true,
      selected: chosen,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onTap!(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: chosen ? c.link : Colors.transparent,
              width: 2,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32),
            child: Align(widthFactor: 1, heightFactor: 1, child: text),
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _spans(
    BuildContext context,
    MarkedWord word,
    List<TajweedMark> marks,
  ) {
    final spans = <InlineSpan>[];
    final link = AppColors.of(context).link;
    var at = 0;
    for (final m in marks) {
      final start = m.start - word.start, end = m.end - word.start;
      if (start < at) continue; // two rules on one letter: the first is drawn
      if (start > at) spans.add(TextSpan(text: word.text.substring(at, start)));
      spans.add(
        TextSpan(
          text: word.text.substring(start, end),
          style: plain
              ? TextStyle(
                  color: link,
                  decoration: TextDecoration.underline,
                  decorationColor: link,
                  decorationThickness: 1.6,
                )
              : markStyle(context, m.rule.group),
        ),
      );
      at = end;
    }
    if (at < word.text.length) {
      spans.add(TextSpan(text: word.text.substring(at)));
    }
    return spans;
  }
}

/// A rule's name in Arabic, transliteration and English, each on its own line.
class RuleName extends StatelessWidget {
  const RuleName(this.rule, {super.key});

  final TajweedRule rule;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rule.arabic,
          textDirection: TextDirection.rtl,
          locale: const Locale('ar'),
          style: TextStyle(
            fontFamily: 'NotoNaskhArabic',
            fontSize: arabicSize(context, 22),
            color: c.ink,
          ),
        ),
        Text(
          rule.transliteration,
          style: TextStyle(
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: c.body,
          ),
        ),
        Text(rule.meaning, style: TextStyle(fontSize: 14, color: c.muted)),
      ],
    );
  }
}

/// A short sample of the line a group is drawn with, for legends.
class GroupSwatch extends StatelessWidget {
  const GroupSwatch(this.group, {super.key});

  final RuleGroup group;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      '\u00a0' * 8,
      style: const TextStyle(fontSize: 18).merge(markStyle(context, group)),
    ),
  );
}

/// Arabic letters on a line of their own, under the sentence that speaks of them.
class LetterLine extends StatelessWidget {
  const LetterLine(this.letters, {super.key});

  final String letters;

  @override
  Widget build(BuildContext context) => Text(
    letters,
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.right,
    locale: const Locale('ar'),
    style: TextStyle(
      fontFamily: 'NotoNaskhArabic',
      fontSize: arabicSize(context, 20),
      height: 1.6,
      color: AppColors.of(context).ink,
    ),
  );
}
