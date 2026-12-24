import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/main.dart';

import '../support/app_driver.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('the rulings table stays readable at the largest text', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'yes'
        ..setFamily('sunni'),
    );
    final grids = GridBank();
    await tester.runAsync(grids.load);
    final content = ContentScope.of(tester.element(find.byType(AppShell)));
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    Future<void> show(double scale) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      Navigator.of(tester.element(find.byType(AppShell))).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: SingleChildScrollView(
              child: RulingsGridView(
                grid: grids.before('fiqh.purity.1', 3)!,
                lesson: content.lessonNow('fiqh.purity.1'),
                section: content.section('fiqh'),
                track: app.track,
                content: content,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final scale in [1.0, 2.0]) {
      await show(scale);
      expect(find.byType(Table), scale == 1 ? findsOneWidget : findsNothing);
      for (final name in ['Han.', 'Mal.', 'Sha.', 'Hbl.']) {
        // Its height on the screen, after any shrinking.
        expect(
          tester.getRect(find.text(name)).height,
          greaterThan(12 * scale * 0.9),
          reason: '$name at $scale',
        );
      }
      // The longest verdict fits in the sheet too.
      await tapAndWait(
        tester,
        find.bySemanticsLabel(RegExp('^Hanafi, Sleep.*under conditions')),
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(RulingsGridView))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the first start says what the app is, and can skip questions', (
    tester,
  ) async {
    final app = await startApp(tester);
    expect(find.text('Welcome to Learn Islam'), findsOneWidget);
    expect(find.textContaining('does not preach'), findsOneWidget);
    await tapAndWait(tester, find.text('Skip the questions'));
    expect(find.text('Continue with'), findsOneWidget);
    expect(app.track.muslim, 'skip');
    expect(app.track.family, isNull);
  });

  testWidgets('"Start over" can be read to its end on a small phone', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    await startApp(
      tester,
      profile: (t) => t..muslim = 'no',
      reading: (r) => r.textScale = 1.5,
    );
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tester.scrollUntilVisible(
      find.text('Start over'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndWait(tester, find.text('Start over'));
    final box = find.byType(AlertDialog);
    final text = find.descendant(
      of: box,
      matching: find.textContaining('verses you memorized stay.'),
    );
    final scroll = find.descendant(of: box, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scroll.first).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final cancel = find.descendant(of: box, matching: find.text('Cancel'));
    expect(
      tester.getRect(text).bottom,
      lessThanOrEqualTo(tester.getRect(cancel).top),
    );
    // The whole text takes the room it needs, so nothing of it is left out.
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
    );
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(
        paragraph.getMaxIntrinsicHeight(paragraph.size.width) - 1,
      ),
    );
  });

  testWidgets('the welcome shows only with the first question', (tester) async {
    await startApp(tester);
    await tapAndWait(tester, find.text('Yes'));
    await tapAndWait(tester, find.text('Next'));
    expect(find.text('Welcome to Learn Islam'), findsNothing);
    expect(find.text('Skip the questions'), findsNothing);
  });

  testWidgets(
    'Settings hides the choice about rulings until there is a school',
    (tester) async {
      final app = await startApp(
        tester,
        profile: (t) => t
          ..muslim = 'yes'
          ..setFamily('sunni'),
      );
      await tapAndWait(tester, find.byTooltip('Settings'));
      expect(find.text('Your choices'), findsOneWidget);
      expect(find.text('How rulings are shown'), findsNothing);
      app.track.madhab = 'hanafi';
      await tester.runAsync(app.track.save);
      await tester.pumpAndSettle();
      expect(find.text('How rulings are shown'), findsOneWidget);
      for (final heading in [
        'Look and sound',
        'Your progress',
        'Help and feedback',
        'This app on your phone',
      ]) {
        await tester.scrollUntilVisible(
          find.text(heading),
          200,
          scrollable: find.byType(Scrollable).last,
        );
      }
    },
  );

  testWidgets('"Your reading" opens from the progress page', (tester) async {
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('foundations.core-beliefs.1'),
    );
    expect(find.text('Your reading'), findsNothing);
    await tapAndWait(tester, find.text('Level 1'));
    await tester.scrollUntilVisible(
      find.text('Your reading'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndWait(tester, find.text('Your reading'));
    expect(find.byType(AppBar), findsWidgets);
    expect(find.widgetWithText(AppBar, 'Your reading'), findsOneWidget);
  });

  testWidgets('a study day without XP shows the week, not "Level 1, 0 XP"', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t..muslim = 'no');
    expect(find.textContaining('week'), findsNothing);
    await tester.runAsync(() => app.game.earn(0));
    await tester.pumpAndSettle();
    expect(find.text('Choose your week'), findsOneWidget);
    expect(find.textContaining('Level'), findsNothing);
    expect(find.textContaining('XP'), findsNothing);
    await tester.runAsync(() => app.game.earn(10));
    await tester.pumpAndSettle();
    expect(find.text('Level 1'), findsOneWidget);
  });

  testWidgets('a long name on the progress page wraps instead of shrinking', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('foundations.core-beliefs.1'),
      reading: (r) => r.textScale = 1.5,
    );
    await tapAndWait(tester, find.text('Level 1'));
    for (final name in [
      'Maryam Test Verylongname',
      'Abdurrahmanabdulmuhaymin',
    ]) {
      await tester.runAsync(() => app.game.setLook('name', name));
      await tester.pumpAndSettle();
      final title = tester.getRect(find.text('Newcomer')).height;
      expect(tester.getRect(find.text(name)).height, greaterThan(2 * title));
    }
  });
}
