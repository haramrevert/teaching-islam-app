import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../game/skill_tree.dart';
import 'map_plan.dart';

/// The map's colours and shapes in the look the learner chose.
class MapStyle {
  MapStyle(this.look, this.colors);

  factory MapStyle.of(BuildContext context) =>
      MapStyle(AppLook.of(context), AppColors.of(context));

  final AppLook look;
  final AppColors colors;

  bool get gilded => look == AppLook.manuscript;
  bool get square => look == AppLook.ledger;
  bool get starry => look == AppLook.geometric;

  /// Lines and shapes of what cannot be done yet: faded, but still there.
  Color get faint => Color.lerp(colors.canvas, colors.muted, 0.42)!;
  Color get faintFill => Color.lerp(colors.canvas, colors.muted, 0.16)!;
  Color get circle => Color.lerp(colors.canvas, colors.muted, 0.3)!;

  /// Gold leaf. In light mode the manuscript's accent is its blue ink, so gold is its own.
  Color get gold => colors.isDark ? colors.accent : const Color(0xFF8A6410);

  /// The ring around what is still remembered days later.
  Color get remembered => gilded ? gold : colors.ink;

  Color subject(Color color) => colors.readable(color);

  /// What is passed. Gold in the manuscript, else the subject's own colour.
  Color done(Color color) => gilded ? gold : subject(color);

  TextStyle label({
    bool faded = false,
    bool strong = false,
    double size = 14,
  }) => TextStyle(
    fontFamily: look.bodyFont,
    fontSize: size,
    height: 1.22,
    fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
    color: faded ? colors.muted : colors.ink,
    shadows: halo,
  );

  /// Keeps a name readable where a line runs behind it.
  List<Shadow> get halo => [
    for (final o in const [
      Offset(2, 0),
      Offset(-2, 0),
      Offset(0, 2),
      Offset(0, -2),
      Offset(1.5, 1.5),
      Offset(-1.5, -1.5),
      Offset(1.5, -1.5),
      Offset(-1.5, 1.5),
    ])
      Shadow(color: colors.canvas, offset: o, blurRadius: 1),
  ];

  @override
  bool operator ==(Object other) =>
      other is MapStyle && other.look == look && other.colors == colors;

  @override
  int get hashCode => Object.hash(look, colors);
}

