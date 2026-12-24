import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/reading/lesson_steps.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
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

  testWidgets('a view opened on one step is closed again on the next', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReadingPrefs();
    await tester.runAsync(() => prefs.setLessonSteps(true));
    await tester.pumpWidget(
      ReadingScope(
        prefs: prefs,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                LessonBody(
                  lessonId: 'x',
                  color: Colors.blue,
                  blockData: const [
                    {'type': 'positions'},
                    {'type': 'positions'},
                  ],
                  head: const [],
                  blocks: const [
                    [_Toggle()],
                    [_Toggle()],
                  ],
                  tail: const [],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show other views'));
    await tester.pump();
    expect(find.text('All views'), findsOne);
    await tester.tap(find.text('Next step'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOne);
    expect(find.text('Show other views'), findsOne);
  });

  testWidgets('who used the switch in Settings is not offered steps', (
    tester,
  ) async {
    await startApp(
      tester,
      profile: (t) => t.muslim = 'no',
      reading: (r) => r
        ..setLessonSteps(true)
        ..setLessonSteps(false),
    );
    await tapAndWait(tester, find.text('Continue with'));
    expect(find.byType(LessonBody), findsOne);
    expect(find.text('Read in short steps?'), findsNothing);
  });

  testWidgets('a beginner is offered steps once, and one tap turns them on', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    expect(find.text('Read in short steps?'), findsOne);
    await tapAndWait(tester, find.text('Try steps'));
    expect(find.textContaining(RegExp(r'^Step 1 of \d+$')), findsOne);
    expect(find.text('Read in short steps?'), findsNothing);

    // Turned off again in Settings, the offer does not come back.
    await tapAndWait(tester, find.byTooltip('Back'));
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
    expect(find.text('Read in short steps?'), findsNothing);
  });
}

class _Toggle extends StatefulWidget {
  const _Toggle();

  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState extends State<_Toggle> {
  bool open = false;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => open = true),
    child: Text(open ? 'All views' : 'Show other views'),
  );
}
