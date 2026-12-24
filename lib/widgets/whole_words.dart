import 'package:material_ui/material_ui.dart';

import '../features/reading/reading_prefs.dart';
import 'blocks.dart';

/// Text that wraps between words but never inside one: if the longest word is wider than
/// the space, as with large text in a narrow column, the text is drawn a little smaller.
class WholeWords extends StatelessWidget {
  const WholeWords(this.text, {super.key, required this.style, this.textAlign})
    : _arabicSize = null,
      _arabicHeight = null;

  /// The same for Arabic, drawn as [ArabicText].
  const WholeWords.arabic(
    this.text, {
    super.key,
    required double fontSize,
    required double height,
    this.textAlign,
  }) : style = const TextStyle(),
       _arabicSize = fontSize,
       _arabicHeight = height;

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;
  final double? _arabicSize;
  final double? _arabicHeight;

  double _widest(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text.split(RegExp(r'\s+')).join('\n'),
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final arabic = _arabicSize;
      final measured = arabic == null
          ? style
          : TextStyle(
              fontFamily: 'NotoNaskhArabic',
              fontSize: arabicSize(context, arabic),
            );
      final widest = _widest(context, measured);
      // A hair less than fits, because text sizes are rounded.
      final factor = widest > box.maxWidth ? box.maxWidth / widest * 0.98 : 1.0;
      if (arabic != null) {
        return ArabicText(
          text,
          fontSize: arabic * factor,
          height: _arabicHeight!,
          textAlign: textAlign ?? TextAlign.right,
        );
      }
      // The letter spacing a learner can widen shrinks along, or it would still split.
      final drawn = DefaultTextStyle.of(context).style.merge(style);
      return Text(
        text,
        textAlign: textAlign,
        style: style.copyWith(
          fontSize: (drawn.fontSize ?? 14) * factor,
          letterSpacing: (drawn.letterSpacing ?? 0) * factor,
          wordSpacing: (drawn.wordSpacing ?? 0) * factor,
        ),
      );
    },
  );
}
