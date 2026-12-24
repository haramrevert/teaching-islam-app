import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../arabic/arabic_blocks.dart';
import '../skills/skill_store.dart';
import 'trace_target.dart';

/// One shape of a letter, and where in a word it is used.
typedef _Shape = ({String text, String place});

List<_Shape> _shapesOf(Map<String, dynamic> letter) {
  final glyph = letter['letter'] as String;
  final shapes = letterShapes(glyph, joins: letter['joins'] as bool? ?? true);
  return [
    (text: glyph, place: 'on its own'),
    if (shapes.start != glyph) (text: shapes.start, place: 'at the start'),
    if (shapes.middle != null) (text: shapes.middle!, place: 'in the middle'),
    (text: shapes.end, place: 'at the end'),
  ];
}

/// Tracing letters with a finger, one shape after another. Nothing here is needed to go on
/// with a lesson.
class TraceScreen extends StatefulWidget {
  const TraceScreen({
    super.key,
    required this.letters,
    this.first = 0,
    required this.color,
  });

  /// Letters as the `letters` block has them.
  final List<Map<String, dynamic>> letters;

  /// The letter to begin with.
  final int first;
  final Color color;

  @override
  State<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends State<TraceScreen> {
  late int _letter = widget.first;
  int _shape = 0;
  final Set<int> _traced = {};
  final List<List<Offset>> _strokes = [];
  TraceTarget? _target;
  TraceResult? _result;

  Map<String, dynamic> get _current => widget.letters[_letter];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final letter = _letter, shape = _shape;
    final target = await TraceTarget.of(_shapesOf(_current)[shape].text);
    if (mounted && letter == _letter && shape == _shape) {
      setState(() => _target = target);
    }
  }

  void _clear() => setState(() {
    _strokes.clear();
    _result = null;
  });

  void _go({required int letter, required int shape}) {
    if (letter != _letter) _traced.clear();
    setState(() {
      _letter = letter;
      _shape = shape;
      _target = null;
      _strokes.clear();
      _result = null;
    });
    _load();
  }

  void _check() {
    final result = _target!.check(_strokes);
    setState(() => _result = result);
    if (!result.right) return;
    _traced.add(_shape);
    if (_traced.length == _shapesOf(_current).length) {
      SkillScope.maybeOf(context)
          ?.practised(Skill.writing, 'trace.${_current['letter']}');
    }
  }

  String _verdict(TraceResult r) {
    if (r.right) return 'Well traced.';
    if (r.partMissing) {
      return 'A part of the letter is still missing. Have you drawn its dots?';
    }
    if (r.strayed > TraceResult.allowedStray) {
      return 'You left the letter in some places. Try again, closer to it.';
    }
    return 'Not all of the letter is drawn over yet. You can go on drawing.';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shapes = _shapesOf(_current);
    final lastShape = _shape == shapes.length - 1;
    final last = lastShape && _letter == widget.letters.length - 1;
    final result = _result;
    final done = result?.right ?? false;
    void next() => last
        ? Navigator.of(context).pop()
        : lastShape
        ? _go(letter: _letter + 1, shape: 0)
        : _go(letter: _letter, shape: _shape + 1);
    final nextLabel = last
        ? 'Done'
        : lastShape
        ? 'Next letter: ${widget.letters[_letter + 1]['name']}'
        : 'Next shape';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(widget.color),
        foregroundColor: Colors.white,
        title: const OneLine('Trace the letter'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              _current['name'] as String,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            Text(
              '${shapes[_shape].place} (${_shape + 1} of ${shapes.length})',
              style: TextStyle(fontSize: 15, color: c.body),
            ),
            const SizedBox(height: 12),
            Center(
              child: LayoutBuilder(
                builder: (context, box) {
                  final side = min(box.maxWidth, 340.0);
                  return _DrawingArea(
                    key: const ValueKey('trace-area'),
                    side: side,
                    label:
                        'Drawing area: ${_current['name']}, '
                        '${shapes[_shape].place}',
                    text: shapes[_shape].text,
                    target: _target,
                    strokes: _strokes,
                    color: done ? const Color(0xFF047857) : widget.color,
                    onStart: (p) => setState(() {
                      if (done) _strokes.clear();
                      _result = null;
                      _strokes.add([p]);
                    }),
                    onMove: (p) => setState(() => _strokes.last.add(p)),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                result == null
                    ? 'Arabic runs from right to left. Draw the body of the letter '
                          'first and its dots last.'
                    : _verdict(result),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: c.ink,
                  fontWeight: result == null ? null : FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.color,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: done
                  ? next
                  : _strokes.isEmpty || _target == null
                  ? null
                  : _check,
              child: Text(
                done ? nextLabel : 'Check',
                textAlign: TextAlign.center,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _strokes.isEmpty ? null : _clear,
                  child: const Text('Clear'),
                ),
                if (!done)
                  TextButton(
                    onPressed: next,
                    child: Text(last ? 'Close' : 'Skip'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawingArea extends StatelessWidget {
  const _DrawingArea({
    super.key,
    required this.side,
    required this.label,
    required this.text,
    required this.target,
    required this.strokes,
    required this.color,
    required this.onStart,
    required this.onMove,
  });

  final double side;
  final String label;
  final String text;
  final TraceTarget? target;
  final List<List<Offset>> strokes;
  final Color color;
  final ValueChanged<Offset> onStart;
  final ValueChanged<Offset> onMove;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: side,
        child: RawGestureDetector(
          // Takes the finger at once, so that drawing down never scrolls the page.
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new,
                  (_) {},
                ),
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => onStart(e.localPosition / side),
            onPointerMove: (e) => onMove(e.localPosition / side),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CustomPaint(
                  painter: _TracePainter(
                    text: text,
                    target: target,
                    strokes: strokes,
                    points: strokes.fold(0, (n, s) => n + s.length),
                    guide: Color.alphaBlend(
                      c.muted.withValues(alpha: 0.35),
                      c.card,
                    ),
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({
    required this.text,
    required this.target,
    required this.strokes,
    required this.points,
    required this.guide,
    required this.color,
  });

  final String text;
  final TraceTarget? target;
  final List<List<Offset>> strokes;

  /// How many points there are, because [strokes] itself is changed in place.
  final int points;
  final Color guide;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width;
    final t = target;
    if (t == null) return;
    TraceTarget.painter(text, t.fontSize * side, guide)
      ..paint(canvas, t.origin * side)
      ..dispose();
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.035
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in strokes) {
      final path = Path()..moveTo(s.first.dx * side, s.first.dy * side);
      // A tap draws a dot.
      if (s.length == 1) {
        path.lineTo(s.first.dx * side + 0.1, s.first.dy * side);
      }
      for (final p in s.skip(1)) {
        path.lineTo(p.dx * side, p.dy * side);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) =>
      old.points != points ||
      old.strokes.length != strokes.length ||
      old.target != target ||
      old.text != text ||
      old.color != color ||
      old.guide != guide;
}
