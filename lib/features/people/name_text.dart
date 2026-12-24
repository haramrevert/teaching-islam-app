import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import 'person_sheet.dart';

/// Makes the names in lesson text tappable. Mix into the state of a widget that draws
/// text; it keeps one tap recognizer per person and disposes them with the widget.
mixin NameLinks<T extends StatefulWidget> on State<T> {
  final Map<String, TapGestureRecognizer> _taps = {};

  @override
  void dispose() {
    for (final t in _taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  /// [spans] with the first mention of each person underlined and tappable. Italic
  /// text is left alone: there a name is usually part of a book title.
  List<InlineSpan> linkNames(List<InlineSpan> spans, Set<String> seen) {
    final people = ContentScope.maybeOf(context)?.people;
    if (people == null || people.byId.isEmpty) return spans;
    final line = AppColors.of(context).muted;

    InlineSpan walk(InlineSpan span) {
      if (span is! TextSpan || span.style?.fontStyle == FontStyle.italic) {
        return span;
      }
      final text = span.text;
      return TextSpan(
        style: span.style,
        children: [
          if (text != null)
            for (final run in people.split(text, seen))
              if (run.personId case final id?)
                TextSpan(
                  text: run.text,
                  recognizer: _taps[id] ??= TapGestureRecognizer()
                    ..onTap = () => showPerson(context, id),
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dotted,
                    decorationColor: line,
                  ),
                )
              else
                TextSpan(text: run.text),
          for (final c in span.children ?? const <InlineSpan>[]) walk(c),
        ],
      );
    }

    return [for (final s in spans) walk(s)];
  }
}

/// Plain text in which the names that have a card can be tapped.
class NameText extends StatefulWidget {
  const NameText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<NameText> createState() => _NameTextState();
}

class _NameTextState extends State<NameText> with NameLinks {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(children: linkNames([TextSpan(text: widget.text)], {})),
    style: widget.style,
  );
}
