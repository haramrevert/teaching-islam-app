import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/memorize/memorize_screen.dart';
import 'package:teaching_islam/features/memorize/memorize_store.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/memorize/verse_view.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/features/today/today_box.dart';
import 'package:teaching_islam/theme/app_colors.dart';

import '../support/app_driver.dart';
import '../support/fake_phone.dart';

void main() {
  /// Opens memorizing from Explore, with the Quran text loaded.
  Future<RunningApp> openFromExplore(WidgetTester tester) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    final mushaf = MushafScope.of(
      tester.element(find.byType(MemorizeEntryCard).last),
    );
    await tester.runAsync(mushaf.load);
    await tapAndWait(tester, find.text('Memorize the Quran').last);
    expect(find.text('Today'), findsOne);
    return app;
  }

  Future<void> press(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndWait(tester, button);
  }

  /// Goes through a new portion, saying everything right.
  Future<void> learnAll(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      if (find.text('New portion learned').evaluate().isNotEmpty) return;
      final button = find.textContaining(
        RegExp(
          '^(I read it aloud|I said it|Show the verse|Every word was right)',
        ),
      );
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapAndWait(tester, button);
    }
    fail('the portion never ended');
  }

  testWidgets('a first portion is learned, saved and shown on My path', (
    tester,
  ) async {
    final app = await openFromExplore(tester);
    expect(find.textContaining('This app cannot hear you'), findsOne);
    await press(tester, 'New portion');
    expect(find.text('Read it aloud'), findsOne);
    expect(find.text('bismi llāhi r-raḥmāni r-raḥīm'), findsOne);
    expect(
      find.text('In the name of Allah, the Beneficent, the Merciful.'),
      findsOne,
    );
    await learnAll(tester);
    expect(app.memorize.total, 3);
    expect(app.game.xpIn('hafiz'), 15);
    expect(find.text('+15 XP'), findsOne);
    await tapAndWait(tester, find.text('Done'));
    await tester.scrollUntilVisible(
      find.text('3 verses memorized'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );

    final reloaded = MemorizeStore();
    await tester.runAsync(reloaded.load);
    expect(reloaded.total, 3, reason: 'progress is saved');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('My path'));
    await tester.pumpAndSettle();
    expect(find.text('Done for today'), findsOne);
  });

  testWidgets('a verse not known yet is practised again', (tester) async {
    await openFromExplore(tester);
    await press(tester, 'New portion');
    while (find.text('From memory').evaluate().isEmpty) {
      final read = find.textContaining('I read it aloud');
      await tapAndWait(
        tester,
        read.evaluate().isNotEmpty ? read : find.text('I said it'),
      );
    }
    expect(find.text('bismi llāhi r-raḥmāni r-raḥīm'), findsNothing);
    await tapAndWait(tester, find.text('Show the verse'));
    expect(find.text('bismi llāhi r-raḥmāni r-raḥīm'), findsOne);
    await tapAndWait(tester, find.text('Not yet, practise it again'));
    expect(find.text('Only the first word'), findsOne);
  });

  testWidgets('verses due are recited and a slip is recorded', (tester) async {
    var now = DateTime(2027, 1, 1, 9);
    final store = MemorizeStore(clock: () => now);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      memorize: store,
    );
    await tester.runAsync(
      () => app.memorize.learned(['112:1', '112:2', '112:3']),
    );
    now = DateTime(2027, 1, 2, 9);
    await tester.runAsync(() => store.choose(sura: 112));
    await tester.pumpAndSettle();
    expect(find.text('3 verses to revise today'), findsOne);
    final mushaf = MushafScope.of(tester.element(find.byType(TodayEntry)));
    await tester.runAsync(mushaf.load);
    await tapAndWait(tester, find.text('Memorize the Quran'));
    await press(tester, 'Recent revision');
    expect(find.text('al-Ikhlas, verses 1 to 3'), findsOne);
    expect(find.text('allāhu ṣ-ṣamad'), findsNothing);
    await press(tester, 'Show the verses');
    await press(tester, 'Slip in verse 2');
    await press(tester, '1 with a slip. Go on');
    expect(find.text('2 of 3 without a slip'), findsOne);
    expect(find.textContaining('112:2'), findsOne);
    expect(store.recentDue(), isEmpty);
    expect(
      app.game.xpIn('hafiz'),
      4,
      reason:
          'a passage recalled a day later, whether or not a slip was marked',
    );
    expect(find.text('+4 XP'), findsOne);
  });

  testWidgets('learning the same verse again gives no more XP', (tester) async {
    final app = await openFromExplore(tester);
    await press(tester, 'New portion');
    await learnAll(tester);
    await tapAndWait(tester, find.text('Done'));
    await tester.runAsync(() => app.memorize.forget(['1:1', '1:2', '1:3']));
    await tester.pumpAndSettle();
    await press(tester, 'New portion');
    await learnAll(tester);
    expect(app.game.xpIn('hafiz'), 15);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets(
    'a sura memorized before is on the map, also after starting over',
    (tester) async {
      final store = MemorizeStore();
      await tester.runAsync(() => store.learned(['108:1', '108:2', '108:3']));
      final app = await startApp(
        tester,
        profile: (t) => t.muslim = 'no',
        memorize: store,
      );
      expect(app.game.passed, contains('hafiz:108'));
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await press(tester, 'Start over');
      await tapAndWait(tester, find.widgetWithText(FilledButton, 'Start over'));
      expect(app.memorize.total, 3);
      expect(app.game.passed, {'hafiz:108'});
      expect(app.game.xp, 0);
    },
  );

  testWidgets('the tips lead to the lessons on memorizing', (tester) async {
    await openFromExplore(tester);
    await press(tester, 'Tips for memorizing');
    await press(tester, 'How Muslims memorize the Quran');
    expect(find.byType(LessonScreen), findsOne);
  });

  testWidgets('a recital from memory is recorded, then compared', (
    tester,
  ) async {
    final phone = FakePhone();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('org.teachingislam/voice'),
      phone.handle,
    );
    await openFromExplore(tester);
    await press(tester, 'New portion');
    while (find.text('From memory').evaluate().isEmpty) {
      final read = find.textContaining('I read it aloud');
      await tapAndWait(
        tester,
        read.evaluate().isNotEmpty ? read : find.text('I said it'),
      );
    }
    await tapAndWait(tester, find.text('Record yourself'));
    expect(find.text('Recording. Say it aloud now.'), findsOne);
    await tapAndWait(tester, find.text('Stop'));
    expect(find.text('Record again'), findsOne);
    expect(
      find.text('How did it go?'),
      findsNothing,
      reason: 'memorizing asks its own question after showing the verse',
    );
    phone.calls.clear();
    await tapAndWait(tester, find.text('Show the verse'));
    expect(phone.calls, isEmpty, reason: 'the recording is kept to compare');
    expect(find.text('Record again'), findsNothing);
    await tester.tap(find.text('Listen'));
    await tester.pump();
    expect(phone.calls, ['play']);
    await tapAndWait(tester, find.text('Stop'));
    await press(tester, 'Every word was right');
    expect(phone.calls, contains('clear'));
  });

  testWidgets('recording can be switched off', (tester) async {
    final app = await openFromExplore(tester);
    await tester.tap(find.byTooltip('Memorizing settings'));
    await tester.pumpAndSettle();
    await press(tester, 'Offer to record me');
    expect(app.memorize.offerRecording, isFalse);
    final reloaded = MemorizeStore();
    await tester.runAsync(reloaded.load);
    expect(reloaded.offerRecording, isFalse);
  });

  testWidgets('a sura already known goes to old revision', (tester) async {
    final app = await openFromExplore(tester);
    await press(tester, 'al-Nas');
    await tapAndWait(tester, find.text('I already know this sura'));
    await tapAndWait(tester, find.text('Add it'));
    expect(app.memorize.knownIn(114), 6);
    expect(find.text('6 of 6 verses memorized'), findsOne);
  });

  testWidgets('covered words show when tapped', (tester) async {
    await openFromExplore(tester);
    await press(tester, 'New portion');
    for (var i = 0; i < 3; i++) {
      await tapAndWait(tester, find.textContaining('I read it aloud'));
    }
    expect(find.text('Fill in the covered words'), findsOne);
    final covered = find.bySemanticsLabel(RegExp('^Covered word 3 of 4'));
    expect(covered, findsNWidgets(2), reason: 'Arabic and transliteration');
    await tapAndWait(tester, covered.first);
    expect(find.bySemanticsLabel(RegExp('^Covered word')), findsNothing);
  });

  testWidgets('a portion goes on where it was left', (tester) async {
    await openFromExplore(tester);
    await press(tester, 'New portion');
    for (var i = 0; i < 3; i++) {
      await tapAndWait(tester, find.textContaining('I read it aloud'));
    }
    await tapAndWait(tester, find.text('I said it'));
    expect(find.text('Only the first word'), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await press(tester, 'New portion');
    expect(find.text('Only the first word'), findsOne);
  });

  testWidgets('the bars over covered words stand out from the card', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      late AppColors colors;
      await tester.pumpWidget(
        Theme(
          key: ValueKey(brightness),
          data: ThemeData(brightness: brightness),
          child: Builder(
            builder: (context) {
              colors = AppColors.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      final a = coverColor(colors).computeLuminance() + 0.05;
      final b = colors.card.computeLuminance() + 0.05;
      expect(a > b ? a / b : b / a, greaterThan(2), reason: '$brightness');
    }
  });

  testWidgets('settings change the size of a portion', (tester) async {
    final app = await openFromExplore(tester);
    await tester.tap(find.byTooltip('Memorizing settings'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('1 verse'));
    await tapAndWait(tester, find.widgetWithText(SwitchListTile, 'English'));
    expect(app.memorize.newPerDay, 1);
    expect(app.memorize.showEnglish, isFalse);
  });
}
