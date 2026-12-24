import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/start/map_window.dart';
import 'package:teaching_islam/features/start/path_picture.dart';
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
    expect(tester.widget<MapWindow>(window).lessonId, isNot(before));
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

  testWidgets('the Classic look begins with the path itself', (tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.byType(MapWindow), findsNothing);
    expect(find.byType(PathPicture), findsNothing);
    expect(find.byType(NextCard), findsOneWidget);
  });
}
