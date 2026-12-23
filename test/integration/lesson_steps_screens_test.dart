import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/reading/lesson_steps.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';

import '../support/app_driver.dart';

/// Scrolls the lesson until [label] is built, then taps it.
Future<void> scrollAndTap(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.text(label),
    400,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 200,
  );
  await tapAndWait(tester, find.text(label));
}

void main() {
  testWidgets('with Lessons in steps on, a lesson pages through and resumes', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tapAndWait(tester, find.text('Reading'));
    await tester.scrollUntilVisible(
      find.text('Lessons in steps'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndWait(tester, find.text('Lessons in steps'));
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.byTooltip('Back'));

    await tapAndWait(tester, find.text('Continue with'));
    final lesson = tester
        .widget<LessonScreen>(find.byType(LessonScreen))
        .lesson;
    final count = lessonSteps(lesson.blocks.cast<Map<String, dynamic>>())
        .length;
    expect(count, greaterThan(1), reason: 'the first lesson is long enough');
    expect(find.text('Step 1 of $count'), findsOne);
    expect(find.text('Mark as done'), findsNothing);

    await scrollAndTap(tester, 'Next step');
    expect(find.text('Step 2 of $count'), findsOne);
    expect(find.text(lesson.summary), findsNothing);

    // Leave and come back: the lesson opens on the same step.
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.text('Continue with'));
    expect(find.text('Step 2 of $count'), findsOne);
    await tapAndWait(
      tester,
      find.text('You were here. Start from the beginning'),
    );
    expect(find.text('Step 1 of $count'), findsOne);

    for (var i = 1; i < count; i++) {
      await scrollAndTap(tester, 'Next step');
    }
    expect(find.text('Step $count of $count'), findsOne);
    await tester.scrollUntilVisible(
      find.text('Mark as done'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    expect(find.text('Next step'), findsNothing);
  });
}
