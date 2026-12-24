import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../widgets/blocks.dart';

/// How well a drawing follows a letter.
class TraceResult {
  const TraceResult({
    required this.covered,
    required this.partMissing,
    required this.strayed,
  });

  /// How much of the letter was drawn over, 0 to 1.
  final double covered;

  /// Whether the body is drawn, but a separate part, such as a dot, was left out.
  final bool partMissing;

  /// How much of the drawing lies beside the letter, 0 to 1.
  final double strayed;

  static const neededCover = 0.85;
  static const allowedStray = 0.2;

  bool get right =>
      covered >= neededCover && !partMissing && strayed <= allowedStray;
}

/// Where a letter's ink lies on a square drawing area whose sides run from 0 to 1.
class TraceTarget {
  /// [ink] holds [size] rows of [size] cells.
  TraceTarget({
    required this.size,
    required this.ink,
    this.fontSize = 0,
    this.origin = Offset.zero,
  }) : assert(ink.length == size * size);

  final int size;
  final List<bool> ink;

  /// The font size, and the place of the text's top left corner, that put the letter there
  /// on an area one unit wide.
  final double fontSize;
  final Offset origin;

  /// How far from a finger the letter still counts as drawn over.
  static const reach = 0.06;

  /// How far beside the letter a finger may go.
  static const slack = 0.075;

  /// How much of the area the letter fills.
  static const _fill = 0.7;

  static TextPainter painter(String text, double fontSize, Color color) =>
      TextPainter(
        text: TextSpan(
          text: text,
          locale: ArabicText.locale,
          style: TextStyle(
            fontFamily: 'NotoNaskhArabic',
            fontSize: fontSize,
            color: color,
          ),
        ),
        textDirection: TextDirection.rtl,
        locale: ArabicText.locale,
      )..layout();

  /// Draws [text] with the app's Arabic font and looks where its ink is, so that what is
  /// checked is always the shape the learner sees.
  static Future<TraceTarget> of(String text) async {
    const trial = 100.0;
    const trialSize = 400;
    final first = painter(text, trial, Colors.black);
    final at = Offset(
      (trialSize - first.width) / 2,
      (trialSize - first.height) / 2,
    );
    final ink = await _inkOf(first, at, trialSize);
    first.dispose();
    var box = Rect.zero;
    for (var i = 0; i < ink.length; i++) {
      if (!ink[i]) continue;
      final cell = Rect.fromLTWH(
        (i % trialSize).toDouble(),
        (i ~/ trialSize).toDouble(),
        1,
        1,
      );
      box = box.isEmpty ? cell : box.expandToInclude(cell);
    }
    if (box.isEmpty) throw StateError('No ink for "$text"');
    final scale = _fill / max(box.width, box.height);
    final origin = const Offset(0.5, 0.5) - (box.center - at) * scale;

    const size = 100;
    final fitted = painter(text, trial * scale * size, Colors.black);
    final result = TraceTarget(
      size: size,
      ink: await _inkOf(fitted, origin * size.toDouble(), size),
      fontSize: trial * scale,
      origin: origin,
    );
    fitted.dispose();
    return result;
  }

  static Future<List<bool>> _inkOf(
    TextPainter text,
    Offset at,
    int size,
  ) async {
    final recorder = ui.PictureRecorder();
    text.paint(Canvas(recorder), at);
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    final bytes = (await image.toByteData())!;
    picture.dispose();
    image.dispose();
    return [
      for (var i = 0; i < size * size; i++) bytes.getUint8(i * 4 + 3) > 127,
    ];
  }

  Offset _center(int i) =>
      Offset((i % size + 0.5) / size, (i ~/ size + 0.5) / size);

  /// The cells of each separate part of the letter: its body and its dots.
  late final List<List<int>> parts = _parts();

  List<List<int>> _parts() {
    final seen = <int>{};
    final found = <List<int>>[];
    for (var i = 0; i < ink.length; i++) {
      if (!ink[i] || !seen.add(i)) continue;
      final part = [i];
      for (var at = 0; at < part.length; at++) {
        final x = part[at] % size, y = part[at] ~/ size;
        for (var ny = max(0, y - 1); ny <= min(size - 1, y + 1); ny++) {
          for (var nx = max(0, x - 1); nx <= min(size - 1, x + 1); nx++) {
            final n = ny * size + nx;
            if (ink[n] && seen.add(n)) part.add(n);
          }
        }
      }
      found.add(part);
    }
    return found;
  }

  /// Compares the finger's [strokes], in the same units as the area, with the letter.
  TraceResult check(List<List<Offset>> strokes) {
    final points = [for (final s in strokes) ..._dense(s)];
    if (points.isEmpty) {
      return const TraceResult(covered: 0, partMissing: false, strayed: 0);
    }
    bool near(Offset a, Offset b, double d) => (a - b).distanceSquared <= d * d;
    final body = parts.reduce((a, b) => b.length > a.length ? b : a);
    var all = 0, hit = 0, bodyDrawn = false, partLeftOut = false;
    for (final part in parts) {
      final done = part
          .where((i) => points.any((p) => near(p, _center(i), reach)))
          .length;
      all += part.length;
      hit += done;
      final drawn = done >= part.length / 2;
      if (identical(part, body)) {
        bodyDrawn = drawn;
      } else if (!drawn) {
        partLeftOut = true;
      }
    }
    final cells = [for (final part in parts) ...part].map(_center).toList();
    final beside = points
        .where((p) => !cells.any((c) => near(p, c, slack)))
        .length;
    return TraceResult(
      covered: hit / all,
      partMissing: bodyDrawn && partLeftOut,
      strayed: beside / points.length,
    );
  }

  /// The points of a stroke at even, small distances, so that a fast finger counts as much
  /// as a slow one.
  static List<Offset> _dense(List<Offset> stroke) {
    const step = 0.02;
    final out = <Offset>[if (stroke.isNotEmpty) stroke.first];
    for (var i = 1; i < stroke.length; i++) {
      while ((stroke[i] - out.last).distance >= step) {
        final way = stroke[i] - out.last;
        out.add(out.last + way * (step / way.distance));
      }
    }
    return out;
  }
}
