import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/start/map_window.dart';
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

  testWidgets('other looks begin with the path itself', (tester) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    expect(find.byType(MapWindow), findsNothing);
    expect(find.byType(NextCard), findsOneWidget);
  });
}
