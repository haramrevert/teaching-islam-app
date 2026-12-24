import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/cards/card_views.dart';
import 'package:teaching_islam/features/cards/deck.dart';
import 'package:teaching_islam/features/cards/deck_screen.dart';
import 'package:teaching_islam/features/cards/flash_card_screen.dart';
import 'package:teaching_islam/features/cards/flash_pile.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/today/today_box.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:teaching_islam/theme/app_colors.dart';

import '../support/app_driver.dart';
import '../support/readable.dart';

void main() {
  setUpAll(loadRealFonts);

  Future<void> continueOn(WidgetTester tester) =>
      tapAndWait(tester, find.text('Continue'));

  /// Goes on from whatever card is open: turns it, answers it or passes it.
  Future<void> pass(WidgetTester tester, {bool knew = true}) async {
    for (final turn in [
      'Show the meaning',
      'Show the answer',
      'What do the sources say?',
    ]) {
      if (find.text(turn).evaluate().isNotEmpty) {
        await tapAndWait(tester, find.text(turn));
      }
    }
    if (find.text(knewLabel).evaluate().isNotEmpty) {
      await tapAndWait(tester, find.text(knew ? knewLabel : forgotLabel));
    } else if (find.text('Skip').evaluate().isNotEmpty) {
      await tapAndWait(tester, find.text('Skip'));
    } else {
      await continueOn(tester);
    }
  }

  DeckScreen deckOf(WidgetTester tester) =>
      tester.widget<DeckScreen>(find.byType(DeckScreen));

  testWidgets('a lesson as cards, from the first card to flash cards later', (
    tester,
  ) async {
    var now = DateTime(2027, 1, 1, 9);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      clock: () => now,
    );
    expect(find.byType(TodayBox), findsNothing);
    await tapAndWait(tester, find.textContaining('Continue with'));
    await tapAndWait(tester, find.text('Learn with cards'));
    final cards = deckOf(tester).cards;
    final id = deckOf(tester).lesson.id;
    expect(cards.whereType<RecallCard>(), isNotEmpty);

    // Leave after three cards; the deck opens there again.
    for (var i = 0; i < 3; i++) {
      await pass(tester);
    }
    await tapAndWait(tester, find.byType(CloseButton));
    await tapAndWait(tester, find.text('Learn with cards'));
    expect(deckOf(tester).start, 3);

    // The first flash card is not known yet, so it comes once more at the end.
    var passed = 3;
    var missedOne = false;
    while (find.text('End of the cards').evaluate().isEmpty) {
      final miss = !missedOne && cards[passed] is RecallCard;
      await pass(tester, knew: !miss);
      missedOne = missedOne || miss;
      passed++;
    }
    expect(passed, cards.length + 1);
    expect(app.game.wasAwarded('cards'), isTrue, reason: 'a day of study');
    expect(app.game.rhythm.daysThisWeek, 1);
    expect(app.game.xp, 0);

    await tapAndWait(tester, find.text('Mark as done'));
    expect(app.track.done, {id});
    expect(find.byType(DeckScreen), findsNothing);

    // Back on My path. The lesson's other cards wait in the pile until tomorrow.
    expect(find.byType(LessonScreen), findsNothing);
    expect(find.byType(TodayBox), findsNothing);
    now = now.add(const Duration(days: 1));
    await leaveAndReturn(tester);
    expect(find.textContaining(RegExp(r'\d+ card')), findsOne);
  });

  testWidgets('a wrong answer is asked once more, and the end counts it', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final context = tester.element(find.byType(AppShell));
    final question = BankScope.of(context).forLesson('fiqh.purity.1').first;
    final content = ContentScope.of(context);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => DeckScreen(
              section: content.section('fiqh'),
              lesson: content.lessonNow('fiqh.purity.1'),
              cards: [QuestionCard(question)],
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    final wrong = [
      for (final (i, o) in question.options.indexed)
        if (!question.answers.contains(i)) o,
    ].first;
    await tapAndWait(tester, find.text(wrong));
    await tapAndWait(tester, find.text('Check'));
    await continueOn(tester);
    expect(find.text('Once more'), findsOneWidget);
    await tapAndWait(tester, find.text('Skip'));
    expect(find.text('0 of 1 right the first time'), findsOneWidget);
  });

  testWidgets('the end asks to mark the lesson as done only if it is not', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    final context = tester.element(find.byType(AppShell));
    final content = ContentScope.of(context);
    for (final done in [false, true]) {
      if (done) app.track.done.add('fiqh.purity.1');
      Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => DeckScreen(
                section: content.section('fiqh'),
                lesson: content.lessonNow('fiqh.purity.1'),
                cards: const [ReadCard('One card.')],
              ),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      await continueOn(tester);
      expect(find.text('End of the cards'), findsOneWidget);
      expect(
        find.textContaining('Mark the lesson as done and'),
        done ? findsNothing : findsOneWidget,
      );
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a heading that tells the meaning waits for the turn', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final context = tester.element(find.byType(AppShell));
    final content = ContentScope.of(context);
    final lesson = content.lessonNow('foundations.names.1');
    final card =
        buildDeck(
          lesson: lesson,
          content: content,
          track: Track()..muslim = 'no',
          questions: const [],
        ).whereType<PhraseCard>().firstWhere(
          (c) => c.lead?.contains('Son of') ?? false,
        );
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => DeckScreen(
              section: content.section('foundations'),
              lesson: lesson,
              cards: [card],
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.textContaining('Son of'), findsNothing);
    await tapAndWait(tester, find.text('Show the meaning'));
    expect(find.textContaining('Son of', findRichText: true), findsOneWidget);
  });

  testWidgets('turning a card brings the answer into view on a small phone', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      reading: (r) => r
        ..textScale = 1.5
        ..arabicScale = 1.6,
    );
    final context = tester.element(find.byType(AppShell));
    final content = ContentScope.of(context);
    final lesson = content.lessonNow('foundations.core-beliefs.1');
    final card = buildDeck(
      lesson: lesson,
      content: content,
      track: TrackScope.of(context),
      questions: const [],
    ).whereType<PhraseCard>().first;
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => DeckScreen(
              section: content.sectionOfLesson(lesson.id),
              lesson: lesson,
              cards: [card],
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show the meaning'));
    await tester.pumpAndSettle();
    final meaning = tester.getRect(
      find.text(card.phrase['translation'] as String),
    );
    final buttons = tester.getRect(find.text('Continue'));
    expect(meaning.top, greaterThan(kToolbarHeight));
    expect(meaning.bottom, lessThan(buttons.top));
  });

  testWidgets('a sitting with flash cards', (tester) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.text('Only one part'));
    await tapAndWait(tester, find.text('10 flash cards'));
    await pass(tester, knew: false);
    for (var i = 0; i < 10; i++) {
      await pass(tester);
    }
    expect(find.text('You knew 9 of 10'), findsOneWidget);
    expect(app.game.xp, lessThanOrEqualTo(10), reason: 'only the lesson');
    await tapAndWait(tester, find.text('Done'));
    expect(find.textContaining('10 cards'), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('every card fits and is readable, ${mode.name} mode', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 4000);
      final app = await startApp(
        tester,
        profile: (t) => t
          ..muslim = 'yes'
          ..setFamily('sunni')
          ..madhab = 'hanafi',
        reading: (r) => r
          ..textScale = 1.5
          ..arabicScale = 1.6
          ..themeMode = mode,
      );
      final context = tester.element(find.byType(AppShell));
      final content = ContentScope.of(context);
      final bank = BankScope.of(context);
      final grids = GridScope.maybeOf(context);
      final navigator = Navigator.of(context);
      await tester.runAsync(MushafScope.of(context).load);
      final problems = <String>{};
      var seen = 0;
      for (final section in content.sections) {
        for (final id in section.modules.expand((m) => m.lessonIds)) {
          final lesson = content.lessonNow(id);
          if (lesson.isPlaceholder) continue;
          final cards = buildDeck(
            lesson: lesson,
            content: content,
            track: app.track,
            questions: bank.forLesson(id),
            grids: grids,
          );
          // All cards of the lesson under each other, turned.
          navigator
              .push(
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    backgroundColor: section.pageIn(context),
                    body: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final c in cards)
                            StudyCardView(
                              card: c,
                              lesson: lesson,
                              section: section,
                              turned: true,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .ignore();
          await tester.pumpAndSettle();
          final list = find.byType(Scrollable).last;
          final position = tester.state<ScrollableState>(list).position;
          // The cards are turned from the start, and each has scrolled itself into view.
          position.jumpTo(0);
          await tester.pumpAndSettle();
          while (true) {
            final error = tester.takeException();
            if (error != null) problems.add('$id: $error'.split('\n').first);
            problems.addAll([
              for (final t in [...paleTexts(tester), ...brokenTexts(tester)])
                '$id: $t',
            ]);
            if (position.pixels >= position.maxScrollExtent) break;
            position.jumpTo(position.pixels + 3900);
            await tester.pumpAndSettle();
          }
          seen += cards.length;
          navigator.pop();
          await tester.pumpAndSettle();
        }
      }
      // The frame around the cards, and a sitting with the pile.
      Future<void> check(String name, Widget screen) async {
        navigator
            .push(MaterialPageRoute<void>(builder: (_) => screen))
            .ignore();
        await tester.pumpAndSettle();
        for (var i = 0; i < 6; i++) {
          final error = tester.takeException();
          if (error != null) problems.add('$name: $error'.split('\n').first);
          problems.addAll([
            for (final t in [...paleTexts(tester), ...brokenTexts(tester)])
              '$name: $t',
          ]);
          await pass(tester);
        }
        navigator.pop();
        await tester.pumpAndSettle();
      }

      final fiqh = content.section('fiqh');
      final wudu = content.lessonNow('fiqh.purity.1');
      final deck = buildDeck(
        lesson: wudu,
        content: content,
        track: app.track,
        questions: bank.forLesson(wudu.id),
        grids: grids,
      );
      await check('Deck', DeckScreen(section: fiqh, lesson: wudu, cards: deck));
      app.track.done.add(wudu.id);
      final pile = FlashPileScope.maybeOf(navigator.context)!;
      await pile.sync();
      await check('Flash cards', FlashCardScreen(cards: pile.due()));
      expect(seen, greaterThan(900));
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
