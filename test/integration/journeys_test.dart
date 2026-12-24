import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/tajweed/rules.dart';
import 'package:teaching_islam/features/tajweed/tajweed_store.dart';
import 'package:teaching_islam/features/reading/lesson_steps.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/people/people_store.dart';
import 'package:teaching_islam/main.dart';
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
    await tester.runAsync(() => LessonPlace.write('fiqh.purity.1', 2));
    expect(app.review.total, greaterThan(0));
    final people = PeopleScope.maybeOf(tester.element(find.byType(AppShell)))!;
    await people.setKnown('malik', true);
    await TajweedStore.shared.answer(TajweedRule.izhar, right: true);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    // Settings is longer than the screen, and only what is near is built.
    await tester.scrollUntilVisible(
      find.text('Start over'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // The row and the question it opens promise the same.
    expect(find.textContaining('Notes, saved items and memorized'), findsOne);
    await tapAndWait(tester, find.text('Start over'));
    await tapAndWait(tester, find.text('Cancel'));
    expect(app.track.done, isNotEmpty);
    expect(people.known, isNotEmpty);

    await tapAndWait(tester, find.text('Start over'));
    await tapAndWait(tester, find.widgetWithText(FilledButton, 'Start over'));
    expect(find.text('Are you Muslim?'), findsOne);
    expect(app.track.done, isEmpty);
    expect(app.review.total, 0);
    expect(people.known, isEmpty);
    expect(TajweedStore.shared.asked(TajweedRule.izhar), 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('lesson.step.')), isEmpty);
    expect(prefs.getStringList('profile.v1'), contains('done='));
  });

  testWidgets('changing "Yes" to "No" drops the questions that hung on it', (
    tester,
  ) async {
    final app = await startApp(tester);
    Future<void> answer(String text) async {
      await tapAndWait(tester, find.text(text));
      await tester.scrollUntilVisible(find.text('Next'), 200);
      await tapAndWait(tester, find.text('Next'));
    }

    await answer('Yes');
    await answer('Sunni');
    await answer('Maturidi');
    await answer('Hanafi');
    for (var i = 0; i < 4; i++) {
      await tester.scrollUntilVisible(find.text('Back'), 200);
      await tapAndWait(tester, find.text('Back'));
    }
    await answer('No');
    expect(find.text('Question 2 of 2'), findsOne);
    await tapAndWait(tester, find.text('Little or nothing'));
    await tapAndWait(tester, find.text('Start my path'));
    expect(app.track.rulingsView, isNull);
    expect(app.track.madhab, isNull);
  });

  testWidgets('a lesson title is never cut off, whatever the text size', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lessons = [
      for (final s in content.sections)
        for (final m in s.modules)
          for (final id in m.lessonIds) content.lessonNow(id),
    ]..sort((a, b) => b.title.length.compareTo(a.title.length));

    for (final size in const [Size(320, 640), Size(412, 915)]) {
      tester.view.physicalSize = size;
      for (final scale in const [1.0, 1.5]) {
        for (final lesson in [...lessons.take(3), lessons.last]) {
          final reason = '"${lesson.title}" at $size, text x$scale';
          await tester.pumpWidget(
            ContentScope(
              content: content,
              child: TrackScope(
                track: Track()..muslim = 'no',
                child: MaterialApp(
                  key: UniqueKey(),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: LessonScreen(
                    section: content.section(lesson.section),
                    lesson: lesson,
                  ),
                ),
              ),
            ),
          );
          final bar = find.byType(FlexibleSpaceBar);
          final title = find.descendant(
            of: bar,
            matching: find.text(lesson.title),
          );
          final label = find.descendant(
            of: bar,
            matching: find.textContaining('· Lesson ${lesson.order}'),
          );
          expect(
            tester.getRect(label).bottom,
            lessThan(tester.getRect(title).top),
            reason: '$reason: the label runs into the title',
          );
          // Part of the way, the title may pass the label only once it is invisible.
          final position = tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position;
          for (var y = 4.0; y <= 200; y += 4) {
            position.jumpTo(y);
            await tester.pump();
            if (label.evaluate().isEmpty) break;
            final overlap = tester
                .getRect(label)
                .overlaps(tester.getRect(title));
            final opacity = tester
                .widget<Opacity>(
                  find
                      .ancestor(of: label, matching: find.byType(Opacity))
                      .first,
                )
                .opacity;
            expect(
              overlap && opacity > 0,
              isFalse,
              reason: '$reason: the title covers the label at $y',
            );
          }
          // To the end, not past it: a drag beyond the end of a short lesson stretches
          // the whole screen for a moment (Android's own effect) and moves the title.
          final end = position.maxScrollExtent;
          for (var y = 0.0; y < end && y <= 300; y += 2) {
            position.jumpTo(y);
            await tester.pump();
            expect(
              tester.getRect(title).top,
              greaterThanOrEqualTo(0),
              reason: '$reason: the title is cut off at $y',
            );
          }
          position.jumpTo(end);
          await tester.pump();
          expect(
            tester.getRect(title).top,
            greaterThanOrEqualTo(0),
            reason: '$reason: the title is cut off after scrolling',
          );
          expect(
            tester.getRect(title).bottom,
            lessThanOrEqualTo(tester.getRect(bar).bottom),
            reason: reason,
          );
        }
      }
    }
  });
}
