import 'dart:math' as math;
import 'dart:ui';

/// Where the neighbours stand around the one in the middle, for a picture of [width].
class WebLayout {
  WebLayout(double width, int count, {double textScale = 1})
    : size = Size(width, 460 * textScale),
      nameWidth = (width * 0.27).clamp(0.0, 112.0),
      middle = Offset(width / 2, 230 * textScale - 14) {
    final rx = width / 2 - nameWidth / 2 - 6;
    final ry = size.height / 2 - 11 - 46 * textScale;
    // Turned so that nobody comes near the middle's name, which hangs below it.
    final turn = count == 2 || count == 6 ? 0.5 : 0.0;
    around = [
      for (var i = 0; i < count; i++)
        middle +
            Offset(
              math.sin((i + turn) * 2 * math.pi / count) * rx,
              -math.cos((i + turn) * 2 * math.pi / count) * ry,
            ),
    ];
  }

  /// More than this many would crowd a phone.
  static const most = 7;
  static const middleRadius = 27.0;
  static const radius = 19.0;

  /// The most lines a name on the picture may take. The list below has it in full.
  static const nameLines = 3;

  /// The middle has nothing right below it, so its name may take more.
  static const middleLines = 5;

  /// Whether the names have room beside each other. If not, the list says it all.
  static bool fits(double width, double textScale) =>
      textScale <= 1.25 && width / textScale >= 320;

  final Size size;
  final double nameWidth;

  /// The one in the middle has a little more room for its name.
  double widthOf({required bool main}) => nameWidth * (main ? 1.15 : 1);

  final Offset middle;
  late final List<Offset> around;
}
