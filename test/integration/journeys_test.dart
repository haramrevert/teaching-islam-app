import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/state/track.dart';

import '../support/app_driver.dart';

void main() {
  void hanafi(Track t) => t
    ..muslim = 'yes'
    ..setFamily('sunni')
    ..aqeedah = 'maturidi'
    ..madhab = 'hanafi';

  testWidgets('finishing a lesson moves the path on and brings its questions', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.text('Continue with'));
    await tester.pumpAndSettle();
    final lesson = tester
        .widget<LessonScreen>(find.byType(LessonScreen))
        .lesson;

    await tester.scrollUntilVisible(
      find.text('Mark as done'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Mark as done'));

    expect(find.byType(LessonScreen), findsNothing);
    expect(app.track.done, {lesson.id});
    expect(find.textContaining(RegExp(r'^1 of \d+ steps done$')), findsOne);

    final reloaded = Track();
    await tester.runAsync(reloaded.load);
    expect(reloaded.done, {lesson.id}, reason: 'progress is saved');
  });

  testWidgets('review questions of a finished lesson can be answered', (
    tester,
  ) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    final card = find.textContaining(RegExp(r'^Review \d+ questions?$'));
    expect(card, findsOne);
    await tapAndWait(tester, card);
    expect(find.textContaining('due today'), findsOne);
    expect(find.text('Check'), findsOne);
  });

  testWidgets('search finds a word and a lesson, and both open', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zzqqxx');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found.'), findsOne);

    await tester.enterText(find.byType(TextField), 'wudhu');
    await tester.pumpAndSettle();
    expect(find.text('Words'), findsOne);
    await tapAndWait(tester, find.text('wuḍūʾ').first);
    // The word page: Arabic, transliteration and English on separate lines.
    expect(find.text('وُضُوء'), findsWidgets);
    expect(find.text('Definitions', skipOffstage: false), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final hit = find.text('Wudu: what breaks it');
    await tester.scrollUntilVisible(
      hit,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapAndWait(tester, hit);
    expect(find.byType(LessonScreen), findsOne);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Type a word in English'), findsOne);
  });

  testWidgets('Explore opens a section and a lesson in it', (tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Foundations'));
    await tapAndWait(
      tester,
      find.text('The shahada: the declaration of faith').last,
    );
    expect(find.byType(LessonScreen), findsOne);
  });

  testWidgets(
    'changing the madhab in Settings explains the pairing and saves',
    (tester) async {
      final app = await startApp(tester, profile: hanafi);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapAndWait(tester, find.text('School of law (madhab)'));
      await tester.scrollUntilVisible(
        find.textContaining('Historically paired with Maturidi aqeedah'),
        200,
      );
      await tapAndWait(tester, find.text('Hanbali'));
      await tester.scrollUntilVisible(
        find.textContaining('Not historically paired'),
        200,
      );
      expect(
        app.track.madhab,
        'hanafi',
        reason: 'nothing changes before saving',
      );
      await tapAndWait(tester, find.text('Save my choice'));
      expect(app.track.madhab, 'hanbali');
      expect(find.text('Hanbali'), findsOne);
    },
  );

  testWidgets('switching from Sunni to Shia clears the Sunni schools', (
    tester,
  ) async {
    final app = await startApp(tester, profile: hanafi);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Sunni or Shia'));
    await tapAndWait(tester, find.text('Shia Islam'));
    await tapAndWait(tester, find.text('Save my choice'));
    expect(app.track.madhab, isNull);
    expect(find.text('School of law (madhab)'), findsNothing);

    await tapAndWait(tester, find.text('Shia branch'));
    await tapAndWait(tester, find.text('Twelver Shia'));
    await tapAndWait(tester, find.text('Save my choice'));
    expect(app.track.madhab, 'jafari');
    expect(app.track.aqeedah, 'twelver');
  });

  testWidgets('"Start over" asks first, then clears choices and progress', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    expect(app.review.total, greaterThan(0));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Start over'));
    await tapAndWait(tester, find.text('Cancel'));
    expect(app.track.done, isNotEmpty);

    await tapAndWait(tester, find.text('Start over'));
    await tapAndWait(tester, find.widgetWithText(FilledButton, 'Start over'));
    expect(find.text('Are you Muslim?'), findsOne);
    expect(app.track.done, isEmpty);
    expect(app.review.total, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('profile.v1'), contains('done='));
  });
}
