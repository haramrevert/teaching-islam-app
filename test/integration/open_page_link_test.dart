import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:teaching_islam/widgets/blocks.dart';

import '../support/readable.dart';

Future<void> _show(WidgetTester tester, String url, {double width = 320}) =>
    tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: OpenPageLink(url: url),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('a short website name stays on the link line', (tester) async {
    await _show(tester, 'https://shamela.ws/book/1/2');
    expect(find.text('Open page · shamela.ws'), findsOneWidget);
    expect(brokenTexts(tester), isEmpty);
  });

  testWidgets('a long website name is never split over two lines', (
    tester,
  ) async {
    // Large text on a narrow screen: the name does not fit beside the label.
    await _show(
      tester,
      'https://mouwahidoundruze.gov.lb/maaref/1/65',
      width: 200,
    );
    expect(find.text('mouwahidoundruze.gov.lb'), findsOneWidget);
    expect(find.text('Open page ·'), findsOneWidget);
    expect(brokenTexts(tester), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
