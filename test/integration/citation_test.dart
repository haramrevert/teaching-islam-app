import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  testWidgets('only quotes with Arabic letters are set right to left', (
    tester,
  ) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);

    Future<TextDirection> directionOf(String quote) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CitationView(
              citation: {'kind': 'web', 'quote': quote},
              content: content,
            ),
          ),
        ),
      );
      return tester
          .renderObject<RenderParagraph>(
            find.byWidgetPredicate(
              (w) => w is RichText && w.text.toPlainText() == quote,
            ),
          )
          .textDirection;
    }

    expect(
      await directionOf('This stage takes around 7 years.'),
      TextDirection.ltr,
    );
    expect(await directionOf('السبق حرف، والتكرار ألف'), TextDirection.rtl);
  });
}
