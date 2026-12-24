import 'dart:math' as math;
import 'dart:ui';

/// Where the neighbours stand around the one in the middle, for a picture of [size].
class WebLayout {
  WebLayout(Size size, int count)
    : nameWidth = (size.width * 0.27).clamp(0.0, 112.0),
      middle = Offset(size.width / 2, size.height / 2 - 14) {
    final rx = size.width / 2 - nameWidth / 2 - 6;
    final ry = size.height / 2 - 48;
    // An even number leaves the top free, so that nobody stands right under the middle's name.
    final turn = count.isEven ? 0.5 : 0.0;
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

  final double nameWidth;

  /// The one in the middle has a little more room for its name.
  double widthOf({required bool main}) => nameWidth * (main ? 1.15 : 1);

  final Offset middle;
  late final List<Offset> around;
}
