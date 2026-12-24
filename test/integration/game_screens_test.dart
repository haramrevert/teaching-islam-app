import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/theme/app_colors.dart';
import 'package:teaching_islam/features/feedback/feedback_store.dart';
import 'package:teaching_islam/features/feedback/moments.dart';
import 'package:teaching_islam/features/game/celebration.dart';
import 'package:teaching_islam/features/game/checks.dart';
import 'package:teaching_islam/features/game/game_screen.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/game/game_widgets.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/presentation/presentation_prefs.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/features/review/review_widgets.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/skills/skills_screen.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_driver.dart';

/// Answers the open questions, all right or all wrong, until the summary shows.
Future<void> answerAll(WidgetTester tester, {required bool right}) async {
  while (find.byType(QuestionView).evaluate().isNotEmpty) {
    final q = tester.widget<QuestionView>(find.byType(QuestionView)).question;
    final picks = right
        ? q.answers
        : {
            [for (var i = 0; i < q.options.length; i++) i]
                .firstWhere((i) => !q.answers.contains(i)),
          };
    for (final i in picks) {
      await tapAndWait(tester, find.text(q.options[i]).first);
    }
    await tapAndWait(tester, find.text('Check'));
    final next = find.byWidgetPredicate(
      (w) => w is Text && (w.data == 'Next question' || w.data == 'Finish'),
    );
    await scrollAndTap(tester, next);
  }
}

/// For something further down a list than what is built so far.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).last,
  );
  await tapAndWait(tester, finder);
}

