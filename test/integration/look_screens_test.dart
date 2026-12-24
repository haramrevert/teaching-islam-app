import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/game_screen.dart';
import 'package:teaching_islam/features/glossary/glossary_screen.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/features/reading/reading_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/section_screen.dart';
import 'package:teaching_islam/theme/app_colors.dart';
import 'package:teaching_islam/theme/app_look.dart';

import '../support/app_driver.dart';
import '../support/readable.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('a tester puts a look on the app and takes it off again', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
    await tapAndWait(
      tester,
      find.text('Which look should the app start with?'),
    );

    Color page() =>
        Theme.of(tester.element(find.text('Your opinion')))
            .scaffoldBackgroundColor;
    final usual = page();
    await tapAndWait(tester, find.text('Use in the app').first);
    expect(page(), AppLook.graph.light.canvas);
    expect(find.text('Back to Classic'), findsOneWidget);

    await tapAndWait(tester, find.text('Back to Classic'));
    expect(page(), usual);
    expect(find.text('Back to Classic'), findsNothing);
  });

  testWidgets('a learner chooses a look in Settings', (tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tapAndWait(tester, find.text('Reading'));
    final desert = find.text('Desert');
    await tester.scrollUntilVisible(
      desert,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    await tapAndWait(tester, desert);
    expect(
      Theme.of(tester.element(desert)).scaffoldBackgroundColor,
      AppLook.desert.light.canvas,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Desert')),
      isSemantics(isButton: true, isSelected: true),
    );
  });

  for (final look in AppLook.all.skip(1)) {
    testWidgets('the main screens work in the look ${look.id}', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await startApp(tester, profile: (t) => t.muslim = 'no');
      final shell = tester.element(find.byType(AppShell));
      final prefs = ReadingScope.of(shell);

      final content = ContentScope.of(shell);
      final section = content.sections.firstWhere((s) => s.id == 'fiqh');
      final lesson = content.lessonNow('fiqh.purity.1');

      Future<void> visit(Widget screen) async {
        final navigator = Navigator.of(shell);
        navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect([...paleTexts(tester), ...brokenTexts(tester)], isEmpty);
        if (screen is GlossaryScreen) {
          expect(
            tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
            AppColors.of(tester.element(find.byType(GlossaryScreen))).canvas,
          );
        }
        if (screen is SectionScreen) {
          final title = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppBar).last,
              matching: find.text(section.title),
            ),
          );
          expect(title.text.style!.color, Colors.white);
        }
        navigator.pop();
        await tester.pumpAndSettle();
      }

      await tester.runAsync(() => prefs.setLook(look));
      for (final (mode, black, colors) in [
        (ThemeMode.light, false, look.light),
        (ThemeMode.dark, false, look.dark),
        (ThemeMode.dark, true, look.black),
      ]) {
        for (final scale in [1.0, 1.5]) {
          await tester.runAsync(() async {
            await prefs.setThemeMode(mode);
            await prefs.setTrueBlack(black);
            await prefs.setTextScale(scale);
          });
          await tester.pumpAndSettle();
          final theme = Theme.of(shell);
          expect(theme.scaffoldBackgroundColor, colors.canvas);
          expect(theme.textTheme.bodyMedium!.fontFamily, look.bodyFont);
          await tester.tap(find.text('Explore'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('My path').last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await visit(SectionScreen(section: section));
          await visit(const ReadingScreen());
          await visit(const GlossaryScreen());
          await visit(const GameScreen());
          await visit(LessonScreen(section: section, lesson: lesson));
        }
      }
      expect(app.track.muslim, 'no');
    });
  }
}
