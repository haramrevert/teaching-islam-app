import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// A tree that shows progress: it grows and gets leaves as topics are passed, and it gets
/// roots as they are remembered later. Decoration only; the numbers stand next to it.
class GrowingTree extends StatelessWidget {
  const GrowingTree({
    super.key,
    required this.id,
    required this.color,
    required this.passed,
    required this.rooted,
    required this.total,
    this.height = 96,
  });

  /// Gives each tree its own shape.
  final String id;
  final Color color;
  final int passed;
  final int rooted;
  final int total;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    double share(int n) => total == 0 ? 0 : n / total;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(height * 1.15, height),
        painter: _TreePainter(
          seed: id.codeUnits.fold(7, (h, u) => (h * 31 + u) & 0x3fffffff),
          leaf: c.readable(color),
          wood: c.isDark ? const Color(0xFFB08968) : const Color(0xFF7F5539),
          ground: c.line,
          passed: share(passed),
          rooted: share(rooted),
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter({
    required this.seed,
    required this.leaf,
    required this.wood,
    required this.ground,
    required this.passed,
    required this.rooted,
  });

  final int seed;
  final Color leaf;
  final Color wood;
  final Color ground;
  final double passed;
  final double rooted;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final base = Offset(size.width / 2, size.height * 0.78);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.12, base.dy),
      Offset(size.width * 0.88, base.dy),
      line
        ..color = ground
        ..strokeWidth = 2,
    );

    // Roots: up to five, longer the more is remembered.
    if (rooted > 0) {
      final depth = size.height * 0.2 * (0.45 + 0.55 * rooted);
      for (final slant in const [-1.0, -0.5, 0.0, 0.5, 1.0]) {
        if (slant.abs() > rooted + 0.3) continue;
        final end = base + Offset(slant * depth * 1.5, depth);
        canvas.drawPath(
          Path()
            ..moveTo(base.dx, base.dy)
            ..quadraticBezierTo(
              base.dx + slant * depth * 0.4,
              base.dy + depth * 0.7,
              end.dx,
              end.dy,
            ),
          line
            ..color = wood
            ..strokeWidth = 2,
        );
      }
    }

    // A seedling for a tree that is not started.
    if (passed == 0) {
      final top = base - Offset(0, size.height * 0.16);
      canvas.drawLine(
        base,
        top,
        line
          ..color = wood
          ..strokeWidth = 2,
      );
      for (final side in const [-1.0, 1.0]) {
        _leaf(canvas, top, side * 0.9, size.height * 0.1, leaf);
      }
      return;
    }

    final tips = <(Offset, double)>[];
    final trunk = size.height * (0.13 + 0.09 * passed);
    void grow(Offset from, double angle, double length, int level) {
      final to = from + Offset(math.sin(angle), -math.cos(angle)) * length;
      canvas.drawLine(
        from,
        to,
        line
          ..color = wood
          ..strokeWidth = math.max(1.2, (5 - level) * size.height / 90),
      );
      if (level >= 2) tips.add((to, angle));
      if (level == 4) return;
      final spread = 0.42 + random.nextDouble() * 0.16;
      final lean = (random.nextDouble() - 0.5) * 0.16;
      grow(to, angle - spread + lean, length * 0.8, level + 1);
      grow(to, angle + spread + lean, length * 0.8, level + 1);
    }

    grow(base, 0, trunk, 0);
    tips.shuffle(math.Random(seed));
    final leaves = math.max(3, (tips.length * passed).round());
    for (final (i, (at, angle)) in tips.take(leaves).indexed) {
      final shade = Color.lerp(leaf, Colors.white, (i % 4) * 0.12)!;
      _leaf(canvas, at, angle - 0.5, size.height * 0.085, shade);
      _leaf(canvas, at, angle + 0.5, size.height * 0.085, shade);
    }
  }

  void _leaf(Canvas canvas, Offset at, double angle, double length, Color c) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle);
    final w = length * 0.36;
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(w, -length * 0.5, 0, -length)
          ..quadraticBezierTo(-w, -length * 0.5, 0, 0),
        Paint()..color = c,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.passed != passed ||
      old.rooted != rooted ||
      old.leaf != leaf ||
      old.ground != ground;
}
