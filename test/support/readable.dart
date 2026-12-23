import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The texts on the screen that are too pale against what is behind them: below a
/// contrast of 4.5 to 1, or 3 to 1 for large text (WCAG AA).
///
/// Flutter's own `textContrastGuideline` skips every text that shares a label with
/// another, which is nearly all text in this app's cards and lists.
List<String> paleTexts(WidgetTester tester) {
  final pale = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final root = (element.widget as RichText).text;
    if (_isDisabled(element)) continue;
    final behind = _colorBehind(element);
    if (behind == null) continue;
    root.visitChildren((span) {
      if (span is! TextSpan || (span.text ?? '').trim().isEmpty) return true;
      final style = (root.style ?? const TextStyle()).merge(span.style);
      final color = style.color;
      // Icons are drawn as text too; they are not read.
      if (color == null || style.fontFamily == 'MaterialIcons') return true;
      final size = style.fontSize ?? 14;
      final bold = (style.fontWeight ?? FontWeight.w400).value >= 700;
      final needed = size >= 24 || (bold && size >= 18.66) ? 3.0 : 4.5;
      final ratio = _contrast(Color.alphaBlend(color, behind), behind);
      if (ratio < needed) {
        final text = span.text!.trim();
        pale.add(
          '"${text.substring(0, math.min(30, text.length))}" has a contrast of '
          '${ratio.toStringAsFixed(1)}',
        );
      }
      return true;
    });
  }
  return pale.toList();
}

/// The words on the screen that are split over two lines ("Phon-e"), and the titles in
/// the bar at the top that are cut off. Neither is a layout error to Flutter.
List<String> brokenTexts(WidgetTester tester) {
  final broken = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize) continue;
    final text = paragraph.text.toPlainText();
    if (_arabic.hasMatch(text) && _latin.hasMatch(text)) {
      broken.add('"$text" mixes Arabic and English on one line');
    }
    for (final word in _word.allMatches(text)) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
      );
      if (boxes.isEmpty) continue;
      // A second line starts below the middle of the first.
      final first = boxes.first;
      final middle = (first.top + first.bottom) / 2;
      if (boxes.any((b) => b.top > middle)) {
        broken.add('"${word[0]}" is split over two lines');
      }
    }
    if (paragraph.didExceedMaxLines &&
        element.findAncestorWidgetOfExactType<AppBar>() != null) {
      broken.add('the title "$text" is cut off');
    }
  }
  return broken.toList();
}

final _arabic = RegExp(r'\p{Script=Arabic}', unicode: true);
final _latin = RegExp(r'\p{Script=Latin}', unicode: true);

/// A run of letters, marks, digits and the signs that belong to a word.
final _word = RegExp(r"[\p{L}\p{M}\p{N}.,'’ʿʾ]+", unicode: true);

double _contrast(Color a, Color b) {
  final light = math.max(a.computeLuminance(), b.computeLuminance());
  final dark = math.min(a.computeLuminance(), b.computeLuminance());
  return (light + 0.05) / (dark + 0.05);
}

bool _isDisabled(Element element) {
  var disabled = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is ButtonStyleButton) {
      disabled = !widget.enabled;
      return false;
    }
    return true;
  });
  return disabled;
}

/// The colour painted behind [element], or null when it cannot be told.
Color? _colorBehind(Element element) {
  final layers = <Color>[];
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    final Color? color;
    if (widget is ColoredBox) {
      color = widget.color;
    } else if (widget is DecoratedBox &&
        widget.position == DecorationPosition.background) {
      final decoration = widget.decoration;
      color = switch (decoration) {
        BoxDecoration(:final color) => color,
        ShapeDecoration(:final color) => color,
        _ => null,
      };
    } else if (widget is PhysicalModel) {
      color = widget.color;
    } else if (widget is PhysicalShape) {
      color = widget.color;
    } else {
      color = null;
    }
    if (color != null && color.a > 0) layers.add(color);
    return color == null || color.a < 1;
  });
  if (layers.isEmpty || layers.last.a < 1) return null;
  return layers.reversed.reduce(
    (below, above) => Color.alphaBlend(above, below),
  );
}
