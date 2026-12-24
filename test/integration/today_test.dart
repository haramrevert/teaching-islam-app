import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/cards/card_views.dart';
import 'package:teaching_islam/features/cards/flash_card_screen.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/memorize/memorize_store.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/memorize/revise_screen.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/features/today/today_box.dart';

import '../support/app_driver.dart';
import '../support/readable.dart';

void main() {
  setUpAll(loadRealFonts);

  Future<void> scrollTo(WidgetTester tester, Finder f) => tester
      .scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);

  /// Answers every question rightly and goes to the summary.
  Future<void> answerQuestions(WidgetTester tester) async {
    while (find.byType(QuestionView).evaluate().isNotEmpty) {
      final q = tester.widget<QuestionView>(find.byType(QuestionView)).question;
      for (final i in q.answers) {
        await scrollTo(tester, find.text(q.options[i]));
        await tapAndWait(tester, find.text(q.options[i]));
      }
      await scrollTo(tester, find.text('Check'));
      await tapAndWait(tester, find.text('Check'));
      final next = find.byWidgetPredicate(
        (w) => w is Text && (w.data == 'Next question' || w.data == 'Finish'),
      );
      await scrollTo(tester, next);
      await tapAndWait(tester, next);
    }
  }

  testWidgets('a finished lesson comes back the next day, in one sitting', (
    tester,
  ) async {
    var now = DateTime(2027, 1, 1, 9);
    final memorize = MemorizeStore(clock: () => now);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      memorize: memorize,
      clock: () => now,
    );
    final mushaf = MushafScope.of(tester.element(find.byType(TodayEntry)));
    await tester.runAsync(() async {
      await mushaf.load();
      await app.track.toggleDone('fiqh.purity.1');
    });
    await tester.pumpAndSettle();
    expect(find.byType(TodayBox), findsNothing, reason: 'nothing to recall');

    await tester.runAsync(() => memorize.learned(['112:1']));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsNothing);
    expect(find.text('Memorize the Quran'), findsOne);

    // The app stayed open in the background overnight.
    now = DateTime(2027, 1, 2, 9);
    await leaveAndReturn(tester);
    expect(
      find.textContaining(RegExp(r'^\d+ questions?, \d+ cards?, 1 verse\.')),
      findsOne,
    );
    final before = app.game.xp;
    await tapAndWait(tester, find.text('Start'));
    expect(find.byType(PracticeScreen), findsOne);
    final asked = tester
        .widget<PracticeScreen>(find.byType(PracticeScreen))
        .questions
        .length;
    await answerQuestions(tester);
    expect(
      app.game.xp - before,
      asked * Xp.recalled(1),
      reason: 'recalled a day after the lesson',
    );
    await scrollTo(tester, find.text('Next: flash cards'));
    await tapAndWait(tester, find.text('Next: flash cards'));

    expect(find.byType(FlashCardScreen), findsOne);
    while (find.text('Next: verses').evaluate().isEmpty) {
      await tapAndWait(tester, find.textContaining(RegExp('^Show the ')));
      await tapAndWait(tester, find.text(knewLabel));
    }
    await tapAndWait(tester, find.text('Next: verses'));

    expect(find.byType(ReviseScreen), findsOne);
    await tapAndWait(tester, find.text('Show the verse'));
    await scrollTo(tester, find.textContaining('No slip'));
    await tapAndWait(tester, find.textContaining('No slip'));
    await tapAndWait(tester, find.text('Done'));
    expect(find.byType(ReviseScreen), findsNothing);
    expect(find.textContaining('verse'), findsNothing);
  });

  testWidgets('a screen reader hears the steps done as plain words', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final node = tester.getSemantics(find.textContaining('steps done'));
    expect(node.label, matches(r'^0 of \d+ steps done$'));
    expect(node.value, isEmpty);
    semantics.dispose();
  });

  testWidgets('memorizing is a button of its own when nothing is due', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.runAsync(() => app.memorize.learned(['112:1']));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsNothing);
    final line = tester.getSemantics(find.text('Memorize the Quran'));
    expect(line.label, startsWith('Memorize the Quran'));
    semantics.dispose();
  });

  testWidgets('no box for someone who has nothing that can come back', (
    tester,
  ) async {
    var now = DateTime(2027, 1, 1, 9);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      clock: () => now,
    );
    await tester.runAsync(() => app.game.awardOnce('peoplequiz', xp: 0));
    now = DateTime(2027, 1, 2, 9);
    await leaveAndReturn(tester);
    expect(app.game.studiedBefore, isTrue);
    expect(find.byType(TodayBox), findsNothing);
  });

  testWidgets('closing a part ends the sitting and keeps the rest due', (
    tester,
  ) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.text('Start'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FlashCardScreen), findsNothing);
    expect(find.text('Start'), findsOne);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('fits a small phone with large text, ${mode.name}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await startApp(
        tester,
        profile: (t) => t
          ..muslim = 'no'
          ..done.addAll(['fiqh.purity.1', 'fiqh.prayer.1', 'fiqh.hajj.1']),
        reading: (r) => r
          ..textScale = 1.5
          ..themeMode = mode,
      );
      await tester.runAsync(() => app.memorize.learned(['112:1']));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Memorize the Quran'));
      expect(find.textContaining('More is waiting'), findsOne);
      expect(tester.takeException(), isNull);
      expect(paleTexts(tester), isEmpty);
      expect(brokenTexts(tester), isEmpty);
      await tapAndWait(tester, find.text('Only one part'));
      expect(find.text('Just 5 questions'), findsOne);
      expect(tester.takeException(), isNull);
      expect(paleTexts(tester), isEmpty);
    });
  }
}