/// The quiet ground behind the map. It does not move with it.
class MapBackdrop extends StatelessWidget {
  const MapBackdrop({super.key});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _BackdropPainter(MapStyle.of(context)),
      size: Size.infinite,
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.style);

  final MapStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final c = style.colors;
    canvas.clipRect(Offset.zero & size);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Color.lerp(c.canvas, c.line, c.isBlack ? 0.45 : 0.6)!;
    if (style.look == AppLook.graph && c.isDark && !c.isBlack) {
      final glow = Color.lerp(c.canvas, c.accent, 0.13)!;
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, 0.5),
            radius: 1,
            colors: [glow, glow.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    } else if (style.starry) {
      _stars(canvas, size, line);
    } else if (style.look == AppLook.desert) {
      _contours(canvas, size, line);
    } else if (style.gilded) {
      final all = Offset.zero & size;
      canvas
        ..drawRect(all.deflate(5.5), line..color = style.gold)
        ..drawRect(all.deflate(12.5), line)
        ..drawRect(
          all.deflate(9),
          line
            ..strokeWidth = 3
            ..color = Color.lerp(c.canvas, const Color(0xFF3B63B5), 0.6)!,
        );
    }
  }

  /// Interlaced eight-pointed stars.
  void _stars(Canvas canvas, Size size, Paint line) {
    const cell = 74.0;
    final path = Path();
    for (var y = cell / 2; y < size.height + cell; y += cell) {
      for (var x = cell / 2; x < size.width + cell; x += cell) {
        for (final r in const [cell * 0.5, cell * 0.34]) {
          for (final turn in const [0.0, math.pi / 4]) {
            path.addPolygon([
              for (var i = 0; i < 4; i++)
                Offset(x, y) + Offset.fromDirection(turn + i * math.pi / 2, r),
            ], true);
          }
        }
        for (var i = 0; i < 8; i++) {
          final a = math.pi / 8 + i * math.pi / 4;
          final from = Offset(x, y) + Offset.fromDirection(a, cell * 0.355);
          final to = Offset(x, y) + Offset.fromDirection(a, cell * 0.7);
          path
            ..moveTo(from.dx, from.dy)
            ..lineTo(to.dx, to.dy);
        }
      }
    }
    canvas.drawPath(path, line);
  }

  /// Height lines, as on a map of bare hills.
  void _contours(Canvas canvas, Size size, Paint line) {
    double height(double x, double y) =>
        math.sin(x * .011 + 1.3) +
        math.sin(y * .009 - x * .006) * 1.1 +
        math.sin((x + y) * .017 + 2) * .45 +
        math.sin(y * .023 + 4) * .3;
    const g = 10.0;
    for (var k = -9; k <= 9; k++) {
      final path = Path();
      for (var y = 0.0; y < size.height; y += g) {
        for (var x = 0.0; x < size.width; x += g) {
          final a = height(x, y) - k * .28;
          final b = height(x + g, y) - k * .28;
          final c = height(x + g, y + g) - k * .28;
          final d = height(x, y + g) - k * .28;
          final cut = [
            if (a * b < 0) Offset(x + g * a / (a - b), y),
            if (b * c < 0) Offset(x + g, y + g * b / (b - c)),
            if (d * c < 0) Offset(x + g * d / (d - c), y + g),
            if (a * d < 0) Offset(x, y + g * a / (a - d)),
          ];
          for (var i = 0; i + 1 < cut.length; i += 2) {
            path
              ..moveTo(cut[i].dx, cut[i].dy)
              ..lineTo(cut[i + 1].dx, cut[i + 1].dy);
          }
        }
      }
      canvas.drawPath(path, line..strokeWidth = k % 4 == 0 ? 1.8 : 1);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => style != old.style;
}

/// Draws the parts both maps are made of.
class MapPen {
  MapPen(this.canvas, this.style);

  final Canvas canvas;
  final MapStyle style;

  AppColors get _c => style.colors;

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  void circle(Offset at, double r, Color color, double width) =>
      canvas.drawCircle(at, r, _stroke(color, width));

  static Path _path(List<Offset> points) => Path()..addPolygon(points, false);

  void line(List<Offset> points, Color color, double width) =>
      canvas.drawPath(_path(points), _stroke(color, width));

  /// The part of a line between two shares of its length.
  void part(
    List<Offset> points,
    double from,
    double to,
    Color color,
    double width,
  ) {
    final metrics = _path(points).computeMetrics().toList();
    if (metrics.isEmpty) return;
    final PathMetric m = metrics.first;
    canvas.drawPath(
      m.extractPath(m.length * from, m.length * to),
      _stroke(color, width)..strokeCap = StrokeCap.round,
    );
  }

  Path _outline(Offset at, double r, bool isTest) {
    if (isTest) {
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: r * 2.5, height: r * 1.64),
          Radius.circular(style.square ? 0 : r * 0.16),
        ),
      );
    }
    if (style.square) {
      return Path()..addRect(Rect.fromCircle(center: at, radius: r * 0.9));
    }
    if (style.starry) {
      return Path()..addPolygon([
        for (var i = 0; i < 16; i++)
          at +
              Offset.fromDirection(
                -math.pi / 2 + i * math.pi / 8,
                r * (i.isEven ? 1.1 : 0.87),
              ),
      ], true);
    }
    return Path()..addOval(Rect.fromCircle(center: at, radius: r));
  }

  /// A topic. [fill] from 0 to 1 is how far it has filled, for the moment it is passed.
  void node(
    MapNode n,
    Offset at,
    double r,
    Color subject, {
    double fill = 1,
    double open = 1,
    bool next = false,
    double zoom = 1,
  }) {
    final done = n.isDone && fill > 0;
    final faded = n.isFaded || (open < 0.5 && !n.isDone);
    final color = style.done(subject);
    final outline = _outline(at, r, n.isTest);
    if (r < 7) {
      canvas.drawPath(
        outline,
        Paint()
          ..color = done
              ? color
              : faded
              ? style.faint
              : _c.canvas,
      );
      if (!done && !faded) canvas.drawPath(outline, _stroke(_c.ink, 1.4));
      if (n.state == TopicState.rooted) {
        circle(at, r + 2.2, style.remembered, 1.1);
      }
      if (next) circle(at, r + 4, _c.ink, 1.6);
      return;
    }
    canvas.drawPath(outline, Paint()..color = _c.canvas);
    canvas.drawPath(outline, Paint()..color = style.faintFill);
    if (n.state == TopicState.planned) {
      for (final m in outline.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 10) {
          canvas.drawPath(m.extractPath(d, d + 5), _stroke(style.faint, 1.5));
        }
      }
    } else {
      canvas.drawPath(
        outline,
        _stroke(
          faded
              ? style.faint
              : done
              ? color
              : _c.ink,
          faded ? 1.5 : math.max(1.6, 2.4 * zoom),
        ),
      );
    }
    if (done) {
      canvas
        ..save()
        ..clipPath(outline)
        ..drawCircle(at, r * 1.4 * fill, Paint()..color = color)
        ..restore();
      if (style.gilded) {
        canvas.drawPath(
          _outline(at, r * 0.82, n.isTest),
          _stroke(_c.canvas, 1.4),
        );
      }
    }
    if (r > 9) {
      final on = done && fill > 0.5;
      _sign(
        n,
        at,
        r * 0.44,
        done: on,
        faded: faded,
        color: on
            ? _onColor(color)
            : faded
            ? _c.muted
            : _c.ink,
      );
    }
    if (n.state == TopicState.rooted) {
      circle(at, r + 5.5 * math.max(0.6, zoom), style.remembered, 2 * zoom);
    }
    if (next) circle(at, r + math.max(4, 8 * zoom), _c.ink, 2.4 * zoom);
  }

  static Color _onColor(Color color) =>
      color.computeLuminance() > 0.18 ? const Color(0xFF14110D) : Colors.white;

  /// Every state has its own sign, so nobody needs to tell colours apart.
  void _sign(
    MapNode n,
    Offset at,
    double size, {
    required bool done,
    required bool faded,
    required Color color,
  }) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(size / 10);
    final fill = Paint()..color = color;
    Paint pen(double w) => _stroke(color, w)..strokeCap = StrokeCap.round;
    if (done) {
      canvas.drawPath(
        _path(const [Offset(-6.5, .5), Offset(-2, 5), Offset(7, -5)]),
        pen(2.6),
      );
    } else if (n.state == TopicState.planned) {
      for (final x in const [-5.0, 0.0, 5.0]) {
        canvas.drawCircle(Offset(x, 0), 1.4, fill);
      }
    } else if (faded) {
      canvas
        ..drawRRect(
          RRect.fromLTRBR(-5, -1, 5, 7, const Radius.circular(1.6)),
          fill,
        )
        ..drawArc(
          Rect.fromCircle(center: const Offset(0, -1), radius: 3.4),
          math.pi,
          math.pi,
          false,
          pen(1.8),
        );
    } else if (n.isTest) {
      for (final y in const [-4.0, 0.0, 4.0]) {
        canvas.drawLine(Offset(-7, y), Offset(7, y), pen(2));
      }
    } else {
      // An open book.
      for (final side in const [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(side, -5)
            ..quadraticBezierTo(side * 5, -7, side * 9.5, -6)
            ..lineTo(side * 9.5, 5)
            ..quadraticBezierTo(side * 5, 4, side, 6.5)
            ..close(),
          fill,
        );
      }
    }
    canvas.restore();
  }

  /// A subject's own circle, with the share that is passed on its rim.
  void hub(Offset at, double r, Color subject, double progress) {
    final ink = style.subject(subject);
    canvas.drawCircle(
      at,
      r,
      Paint()..color = Color.lerp(_c.canvas, ink, 0.28)!,
    );
    final width = math.max(2.4, r * 0.2);
    circle(at, r, Color.lerp(_c.canvas, ink, 0.5)!, width);
    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: at, radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      _stroke(style.done(subject), width),
    );
    if (progress >= 1) {
      canvas.drawCircle(at, r * 0.74, Paint()..color = style.done(subject));
    }
  }
}
