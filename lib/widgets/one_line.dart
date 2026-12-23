import 'package:material_ui/material_ui.dart';

/// A short text on one line that shrinks when there is no room for it, instead of being
/// cut off or splitting a word. For titles in the top bar, table headers and buttons.
class OneLine extends StatelessWidget {
  const OneLine(
    this.text, {
    super.key,
    this.style,
    this.alignment = Alignment.centerLeft,
  });

  final String text;
  final TextStyle? style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, style: style, maxLines: 1, softWrap: false),
  );
}
