import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/tajweed/drill_screen.dart';
import 'package:teaching_islam/features/tajweed/read_aloud_screen.dart';
import 'package:teaching_islam/features/tajweed/rules.dart';
import 'package:teaching_islam/features/tajweed/tajweed_data.dart';
import 'package:teaching_islam/features/tajweed/tajweed_store.dart';
import 'package:teaching_islam/features/tajweed/tajweed_text.dart';
import 'package:teaching_islam/features/tajweed/tajweed_xp.dart';

import '../support/app_driver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openTrainer(WidgetTester tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.runAsync(() async {
      await TajweedData.shared.load();
      await TajweedStore.shared.load();
    });
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Tajweed trainer'));
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a learner reads a group of rules and practises it to the end', (
    tester,
  ) async {
    await openTrainer(tester);
    await tapAndWait(tester, find.text('The letter n without a vowel'));
    expect(find.text('Izhar'), findsOneWidget);
    await scrollTo(tester, find.text('Practise'));
    await tapAndWait(tester, find.text('Practise'));

    for (var i = 1; i <= DrillRound.length; i++) {
      expect(find.text('Question $i of ${DrillRound.length}'), findsOneWidget);
      final verse = find.byType(MarkedVerseText);
      final onVerse = tester.widget<MarkedVerseText>(verse).onTap != null;
      // Nothing gives the answer away before it is given.
      expect(find.text('Next'), findsNothing);
      await tapAndWait(
        tester,
        onVerse
            ? find.descendant(of: verse, matching: find.byType(InkWell)).first
            : find
                  .descendant(
                    of: find.byType(DrillRound),
                    matching: find.byType(InkWell),
                  )
                  .first,
      );
      final next = find.text(i == DrillRound.length ? 'Finish' : 'Next');
      await scrollTo(tester, next);
      await tapAndWait(tester, next);
    }
    expect(find.textContaining('of 10 right'), findsOneWidget);
    final asked = RuleGroup.nun.rules
        .map(TajweedStore.shared.asked)
        .fold(0, (a, b) => a + b);
    expect(asked, 10);
  });

  testWidgets('a learner reads aloud without a recording and rates it', (
    tester,
  ) async {
    await openTrainer(tester);
    await tapAndWait(tester, find.text('The letter n without a vowel'));
    await scrollTo(tester, find.text('Read aloud'));
    await tapAndWait(tester, find.text('Read aloud'));

    Future<void> rate(String rating) async {
      final record = find.text('Read aloud without recording');
      await scrollTo(tester, record);
      await tapAndWait(tester, record);
      await scrollTo(tester, find.text(rating));
      await tapAndWait(tester, find.text(rating));
    }

    for (var i = 1; i <= ReadAloudRound.length; i++) {
      expect(
        find.text('Passage $i of ${ReadAloudRound.length}'),
        findsOneWidget,
      );
      await rate(i == 1 ? 'Not yet' : 'Good');
    }
    // The one that did not go well comes back once.
    expect(find.text('Once more'), findsOneWidget);
    await rate('Not yet');
    expect(find.text('You read 5 passages aloud'), findsOneWidget);
    expect(find.textContaining('worth another look'), findsOneWidget);
    // XP for the first round of the day.
    final game = GameScope.maybeOf(tester.element(find.byType(ReadAloudRound)));
    expect(game!.xp, roundXp);
    // Until the message about it is gone, it covers the lowest button.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tapAndWait(tester, find.text('Five more'));
    await scrollTo(tester, find.text("I can't speak right now"));
    await tapAndWait(tester, find.text("I can't speak right now"));
    expect(find.text('Question 1 of ${DrillRound.length}'), findsOneWidget);
  });

  testWidgets('a marked sura explains the word that is tapped', (tester) async {
    await openTrainer(tester);
    await scrollTo(tester, find.text('Read a sura with the rules marked'));
    await tapAndWait(tester, find.text('Read a sura with the rules marked'));
    expect(find.text('112. al-Ikhlas'), findsOneWidget);
    final first = find.byType(MarkedVerseText).first;
    await tapAndWait(
      tester,
      find.descendant(of: first, matching: find.byType(InkWell)).last,
    );
    // The last word of 112:1 ends in a d, on which the reciter stops.
    expect(find.text('Qalqala'), findsOneWidget);
    expect(find.text('aḥad'), findsOneWidget);
  });

  testWidgets('a rule that occurs twice in a word is explained once', (
    tester,
  ) async {
    await openTrainer(tester);
    final verse = TajweedData.shared.verse('2:1');
    expect(verse.words.single.marks.length, 2);
    await scrollTo(tester, find.text('Read a sura with the rules marked'));
    await tapAndWait(tester, find.text('Read a sura with the rules marked'));
    await tapAndWait(tester, find.text('112. al-Ikhlas'));
    await tester.scrollUntilVisible(
      find.text('2. al-Baqara'),
      -300,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 100,
    );
    await tapAndWait(tester, find.text('2. al-Baqara'));
    await tapAndWait(
      tester,
      find
          .descendant(
            of: find.byType(MarkedVerseText).first,
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(find.text('Necessary madd'), findsOneWidget);
  });
}