void main() {
  testWidgets('finishing a lesson shows the XP it earned', (tester) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.byType(LevelBar), findsNothing, reason: 'nothing to show yet');
    expect(find.text('Choose your week'), findsNothing);
    await tapAndWait(tester, find.text('Continue with'));
    await tester.scrollUntilVisible(
      find.text('Mark as done'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Mark as done'));
    expect(app.game.xp, Xp.read);
    expect(find.text('+10 XP'), findsOne);
    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('10 XP'), findsOne);
  });

  testWidgets('reaching the goal of the week by reading is mentioned', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.runAsync(() => app.game.setGoal(1));
    await tapAndWait(tester, find.text('Continue with'));
    await tester.scrollUntilVisible(
      find.text('Mark as done'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Mark as done'));
    expect(find.text('+10 XP · You reached your goal for this week'), findsOne);
    expect(app.game.takeMoment(), isNull);
  });

  testWidgets('lessons done before the game layer existed count', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.addAll([
          for (final id in ['purity', 'prayer', 'fasting', 'zakat', 'hajj'])
            'fiqh.$id.1',
        ]),
    );
    expect(app.game.xp, 5 * Xp.read);
    expect(find.text('Level 2'), findsOne);
    expect(app.game.rhythm.daysThisWeek, 0);
  });

  testWidgets('the weekly goal and plan can be set and are kept', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.text('Choose your week'));
    expect(find.text('Your progress'), findsOne);
    await tapAndWait(tester, find.text('4 days'));
    expect(app.game.rhythm.goal, 4);
    await tapAndWait(tester, find.text('Plan when you study'));
    await tester.enterText(find.byType(TextField), 'After breakfast');
    await tapAndWait(tester, find.text('Save'));
    expect(find.text('I study: After breakfast'), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('0 of 4 days this week'), findsOne);
  });

  testWidgets('Your progress shows the Arabic skills once one is begun', (
    tester,
  ) async {
    // On a small phone with large text, where the lines need the most room.
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      reading: (r) => r.textScale = 1.5,
    );
    await tester.runAsync(() => app.game.awardOnce('test', xp: 10));
    unawaited(
      Navigator.of(tester.element(find.byType(Scaffold).first))
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen())),
    );
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('How you earn XP'),
      300,
      scrollable: list,
    );
    expect(find.text('Your Arabic'), findsNothing);

    await tester.runAsync(() async {
      for (var i = 0; i < 5; i++) {
        await app.skills.practised(Skill.writing, 'letter $i');
      }
    });
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('How these levels grow'),
      -100,
      scrollable: list,
    );
    expect(find.text('Your Arabic'), findsOneWidget);
    expect(find.text('Writing: level 1'), findsOneWidget);
    expect(find.text('Reading: not started yet'), findsOneWidget);

    await tapAndWait(tester, find.text('How these levels grow'));
    expect(find.byType(SkillsScreen), findsOneWidget);
  });

  testWidgets('a spare day that filled in is mentioned the week after', (
    tester,
  ) async {
    var now = DateTime(2027, 1, 4, 9); // A Monday.
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      clock: () => now,
    );
    await tester.runAsync(() async {
      await app.game.setGoal(3);
      await app.game.awardOnce('a', xp: 10);
      now = DateTime(2027, 1, 5, 9);
      await app.game.awardOnce('b', xp: 10);
    });
    now = DateTime(2027, 1, 11, 9);
    unawaited(
      Navigator.of(tester.element(find.byType(Scaffold).first))
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Weeks kept so far: 1'), findsOne);
    expect(find.textContaining('A spare day filled in last week'), findsOne);
  });

  testWidgets('the game layer can be switched off and on again', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tapAndWait(tester, find.text('XP, levels and knowledge map'));
    expect(app.game.on, isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('XP'), findsNothing);
    expect(find.byType(LevelBar), findsNothing);
    expect(app.game.xp, Xp.read, reason: 'progress is still counted');
  });

  testWidgets('no text is cut off on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tester.runAsync(() => app.game.setGoal(7));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Level 1'));
    await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a topic takes root once its questions are recalled later', (
    tester,
  ) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime.utc(2026, 1, 1, 12);
      const lesson = 'fiqh.purity.1';
      final content = ContentRepository();
      await content.load();
      final bank = QuestionBank(content);
      await bank.load();
      final track = Track();
      final review = ReviewStore(clock: () => now);
      final game = GameStore(clock: () => now);
      final sync = GameSync(
        track: track,
        bank: bank,
        review: review,
        game: game,
      );
      await sync.sync();
      final ids = [for (final q in bank.questionsIfAny(lesson)) q.id];
      Future<void> answerAll() async {
        for (final id in ids) {
          await review.record(id, remembered: true);
        }
      }

      await answerAll();
      await answerAll();
      await game.passTopic(lesson);
      expect(game.rooted, isEmpty, reason: 'same day');
      now = now.add(const Duration(days: 60));
      await answerAll();
      expect(game.rooted, {lesson});
      sync.dispose();
    });
  });

  testWidgets('passing a check opens the next topic of the tree', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Map'));
    await tapAndWait(tester, find.byTooltip('Show as a list'));
    await tapAndWait(tester, find.text('Basics'));
    expect(find.text('Next: The shahada: the declaration of faith'), findsOne);

    // A locked topic says what opens it, and can still be read.
    await tapAndWait(tester, find.text('The five pillars'));
    expect(find.text('Opens after you pass:'), findsOne);
    await tapAndWait(tester, find.text('Just read it'));
    await tester.scrollUntilVisible(
      find.text('Builds on'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapAndWait(tester, find.text('The five pillars'));
    await tapAndWait(tester, find.text('I know this: take a test'));
    expect(find.textContaining('Pass with'), findsOne);
    await answerAll(tester, right: false);
    expect(find.textContaining('Not yet: 0 of'), findsOne);
    expect(find.text('Worth another look'), findsOne);
    expect(app.game.passed, isEmpty);
    expect(app.game.xp, 0);

    await scrollAndTap(tester, find.text('Try again'));
    await answerAll(tester, right: true);
    expect(find.textContaining('Passed: '), findsOne);
    expect(find.text('+${Xp.passed} XP'), findsOne);
    await scrollAndTap(tester, find.text('Done'));
    expect(app.game.passed, {'foundations.core-beliefs.1'});
    expect(find.text('Passed'), findsOne);
    await tapAndWait(tester, find.text('The five pillars'));
    expect(find.text('Opens after you pass:'), findsNothing);
  });

  testWidgets('the map shows that a lesson was read but not checked', (
    tester,
  ) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.addAll([
          'foundations.core-beliefs.1',
          'foundations.core-beliefs.2',
        ]),
    );
    await tapAndWait(tester, find.text('Map'));
    await tapAndWait(tester, find.byTooltip('Show as a list'));
    await tapAndWait(tester, find.text('Basics'));
    expect(find.text('Read, not checked yet'), findsOne);
    expect(
      find.textContaining('Read, not checked yet. Opens later'),
      findsOne,
      reason: 'also for a lesson read ahead of the map',
    );
  });

  testWidgets('"Check yourself" is the strong button until it is passed', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    await tester.scrollUntilVisible(
      find.text('Mark as done'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    Color colorOfCheck() => tester
        .widget<Material>(
          find
              .descendant(
                of: find.byType(CheckYourselfCard),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;
    final strong = colorOfCheck();
    final done = find.ancestor(
      of: find.text('Mark as done'),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(done, findsOne);
    await tester.runAsync(
      () => app.game.passTopic('foundations.core-beliefs.1'),
    );
    await tester.pumpAndSettle();
    expect(colorOfCheck(), isNot(strong));
  });

  testWidgets('the check after a lesson marks it as read when passed', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    await tester.scrollUntilVisible(
      find.text('Check yourself'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Check yourself'));
    await answerAll(tester, right: true);
    await scrollAndTap(tester, find.text('Done'));
    expect(app.track.done, {'foundations.core-beliefs.1'});
    expect(app.game.xp, Xp.read + Xp.passed);
    expect(find.text('Passed. Take it again any time.'), findsOne);
  });

  testWidgets('the branch test is optional and gives its own reward', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.runAsync(() async {
      for (var i = 1; i <= 9; i++) {
        await app.game.passTopic('fiqh.madhabs.$i');
      }
    });
    await tester.pumpAndSettle();
    final played = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('org.teachingislam/feedback'),
      (call) async {
        final args = call.arguments as Map;
        played.add('${args['sound']} after ${args['delay']}');
        return null;
      },
    );
    await tester.runAsync(
      () =>
          FeedbackScope.read(tester.element(find.byType(Scaffold).first))!
              .setSoundOn(true),
    );
    final before = app.game.xp;
    await tapAndWait(tester, find.text('Map'));
    await tapAndWait(tester, find.byTooltip('Show as a list'));
    await tester.scrollUntilVisible(
      find.text('Law'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(TreesScreen),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    await tapAndWait(tester, find.text('Law'));
    await scrollAndTap(tester, find.text('Chapter test').first);
    expect(find.textContaining('of $branchTestLength'), findsOne);
    await answerAll(tester, right: true);
    expect(find.textContaining('Tested in Fiqh'), findsOne);
    expect(find.byType(CelebratedEmblem), findsOne);
    expect(played, [contains('level_gained')], reason: 'only the biggest');
    await scrollAndTap(tester, find.text('Done'));
    expect(app.game.branchTests, 1);
    expect(app.game.passedBranch('fiqh/schools'), isTrue);
    expect(app.game.xp, before + Xp.branchTest);
  });

  testWidgets('a long review can be done in a short piece', (tester) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.addAll(['fiqh.purity.1', 'fiqh.prayer.1']),
    );
    await tapAndWait(tester, find.text('Only one part'));
    await tapAndWait(tester, find.text('Just 5 questions'));
    expect(find.textContaining(RegExp('^5 of \\d+ due today')), findsOne);
  });

  testWidgets('a name, a title and an emblem can be chosen', (tester) async {
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.textContaining('Level 1'));
    await tapAndWait(tester, find.text('Choose a name, title and emblem'));
    // Letter by letter, as on a phone: the keyboard stays open from the first one on.
    await tester.showKeyboard(find.byType(TextField));
    for (final typed in ['N', 'No', '', 'N', 'Noo', 'Noor']) {
      tester.testTextInput.enterText(typed);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue, reason: typed);
      expect(app.game.look('name') ?? '', typed);
    }
    tester.testTextInput.closeConnection();
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Octagon'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndWait(tester, find.bySemanticsLabel('Octagon'));
    expect(app.game.look('pattern'), 'octagon');
    // What is not earned says what earns it and is not chosen.
    await tapAndWait(
      tester,
      find.bySemanticsLabel(RegExp('^Ten-pointed star. Locked')),
    );
    expect(find.text('Ten-pointed star: Reach level 3.'), findsOne);
    await tester.scrollUntilVisible(
      find.text('Each colour is a subject. Yours: Foundations.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(app.game.look('pattern'), 'octagon');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Noor'), findsOne);
    expect(find.text('Newcomer'), findsOne);
  });

  testWidgets('a celebration ends by itself, and stands still when asked to', (
    tester,
  ) async {
    Future<void> show({required bool still}) => tester.pumpWidget(
      MaterialApp(
        theme: appTheme(AppColors.light),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: CelebratedEmblem(
            key: ValueKey(still),
            child: const Text('emblem'),
          ),
        ),
      ),
    );
    double opacity() => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(CelebratedEmblem),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    await show(still: false);
    expect(opacity(), 0);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await show(still: true);
    expect(opacity(), 1);
    expect(tester.hasRunningAnimations, isFalse);

    SharedPreferences.setMockInitialValues({});
    final prefs = PresentationPrefs();
    await tester.runAsync(() => prefs.set(quiet: true));
    await tester.pumpWidget(
      PresentationScope(
        prefs: prefs,
        child: MaterialApp(
          theme: appTheme(AppColors.light),
          home: const CelebratedEmblem(child: Text('emblem')),
        ),
      ),
    );
    expect(opacity(), 1, reason: 'quiet celebrations');
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('every moment of the game layer has a sound', () {
    expect(
      {for (final k in MomentKind.values) k.name},
      {for (final m in Moment.values) m.name},
    );
  });

  testWidgets('without the game layer there is no Knowledge map', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.text('Map'), findsOne);
    await tapAndWait(tester, find.text('Map'));
    await tester.runAsync(() => app.game.setOn(false));
    await tester.pumpAndSettle();
    expect(find.text('Map'), findsNothing);
    expect(find.textContaining('steps done'), findsOne);
  });

  testWidgets('the trees fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('fiqh.purity.1'),
    );
    await tapAndWait(tester, find.textContaining('Level 1'));
    await tapAndWait(tester, find.text('Choose a name, title and emblem'));
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Map'));
    await tapAndWait(tester, find.text('Basics'));
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('The five pillars'));
    expect(tester.takeException(), isNull);
  });
}
