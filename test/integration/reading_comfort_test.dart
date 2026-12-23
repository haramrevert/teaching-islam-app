import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/theme/app_colors.dart';
import 'package:teaching_islam/widgets/blocks.dart';

import '../support/app_driver.dart';

/// The letter spacing a piece of text is drawn with, after every style is merged.
double spacingOf(WidgetTester tester, Finder text) {
  final rich = tester.widget<RichText>(
    find.descendant(of: text, matching: find.byType(RichText)).first,
  );
  return rich.text.style?.letterSpacing ?? 0;
}

void main() {
  const phrase = {
    'arabic': 'سَلَام',
    'transliteration': 'salām',
    'translation': 'peace',
  };

  testWidgets('spacing and calmer motion are saved and loaded again', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      final a = ReadingPrefs();
      await a.setSpacing(2);
      await a.setCalmMotion(true);
      final b = ReadingPrefs();
      await b.load();
      expect(b.spacing, 2);
      expect(b.calmMotion, isTrue);
      await b.reset();
      final c = ReadingPrefs();
      await c.load();
      expect(c.spacing, 0, reason: 'reset puts spacing back');
      expect(c.calmMotion, isTrue, reason: 'reset is about sizes and spacing');
    });
  });

  testWidgets(
    'wider spacing widens English and transliteration, never Arabic',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(AppColors.light, spacing: 2),
          home: const Scaffold(body: ArabicTriad(phrase: phrase)),
        ),
      );
      final widest = ReadingPrefs.spacingFor(2).letter;
      expect(spacingOf(tester, find.text('peace')), widest);
      expect(spacingOf(tester, find.text('salām')), widest);
      expect(spacingOf(tester, find.byType(ArabicText)), 0);
    },
  );

  testWidgets('the settings change a lesson, and calmer motion stops slides', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tapAndWait(tester, find.text('Reading'));
    await tapAndWait(tester, find.text('Widest'));
    await tapAndWait(tester, find.text('Calmer motion'));
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.byTooltip('Back'));

    final context = tester.element(find.text('Continue with'));
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    final builders = Theme.of(context).pageTransitionsTheme.builders;
    expect(
      builders.values.whereType<ZoomPageTransitionsBuilder>(),
      isEmpty,
      reason: 'no zooming page change on any platform',
    );

    await tapAndWait(tester, find.text('Continue with'));
    final lesson = find.byType(LessonScreen);
    final summary = tester.widget<LessonScreen>(lesson).lesson.summary;
    expect(
      spacingOf(tester, find.text(summary).first),
      ReadingPrefs.spacingFor(2).letter,
    );
    await tester.scrollUntilVisible(
      find.byType(ArabicText),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    expect(spacingOf(tester, find.byType(ArabicText).first), 0);
  });
}
