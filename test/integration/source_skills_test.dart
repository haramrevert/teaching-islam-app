import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/source_skills/source_skills.dart';
import 'package:teaching_islam/features/source_skills/source_skills_screen.dart';

import '../support/app_driver.dart';
import '../support/readable.dart';

void main() {
  setUpAll(loadRealFonts);

  /// Opens the exercises from the Today box on My path.
  Future<void> openSkills(WidgetTester tester) async {
    await tapAndWait(tester, find.text('Only one part'));
    await tapAndWait(tester, find.text('Work with sources'));
  }

  final list = find.byType(Scrollable).last;

  Future<void> tapWhenSeen(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 150, scrollable: list);
    await tapAndWait(tester, f);
  }

  /// Answers the open question, rightly or with one option too many or wrong.
  Future<void> answer(WidgetTester tester, {required bool right}) async {
    final view = tester.widget<QuestionView>(find.byType(QuestionView));
    final q = view.question;
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (!q.answers.contains(i)) i,
    ].first;
    for (final i in right ? q.answers : {wrong}) {
      await tapWhenSeen(tester, find.text(q.options[i]));
    }
    await tapWhenSeen(tester, find.text('Check'));
    final next = find.byWidgetPredicate(
      (w) => w is Text && (w.data == 'Next question' || w.data == 'Finish'),
    );
    await tapWhenSeen(tester, next);
  }

  testWidgets('nothing to practise before a lesson with sources', (
    tester,
  ) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('foundations.core-beliefs.1'),
    );
    await tapAndWait(tester, find.text('Only one part'));
    expect(find.text('Work with sources'), findsNothing);
  });

  testWidgets('a round is passed and earns XP once', (tester) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await openSkills(tester);
    expect(find.byType(SourceSkillsScreen), findsOneWidget);

    Future<int> play({required bool right}) async {
      final before = app.game.xp;
      await tapAndWait(tester, find.text(SourceSkill.compareSchools.title));
      final screen = tester.widget<PracticeScreen>(find.byType(PracticeScreen));
      for (var i = 0; i < screen.questions.length; i++) {
        await answer(tester, right: right);
      }
      return app.game.xp - before;
    }

    expect(await play(right: false), 0);
    expect(find.textContaining('Not yet'), findsOneWidget);
    await tapWhenSeen(tester, find.text('Back'));

    expect(await play(right: true), greaterThan(0));
    expect(find.textContaining('Passed'), findsOneWidget);
    await tapWhenSeen(tester, find.text('Done'));

    // Again on the same day: good practice, no XP.
    expect(await play(right: true), 0);
    // These questions are made anew each time, so the daily review does not get them.
    expect(app.review.recalls.keys.where((id) => id.startsWith('s:')), isEmpty);
  });

  testWidgets('a source exercise does not raise the Arabic levels', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    Future<void> play(String id) async {
      final context = tester.element(find.byType(Scaffold).first);
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PracticeScreen(
              title: 'Test',
              subtitle: '',
              color: Colors.teal,
              questions: [
                Question(
                  id: id,
                  lessonId: 'arabic.alphabet.1',
                  prompt: 'Who wrote it?',
                  options: const ['One', 'Two'],
                  answers: const {0},
                  explain: '',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await answer(tester, right: true);
      await tapWhenSeen(tester, find.text('Done'));
    }

    await play('s:author:some-book');
    expect(app.skills.levelOf(Skill.reading).right, 0);
    // The same answer in a lesson's own question does count.
    await play('q:arabic.alphabet.1:1');
    expect(app.skills.levelOf(Skill.reading).right, 1);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('a round of each skill fits and is readable, ${mode.name}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await startApp(
        tester,
        profile: (t) => t
          ..muslim = 'no'
          ..done.addAll([
            'fiqh.purity.1',
            'fiqh.hajj.1',
            'fiqh.madhabs.1',
            'aqeedah.schools.1',
            'hadith-sciences.grading.1',
          ]),
        reading: (r) => r
          ..textScale = 1.5
          ..themeMode = mode,
      );
      await openSkills(tester);
      void check(String where) {
        expect(tester.takeException(), isNull, reason: where);
        expect(paleTexts(tester), isEmpty, reason: where);
        expect(brokenTexts(tester), isEmpty, reason: where);
      }

      check('the list');
      for (final skill in SourceSkill.values) {
        await tapWhenSeen(tester, find.text(skill.title));
        final round = tester.widget<PracticeScreen>(
          find.byType(PracticeScreen),
        );
        for (final q in round.questions) {
          check(q.id);
          await answer(tester, right: true);
        }
        await tapWhenSeen(tester, find.text('Done'));
      }
    });
  }
}
