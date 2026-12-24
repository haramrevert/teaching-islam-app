import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';

/// One step of the path as a picture shows it.
typedef PictureStep = ({bool done, Color color});

/// The learner's whole path as one quiet picture in the style of the chosen look, with how
/// far they are in words. More of its lines are inked with every step done. It stands still.
class PathPicture extends StatelessWidget {
  const PathPicture({
    super.key,
    required this.stages,
    required this.current,
    required this.title,
  });

  /// The steps of each stage, in the order of the path.
  final List<List<PictureStep>> stages;

  /// The place in [stages] of the stage the learner is in.
  final int current;

  /// The name of that stage.
  final String title;

  int get _total => stages.fold(0, (n, s) => n + s.length);
  int get _done => stages.fold(0, (n, s) => n + s.where((x) => x.done).length);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final part = _total == 0 ? 0.0 : _done / _total;
    return switch (AppLook.of(context).startPicture) {
      StartPicture.columns => _columns(context, c),
      StartPicture.star => _star(context, c, part),
      StartPicture.medallion => _medallion(context, c),
      StartPicture.dunes => _dunes(context, c, part),
      StartPicture.none || StartPicture.map => const SizedBox.shrink(),
    };
  }

  /// Ledger: a column for each stage, a block for each step.
  Widget _columns(BuildContext context, AppColors c) {
    final tallest = stages.fold(1, (n, s) => max(n, s.length));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _words(context),
        const SizedBox(height: 12),
        SizedBox(
          height: min(tallest * 13.0, 176) + 8,
          child: CustomPaint(painter: _ColumnsPainter(stages, current, c)),
        ),
      ],
    );
  }

  /// Geometric: a star drawn with compass and ruler, the numbers in its centre.
  Widget _star(BuildContext context, AppColors c, double part) => Column(
    children: [
      SizedBox.square(
        dimension: 220,
        child: CustomPaint(
          painter: _StarPainter(part, c),
          child: Center(
            // The circle in the centre has a fixed size, so the numbers shrink to fit it.
            child: SizedBox.square(
              dimension: 46,
              child: FittedBox(
                child: MergeSemantics(
                  child: Column(
                    children: [
                      Text(
                        '$_done',
                        style: AppLook.of(context)
                            .title(TextStyle(fontSize: 24, color: c.ink)),
                      ),
                      Text(
                        'of $_total',
                        semanticsLabel: 'of $_total steps done',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      _words(context, count: false, align: TextAlign.center),
    ],
  );

  /// Manuscript: a medallion like those in the margins of old copies, a petal for each stage.
  Widget _medallion(BuildContext context, AppColors c) => Row(
    children: [
      Expanded(child: _words(context)),
      const SizedBox(width: 12),
      SizedBox.square(
        dimension: 112,
        child: CustomPaint(
          painter: _MedallionPainter([
            for (final s in stages)
              s.isEmpty ? 0 : s.where((x) => x.done).length / s.length,
          ], c),
        ),
      ),
    ],
  );

  /// Desert: dunes as contour lines under a low sun. The nearest are inked first.
  Widget _dunes(BuildContext context, AppColors c, double part) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 170,
        child: ClipRect(child: CustomPaint(painter: _DunesPainter(part, c))),
      ),
      const SizedBox(height: 12),
      _words(context),
    ],
  );

  Widget _words(
    BuildContext context, {
    bool count = true,
    TextAlign align = TextAlign.start,
  }) {
    final c = AppColors.of(context);
    final small = TextStyle(fontSize: 13, color: c.muted);
    return Column(
      crossAxisAlignment: align == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text('Stage ${current + 1} of ${stages.length}', style: small),
        const SizedBox(height: 2),
        Text(
          title,
          textAlign: align,
          style: AppLook.of(context)
              .title(TextStyle(fontSize: 22, height: 1.2, color: c.ink)),
        ),
        if (count) ...[
          const SizedBox(height: 4),
          Text('$_done of $_total steps done', style: small),
        ],
      ],
    );
  }
}

/// Repaints when the colours or the progress change.
abstract class _PicturePainter extends CustomPainter {
  const _PicturePainter(this.state, this.c);

  final Object state;
  final AppColors c;

  Paint stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;

  @override
  bool shouldRepaint(_PicturePainter old) => old.state != state || old.c != c;
}

class _ColumnsPainter extends _PicturePainter {
  _ColumnsPainter(this.stages, this.current, AppColors c)
    : super(
        '$current ${stages.map((s) => s.map((x) => x.done ? 1 : 0).join()).join(' ')}',
        c,
      );

  final List<List<PictureStep>> stages;
  final int current;

  @override
  void paint(Canvas canvas, Size size) {
    if (stages.isEmpty) return;
    const gap = 4.0;
    final tallest = stages.fold(1, (n, s) => max(n, s.length));
    final width = (size.width - gap * (stages.length - 1)) / stages.length;
    final step = (size.height - 8) / tallest;
    for (final (i, stage) in stages.indexed) {
      final x = i * (width + gap);
      for (final (j, s) in stage.indexed) {
        final block = Rect.fromLTWH(
          x,
          size.height - 8 - (j + 1) * step,
          width,
          max(step - min(3, step * 0.3), 1),
        );
        if (s.done) {
          canvas.drawRect(block, Paint()..color = c.readable(s.color));
        } else {
          canvas.drawRect(block.deflate(0.5), stroke(c.line, 1));
        }
      }
      if (i == current) {
        canvas.drawRect(
          Rect.fromLTWH(x, size.height - 4, width, 3),
          Paint()..color = c.ink,
        );
      }
    }
  }
}

class _StarPainter extends _PicturePainter {
  const _StarPainter(super.part, super.c);

  /// Radius, and how many of the sixteen points each line skips; from the centre outwards.
  static const _rings = [
    (84, 4),
    (84, 6),
    (132, 3),
    (132, 5),
    (196, 5),
    (196, 6),
    (196, 7),
  ];
  static const _points = 16;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400);
    const centre = Offset(200, 200);
    Offset at(num r, int i) =>
        centre + Offset.fromDirection(i * 2 * pi / _points - pi / 2, r * 1.0);
    final inked = (state as double) * _rings.length * _points;
    // The lines still to come first, so that the inked ones lie on top. The last one is
    // inked in part: every step on the path shows.
    for (final on in [false, true]) {
      for (final (n, (r, skip)) in _rings.indexed) {
        for (var i = 0; i < _points; i++) {
          final part = on ? (inked - n * _points - i).clamp(0.0, 1.0) : 1.0;
          if (part == 0) continue;
          final from = at(r, i);
          canvas.drawLine(
            from,
            Offset.lerp(from, at(r, i + skip), part)!,
            stroke(on ? c.accent : c.line, on ? 2.6 : 1.8),
          );
        }
      }
    }
    canvas
      ..drawCircle(centre, 197, stroke(c.line, 1.8))
      ..drawCircle(centre, 58, Paint()..color = c.canvas)
      ..drawCircle(centre, 58, stroke(c.accent, 2.6));
  }
}

class _MedallionPainter extends _PicturePainter {
  _MedallionPainter(this.done, AppColors c) : super(done.join(' '), c);

  /// How much of each stage is done, from 0 to 1.
  final List<double> done;

  @override
  void paint(Canvas canvas, Size size) {
    final gold = c.isDark ? c.accent : const Color(0xFF8A6410);
    canvas
      ..scale(size.width / 200)
      ..translate(100, 100)
      ..drawCircle(Offset.zero, 36, stroke(c.accent, 2.4))
      ..drawCircle(Offset.zero, 30, stroke(gold, 1.6));
    final petal = Path()
      ..moveTo(0, -38)
      ..cubicTo(9, -52, 8, -66, 0, -80)
      ..cubicTo(-8, -66, -9, -52, 0, -38);
    for (final part in done) {
      final line = stroke(part == 1 ? gold : c.muted, 1.6);
      if (part > 0) {
        // A petal fills from the ring outwards. It is widest in the middle, so the first
        // lesson of a stage already fills the narrow part at the ring.
        final height = part == 1 ? 42.0 : 8 + 30 * part;
        canvas
          ..save()
          ..clipRect(Rect.fromLTRB(-12, -38 - height, 12, -36))
          ..drawPath(petal, Paint()..color = gold)
          ..restore();
      }
      canvas
        ..drawPath(petal, line)
        ..drawLine(const Offset(0, -86), const Offset(0, -96), line)
        ..rotate(2 * pi / done.length);
    }
  }
}

class _DunesPainter extends _PicturePainter {
  const _DunesPainter(super.part, super.c);

  static const _lines = 30;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(size.width * 0.75, 24), 22, stroke(c.accent, 1.6));
    // Drawn on 400 by 300 and laid against the bottom edge, as wide as the screen.
    canvas
      ..translate(0, size.height)
      ..scale(size.width / 400, size.height / 300)
      ..translate(0, -300);
    final inked = (state as double) * _lines;
    double hump(double u, double at, double width) =>
        exp(-pow((u - at) / width, 2)).toDouble();
    for (var i = 0; i < _lines; i++) {
      final t = i / (_lines - 1);
      final base = 60 + 230 * pow(t, 1.35);
      final path = Path()..moveTo(-8, 340);
      for (var x = -8; x <= 408; x += 8) {
        final u = x / 400;
        final height =
            (18 + 44 * t) * hump(u, 0.3 + 0.22 * sin(t * 5), 0.13 + 0.1 * t) +
            (14 + 30 * t) * hump(u, 0.8 - 0.16 * cos(t * 4), 0.16) +
            3 * sin(u * 9 + t * 7);
        path.lineTo(x.toDouble(), base - height);
      }
      path
        ..lineTo(408, 340)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = c.canvas)
        ..drawPath(path, stroke(c.line, 1.2));
      // The line the learner is at is inked from the left up to where they are.
      final part = (inked - (_lines - 1 - i)).clamp(0.0, 1.0);
      if (part == 0) continue;
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(0, 0, 400 * part, 340))
        ..drawPath(path, stroke(c.accent, 1.6))
        ..restore();
    }
  }
}
