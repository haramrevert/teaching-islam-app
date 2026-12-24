import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/map/subject_map.dart';
import 'package:teaching_islam/features/start/map_window.dart';
import 'package:teaching_islam/features/start/path_picture.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/roadmap_screen.dart';
import 'package:teaching_islam/theme/app_look.dart';

import '../support/app_driver.dart';
import '../support/readable.dart';

void main() {
  setUpAll(loadRealFonts);

  testWidgets('the Graph look begins with the map around the next lesson', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      reading: (r) => r.look = AppLook.graph,
    );
    final window = find.byType(MapWindow);
    expect(window, findsOneWidget);
    expect(
      tester.getTopLeft(window).dy,
      lessThan(tester.getTopLeft(find.byType(NextCard)).dy),
    );
    expect([...paleTexts(tester), ...brokenTexts(tester)], isEmpty);

    // Looked at only: a tap anywhere opens the subject's own map, not a lesson.
    await tapAndWait(tester, window);
    expect(find.byType(TreeScreen), findsOneWidget);
    expect(find.byType(LessonScreen), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // It moves on with the learner.
    final before = tester.widget<MapWindow>(window).lessonId;
    app.track.done.add(before);
    await tester.runAsync(app.track.save);
    await tester.pumpAndSettle();
    final next = tester.widget<MapWindow>(window).lessonId;
    expect(next, isNot(before));

    // The whole map agrees with My path about what is next, although the lesson before it
    // was only read and its check not passed.
    await tapAndWait(tester, window);
    final map = tester.widget<SubjectMap>(find.byType(SubjectMap));
    expect(map.nextId, next);
    expect(
      map.branches
          .expand((b) => b.topics)
          .firstWhere((t) => t.id == next)
          .state,
      TopicState.open,
    );

    // It keeps agreeing after the learner has done lessons while the map is open.
    String? onPath() => tester
        .widget<NextCard>(find.byType(NextCard, skipOffstage: false))
        .step
        .lessonId;
    var compared = 0;
    for (var i = 0; i < 6; i++) {
      app.track.done.add(onPath()!);
      await tester.runAsync(app.track.save);
      await tester.pumpAndSettle();
      final now = tester.widget<SubjectMap>(find.byType(SubjectMap));
      final topic = now.branches
          .expand((b) => b.topics)
          .where((t) => t.id == onPath())
          .firstOrNull;
      if (topic == null) continue; // My path goes on in another subject.
      expect(now.nextId, onPath());
      expect(topic.state, TopicState.open);
      compared++;
    }
    expect(compared, greaterThan(1));

    // "Whole map" shows every subject, not My path again.
    await tapAndWait(tester, find.text('Whole map'));
    expect(find.byType(TreesScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NextCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final look in AppLook.all) {
    final drawn =
        look.startPicture != StartPicture.none &&
        look.startPicture != StartPicture.map;
    if (!drawn) continue;
    testWidgets('${look.name} begins with a picture of the whole path', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      final app = await startApp(
        tester,
        profile: (t) => t.muslim = 'no',
        reading: (r) => r
          ..look = look
          ..textScale = 1.5,
      );
      expect(find.byType(PathPicture), findsOneWidget);
      expect(find.byType(NextCard), findsOneWidget);
      // How far the learner is stands there in words too, not only in ink.
      expect(find.textContaining('Stage 1 of '), findsOneWidget);
      expect(
        find.semantics.byLabel(RegExp(r'(^|\n)0\s+of \d+ steps done')),
        findsOne,
      );
      expect([...paleTexts(tester), ...brokenTexts(tester)], isEmpty);

      final next = tester.widget<NextCard>(find.byType(NextCard)).step;
      app.track.done.add(next.lessonId!);
      await tester.runAsync(app.track.save);
      await tester.pumpAndSettle();
      expect(
        find.semantics.byLabel(RegExp(r'(^|\n)1\s+of \d+ steps done')),
        findsOne,
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  for (final (size, scale) in [
    (const Size(412, 915), 1.0),
    (const Size(320, 640), 1.0),
    (const Size(915, 412), 1.0),
    (const Size(320, 640), 1.5),
  ]) {
    testWidgets('the map window shows the whole name of every lesson, '
        '${size.width.round()} wide, text $scale', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await startApp(
        tester,
        profile: (t) => t.muslim = 'no',
        reading: (r) => r
          ..look = AppLook.graph
          ..textScale = scale,
      );
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      final sections = {
        for (final s in ContentScope.of(navigator.context).sections) s.id,
      };
      final cut = <String>[];
      for (final tree in TreesScope.maybeOf(navigator.context)!.all) {
        // The path only leads to lessons, not to the trees of the trainers.
        if (!sections.contains(tree.id)) continue;
        for (final topic in tree.written) {
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [MapWindow(lessonId: topic.id)],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final window = tester.getRect(find.byType(SubjectMap).last);
          final name = tester.getRect(
            find.descendant(
              of: find.byType(SubjectMap).last,
              matching: find.text(topic.title, skipOffstage: false),
            ),
          );
          if (!window.contains(name.topLeft) ||
              !window.contains(name.bottomRight)) {
            cut.add('${topic.title}: $name in $window');
          }
          navigator.pop();
          await tester.pumpAndSettle();
        }
      }
      expect(cut, isEmpty, reason: cut.join('\n'));
    });
  }

  testWidgets('without a map to show, Graph begins with the progress', (
    tester,
  ) async {
    final app = await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      reading: (r) => r.look = AppLook.graph,
    );
    await tester.runAsync(() => app.game.setOn(false));
    await tester.pumpAndSettle();
    expect(find.byType(MapWindow), findsNothing);
    expect(
      tester.getTopLeft(find.byType(PathProgress)).dy,
      lessThan(tester.getTopLeft(find.byType(NextCard)).dy),
    );
  });

  testWidgets('the Classic look begins with the path itself', (tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.byType(MapWindow), findsNothing);
    expect(find.byType(PathPicture), findsNothing);
    expect(find.byType(NextCard), findsOneWidget);
  });
}
