import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/presentation/presentation_prefs.dart';
import 'package:teaching_islam/features/presentation/presentation_screen.dart';

import '../support/app_driver.dart';

void main() {
  // The switches show only once a feature uses them; these tests stand in for one.
  setUp(() {
    PresentationPrefs.musicInUse = true;
    PresentationPrefs.imagesInUse = true;
    PresentationPrefs.celebrationsInUse = true;
  });
  tearDown(() {
    PresentationPrefs.musicInUse = true;
    PresentationPrefs.imagesInUse = false;
    PresentationPrefs.celebrationsInUse = false;
  });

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

    expect(find.text(muslimPresetNotice()), findsOne);
    // It belongs to My path, and never covers the buttons of another screen.
    await tapAndWait(tester, find.byTooltip('Settings'));
    expect(find.text(muslimPresetNotice()), findsNothing);
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.text('OK'));
    expect(find.text(muslimPresetNotice()), findsNothing);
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
    expect(find.text(muslimPresetNotice()), findsNothing);
    expect(prefsOf(tester).anyOn, isFalse);
  });

  test('the texts name only the choices that exist', () {
    PresentationPrefs.imagesInUse = false;
    PresentationPrefs.celebrationsInUse = false;
    expect(PresentationPrefs.topics, 'music');
    expect(muslimPresetNotice(), contains('avoid music, so'));
    expect(muslimPresetNotice(), isNot(contains('living beings')));
    PresentationPrefs.imagesInUse = true;
    expect(PresentationPrefs.topics, 'music and pictures of living beings');
    expect(
      muslimPresetNotice(),
      contains('avoid music and pictures of living beings, so'),
    );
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

  testWidgets('the line names only what is in the app', (tester) async {
    PresentationPrefs.musicInUse = false;
    PresentationPrefs.imagesInUse = false;
    expect(muslimPresetNotice(), startsWith('Celebrations are quiet'));
    PresentationPrefs.celebrationsInUse = false;
    PresentationPrefs.musicInUse = true;
    expect(muslimPresetNotice(), isNot(contains('Celebrations')));
  });

  testWidgets('while no feature uses them, nothing about them shows', (
    tester,
  ) async {
    PresentationPrefs.musicInUse = false;
    PresentationPrefs.imagesInUse = false;
    PresentationPrefs.celebrationsInUse = false;
    await startApp(tester);
    await answer(tester, 'Yes');
    await answer(tester, 'Another group, or none in particular');
    await tapAndWait(tester, find.text('Little or nothing'));
    await tapAndWait(tester, find.text('Start my path'));
    expect(find.text(muslimPresetNotice()), findsNothing);
    expect(prefsOf(tester).noMusic, isTrue, reason: 'still kept for later');
    await tapAndWait(tester, find.byTooltip('Settings'));
    expect(find.text('Sounds and pictures'), findsNothing);
  });
}
