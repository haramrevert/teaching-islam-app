import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// Progress in one subject: the outer ring fills with topics passed, the thin inner ring
/// with topics still remembered days later. Decoration only; the numbers stand next to it.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.color,
    required this.passed,
    required this.remembered,
    required this.total,
    this.size = 72,
  });

  final Color color;
  final int passed;
  final int remembered;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    double share(int n) => total == 0 ? 0 : n / total;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            color: c.readable(color),
            line: c.line,
            passed: share(passed),
            remembered: share(remembered),
          ),
          child: Center(
            child: Text(
              total == 0 ? '' : '${(share(passed) * 100).round()}%',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: size * 0.2,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.color,
    required this.line,
    required this.passed,
    required this.remembered,
  });

  final Color color;
  final Color line;
  final double passed;
  final double remembered;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final width = size.width * 0.075;
    final outer = size.width / 2 - width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = line;
    canvas.drawCircle(center, outer, paint);
    void arc(double radius, double share) {
      if (share <= 0) return;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * share,
        false,
        paint..color = color,
      );
    }

    arc(outer, passed);
    paint.strokeWidth = width * 0.45;
    arc(outer - width * 1.35, remembered);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      color != old.color ||
      line != old.line ||
      passed != old.passed ||
      remembered != old.remembered;
}
