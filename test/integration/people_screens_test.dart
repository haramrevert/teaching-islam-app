import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/people/people_quiz.dart';
import 'package:teaching_islam/features/people/people_store.dart';
import 'package:teaching_islam/features/people/people_to_know.dart';
import 'package:teaching_islam/features/people/person_sheet.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/state/track.dart';

import '../support/app_driver.dart';

Future<ContentRepository> _load(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final content = ContentRepository();
  await tester.runAsync(content.load);
  return content;
}

Widget _app(ContentRepository content, PeopleStore store, Widget home) =>
    ContentScope(
      content: content,
      child: TrackScope(
        track: Track(),
        child: PeopleScope(
          store: store,
          child: MaterialApp(home: home),
        ),
      ),
    );

void main() {
  testWidgets(
    'a lesson introduces its people, and names in the text open a card',
    (tester) async {
      final content = await _load(tester);
      const id = 'foundations.schools-intro.1';
      await tester.pumpWidget(
        _app(
          content,
          PeopleStore(),
          LessonScreen(
            section: content.sectionOfLesson(id),
            lesson: content.lessonNow(id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('People to know'), findsOneWidget);
      expect(find.byType(PersonTile), findsNWidgets(3));

      // Tap the first underlined name in the lesson's own text.
      TapGestureRecognizer? tap;
      for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
        t.text.visitChildren((s) {
          if (s is TextSpan && s.recognizer is TapGestureRecognizer) {
            tap ??= s.recognizer! as TapGestureRecognizer;
          }
          return tap == null;
        });
      }
      expect(tap, isNotNull);
      tap!.onTap!();
      await tester.pumpAndSettle();
      expect(find.byType(PersonCard), findsOneWidget);
    },
  );

  testWidgets('a card is short, leads to connected people and back', (
    tester,
  ) async {
    final content = await _load(tester);
    final store = PeopleStore();
    await tester.pumpWidget(
      _app(content, store, const Scaffold(body: PersonCard(id: 'al-shafii'))),
    );
    await tester.pumpAndSettle();
    // No quotes or Arabic until the learner asks for more.
    expect(find.text('Where this comes from'), findsNothing);
    expect(find.byType(ConnectionTile), findsNWidgets(2));

    await tapAndWait(tester, find.text('Learned from Malik'));
    expect(find.text('Founder of the Maliki law school'), findsOneWidget);
    await tapAndWait(tester, find.text("Back to al-Shafi'i"));

    await tapAndWait(tester, find.text('I know this person'));
    expect(store.known, {'al-shafii'});
    await tapAndWait(tester, find.text('Name, books and sources'));
    expect(find.text('Where this comes from'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the check asks again for a missed name and ticks the others', (
    tester,
  ) async {
    final content = await _load(tester);
    final store = PeopleStore();
    final circle = content.people.circles.firstWhere(
      (c) => c.id == 'first-four',
    );
    final game = GameStore();
    await tester.pumpWidget(
      GameScope(
        store: game,
        child: _app(
          content,
          store,
          PeopleQuizScreen(circle: circle, random: Random(1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    String asked() => content.people.byId.values
        .firstWhere(
          (p) =>
              circle.people.contains(p.id) &&
              find.text(p.role).evaluate().isNotEmpty,
        )
        .id;
    final missed = asked();
    final wrong = circle.people.firstWhere((p) => p != missed);
    await tapAndWait(tester, find.text(content.people.byId[wrong]!.name));
    expect(find.textContaining('You will be asked again.'), findsOneWidget);
    await tapAndWait(tester, find.text('Next'));
    for (var i = 0; i < 4; i++) {
      await tapAndWait(tester, find.text(content.people.byId[asked()]!.name));
      await tapAndWait(tester, find.text('Next'));
    }
    expect(find.text('You named 3 of 4 at the first try.'), findsOneWidget);
    expect(store.known, circle.people.toSet()..remove(missed));
    expect(game.rhythm.daysThisWeek, 1, reason: 'a round is a day of study');
    expect(game.xp, 0);
  });

  testWidgets("Who's who opens from Explore and shows a group", (tester) async {
    await startApp(tester, profile: (t) => t..muslim = 'yes');
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text("Who's who"));
    await tapAndWait(tester, find.text('The first four leaders'));
    await tapAndWait(tester, find.text('Was named leader by Abu Bakr'));
    expect(find.byType(PersonCard), findsOneWidget);
    expect(find.text('The first caliph'), findsWidgets);
  });

  testWidgets('naming someone in the review ticks them as known', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t..muslim = 'yes');
    final context = tester.element(find.byType(AppShell));
    final people = PeopleScope.maybeOf(context)!;
    final question = BankScope.of(context)
        .peopleOf('foundations.schools-intro.1')
        .first;
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PracticeScreen(
              title: 'Review',
              subtitle: 'One name',
              color: Colors.purple,
              questions: [question],
            ),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.textContaining('Who is this?'), findsOneWidget);
    await tapAndWait(
      tester,
      find.text(question.options[question.answers.single]),
    );
    await tapAndWait(tester, find.text('Check'));
    expect(find.text('Right'), findsOneWidget);
    expect(people.known, {question.personId});
    expect(app.review.has(question.id), isTrue);
  });
}
