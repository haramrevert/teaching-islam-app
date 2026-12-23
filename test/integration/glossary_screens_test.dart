import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/glossary/glossary_screen.dart';
import 'package:teaching_islam/screens/word_screen.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets('the glossary lists every word, filters, and opens a word page', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Explore'));
    await tapAndWait(tester, find.text('Glossary'));
    expect(find.byType(GlossaryScreen), findsOne);
    expect(find.text('A'), findsOne);

    await tester.enterText(find.byType(TextField), 'pilgrimage');
    await tester.pumpAndSettle();
    expect(find.text('ḥajj'), findsOne);
    await tapAndWait(tester, find.text('ḥajj'));
    expect(find.byType(WordScreen), findsOne);

    await tapAndWait(tester, find.byTooltip('Back'));
    await tester.enterText(find.byType(TextField), 'xqvj');
    await tester.pumpAndSettle();
    expect(find.text('No word matches "xqvj".'), findsOne);
  });
}
