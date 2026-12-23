import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/game/game_widgets.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets('finishing a lesson shows the XP it earned', (tester) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.text('Level 1'), findsOne);
    expect(find.text('0 XP'), findsOne);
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
    final app = await startApp(tester, profile: (t) => t.muslim = 'no');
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
    await tapAndWait(tester, find.text('XP and levels'));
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
}
