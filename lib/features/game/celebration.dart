import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../presentation/presentation_prefs.dart';
import 'game_widgets.dart';

/// The learner's emblem at a level, a goal or a passed chapter: it turns into place once
/// while a ring closes around it, and then stands still. Without animations it is simply
/// there, and so it is for a learner who chose quiet celebrations.
class CelebratedEmblem extends StatelessWidget {
  const CelebratedEmblem({
    super.key,
    this.duration = usual,
    required this.child,
  });

  static const usual = Duration(milliseconds: 1100);

  final Duration duration;
  final Widget child;

  /// Whether nothing should move: animations are off, or celebrations are quiet.
  static bool isStill(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      (PresentationScope.maybeOf(context)?.quietCelebrations ?? false);

  @override
  Widget build(BuildContext context) {
    final still = isStill(context);
    final c = AppColors.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still ? Duration.zero : duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, emblem) => CustomPaint(
        foregroundPainter: _RingPainter(t, c.readable(gameAccent, gameTint)),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Opacity(
            opacity: (t * 2).clamp(0, 1).toDouble(),
            child: Transform.rotate(
              angle: (1 - t) * -math.pi / 4,
              child: Transform.scale(scale: 0.8 + 0.2 * t, child: emblem),
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.share, this.color);

  final double share;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(1.5),
    -math.pi / 2,
    2 * math.pi * share,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = color,
  );

  @override
  bool shouldRepaint(_RingPainter old) =>
      share != old.share || color != old.color;
}
