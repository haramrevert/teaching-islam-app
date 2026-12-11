import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/features/reading/reading_screen.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reading settings', () {
    const phrase = {'arabic': 'سلام', 'transliteration': 'salām', 'translation': 'peace'};

    double arabicFontSize(WidgetTester tester) =>
        tester.widget<Text>(find.text('سلام')).style!.fontSize!;

    testWidgets('Arabic lines grow with the Arabic size setting, English does not', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = ReadingPrefs();
      await tester.pumpWidget(ReadingScope(
        prefs: prefs,
        child: const MaterialApp(home: Scaffold(body: ArabicTriad(phrase: phrase))),
      ));
      final before = arabicFontSize(tester);
      final englishBefore = tester.widget<Text>(find.text('peace')).style!.fontSize;

      await tester.runAsync(() => prefs.setArabicScale(1.5));
      await tester.pump();

      expect(arabicFontSize(tester), closeTo(before * 1.5, 0.01));
      expect(tester.widget<Text>(find.text('peace')).style!.fontSize, englishBefore);
    });

    testWidgets('settings are saved and loaded again', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        final a = ReadingPrefs();
        await a.setArabicScale(1.3);
        await a.setTextScale(1.2);
        final b = ReadingPrefs();
        await b.load();
        expect(b.arabicScale, closeTo(1.3, 0.001));
        expect(b.textScale, closeTo(1.2, 0.001));
        await b.setTextScale(null);
        final c = ReadingPrefs();
        await c.load();
        expect(c.textScale, isNull);
      });
    });

    testWidgets('the reading screen shows a three-line preview and both controls', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = ReadingPrefs();
      await tester.pumpWidget(ReadingScope(
        prefs: prefs,
        child: const MaterialApp(home: ReadingScreen()),
      ));
      expect(find.text('ashhadu an lā ilāha illā-llāh'), findsOneWidget);
      expect(find.text('Arabic size'), findsOneWidget);
      expect(find.text('Text size'), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      expect(find.text('Text size'), findsOneWidget);
    });
  });
}
