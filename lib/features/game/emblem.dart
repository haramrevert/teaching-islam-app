import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import 'game_store.dart';
import 'rewards.dart';

/// The learner's emblem: a geometric pattern in the colour of a subject.
class Emblem extends StatelessWidget {
  const Emblem({
    super.key,
    required this.pattern,
    required this.color,
    this.frame = 'none',
    this.size = 48,
  });

  final String pattern;
  final String frame;
  final Color color;
  final double size;

  /// The emblem the learner put together.
  static Widget own(BuildContext context, GameStore game, {double size = 48}) {
    final content = ContentScope.of(context);
    final look = Look(game, content);
    return Emblem(
      pattern: look.pattern,
      frame: look.frame,
      color: content.section(look.color).color,
      size: size,
    );
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _EmblemPainter(
        pattern: pattern,
        frame: frame,
        ink: AppColors.of(context).readable(color),
        ground: AppColors.of(context).card,
      ),
    ),
  );
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({
    required this.pattern,
    required this.frame,
    required this.ink,
    required this.ground,
  });

  final String pattern;
  final String frame;
  final Color ink;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final full = size.width / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, full * 0.045)
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    final fill = Paint()..color = ink;

    Offset at(double radius, double turn) =>
        center +
        Offset(
          radius * math.sin(turn * 2 * math.pi),
          -radius * math.cos(turn * 2 * math.pi),
        );

    // The frame lies outside; the pattern keeps its size, so changing frames is calm.
    switch (frame) {
      case 'line' || 'double':
        canvas.drawCircle(center, full * 0.96, line);
        if (frame == 'double') canvas.drawCircle(center, full * 0.87, line);
      case 'dots' || 'beads':
        final n = frame == 'dots' ? 32 : 20;
        for (var i = 0; i < n; i++) {
          canvas.drawCircle(
            at(full * 0.92, i / n),
            full * (frame == 'dots' ? 0.025 : 0.055),
            fill,
          );
        }
      case 'scallop':
        const n = 16;
        for (var i = 0; i < n; i++) {
          canvas.drawArc(
            Rect.fromCircle(
              center: at(full * 0.86, i / n),
              radius: full * 0.86 * math.sin(math.pi / n),
            ),
            2 * math.pi * i / n - math.pi,
            math.pi,
            false,
            line,
          );
        }
    }

    final r = full * 0.78;

    /// A star with [n] points whose lines join every [skip]th point.
    Path star(int n, int skip, double radius, {double turn = 0}) {
      final path = Path();
      final seen = <int>{};
      for (var start = 0; start < n; start++) {
        if (seen.contains(start)) continue;
        var i = start;
        final p = at(radius, turn + i / n);
        path.moveTo(p.dx, p.dy);
        do {
          seen.add(i);
          i = (i + skip) % n;
          final q = at(radius, turn + i / n);
          path.lineTo(q.dx, q.dy);
        } while (i != start);
        path.close();
      }
      return path;
    }

    /// The outline of a star, without the lines inside it.
    Path outline(int n, double outer, double inner) {
      final path = Path();
      for (var i = 0; i < 2 * n; i++) {
        final p = at(i.isEven ? outer : inner, i / (2 * n));
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    }

    double inner(int n, int skip) =>
        math.cos(math.pi * skip / n) / math.cos(math.pi * (skip - 1) / n);

    void solid(int n, int skip) {
      canvas.drawPath(outline(n, r, r * inner(n, skip)), fill);
      final cut = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line.strokeWidth
        ..color = ground;
      canvas.drawPath(star(n, skip, r * 0.62), cut);
    }

    // Overlapping circles, the way such rosettes are drawn with a compass.
    void rosette(int n) {
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(at(r * 0.5, i / n), r * 0.5, line);
      }
      final hub = outline(n, r * 0.42, r * 0.42 * inner(n, n ~/ 2 - 1) * 1.4);
      canvas.drawPath(hub, fill);
    }

    switch (pattern) {
      case 'octagon':
        canvas.drawPath(star(8, 1, r, turn: 1 / 16), fill);
        canvas.drawPath(
          star(8, 3, r * 0.8, turn: 1 / 16),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = line.strokeWidth
            ..color = ground,
        );
      case 'hexagon':
        canvas.drawPath(star(6, 1, r), fill);
        final cut = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = line.strokeWidth
          ..color = ground;
        for (final (radius, turn) in [
          (0.866, 1 / 12),
          (0.75, 0.0),
          (0.5, 0.0),
        ]) {
          canvas.drawPath(star(6, 1, r * radius, turn: turn), cut);
        }
      case 'star10':
        solid(10, 3);
      case 'star12':
        solid(12, 4);
      case 'star16':
        solid(16, 5);
      case 'rosette8':
        rosette(8);
      case 'rosette10':
        rosette(10);
      case 'rosette12':
        rosette(12);
      case 'rosette16':
        rosette(16);
      default:
        solid(8, 2);
    }
  }

  @override
  bool shouldRepaint(_EmblemPainter old) =>
      pattern != old.pattern ||
      frame != old.frame ||
      ink != old.ink ||
      ground != old.ground;
}
