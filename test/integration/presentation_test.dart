import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/presentation/presentation_prefs.dart';
import 'package:teaching_islam/features/presentation/presentation_screen.dart';

import '../support/app_driver.dart';

void main() {
  Future<void> answer(WidgetTester tester, String text) async {
    await tapAndWait(tester, find.text(text));
    await tester.scrollUntilVisible(find.text('Next'), 200);
    await tapAndWait(tester, find.text('Next'));
  }

  PresentationPrefs prefsOf(WidgetTester tester) =>
      PresentationScope.maybeOf(tester.element(find.byType(Scaffold).first))!;

  testWidgets('saying "Yes" turns the stricter choices on, with one line', (
    tester,
  ) async {
    await startApp(tester);
    await answer(tester, 'Yes');
    await answer(tester, 'Another group, or none in particular');
    await tapAndWait(tester, find.text('Little or nothing'));
    await tapAndWait(tester, find.text('Start my path'));

    expect(find.text(muslimPresetNotice), findsOne);
    final prefs = prefsOf(tester);
    expect(
      prefs.noMusic && prefs.noLivingImages && prefs.quietCelebrations,
      isTrue,
    );

    // Every part can be changed, and the change is kept.
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tester.scrollUntilVisible(
      find.text('Sounds and pictures'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndWait(tester, find.text('Sounds and pictures'));
    await tapAndWait(tester, find.text('Quiet celebrations'));
    expect(prefs.quietCelebrations, isFalse);
    final reloaded = PresentationPrefs();
    await tester.runAsync(reloaded.load);
    expect(reloaded.quietCelebrations, isFalse);
    expect(reloaded.noMusic, isTrue);
  });

  testWidgets('"No" leaves everything allowed and says nothing', (
    tester,
  ) async {
    await startApp(tester);
    await answer(tester, 'No');
    await tapAndWait(tester, find.text('Little or nothing'));
    await tapAndWait(tester, find.text('Start my path'));
    expect(find.text(muslimPresetNotice), findsNothing);
    expect(prefsOf(tester).anyOn, isFalse);
  });

  test('the preset never overrides a choice already made', () async {
    SharedPreferences.setMockInitialValues({});
    final p = PresentationPrefs();
    await p.set(noMusic: false);
    expect(await p.applyMuslimPreset(), isFalse);
    expect(p.anyOn, isFalse);

    final fresh = PresentationPrefs();
    SharedPreferences.setMockInitialValues({});
    await fresh.load();
    expect(await fresh.applyMuslimPreset(), isTrue);
    expect(await fresh.applyMuslimPreset(), isFalse, reason: 'only once');
  });
}
