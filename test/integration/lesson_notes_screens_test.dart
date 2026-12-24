import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/notes/lesson_note.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets('a note written at the end of a lesson is there next time', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    final lesson = tester
        .widget<LessonScreen>(find.byType(LessonScreen))
        .lesson;
    final scrollable = find.byType(Scrollable).first;

    await tester.scrollUntilVisible(
      find.text('Add a note'),
      400,
      scrollable: scrollable,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Add a note'));
    await tester.enterText(
      find.descendant(
        of: find.byType(LessonNoteCard),
        matching: find.byType(TextField),
      ),
      'Ask what the second half adds.',
    );
    await tapAndWait(tester, find.text('Save note'));
    expect(find.text('Note saved.'), findsOne);
    expect(find.text('Ask what the second half adds.'), findsOne);
    expect(
      await tester.runAsync(() => LessonNotes.read(lesson.id)),
      'Ask what the second half adds.',
    );

    // Leave and come back: the note is read from the phone again.
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.text('Continue with'));
    await tester.scrollUntilVisible(
      find.text('Edit note'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    expect(find.text('Ask what the second half adds.'), findsOne);

    // Emptying the note removes it.
    await tapAndWait(tester, find.text('Edit note'));
    await tester.enterText(
      find.descendant(
        of: find.byType(LessonNoteCard),
        matching: find.byType(TextField),
      ),
      '',
    );
    await tapAndWait(tester, find.text('Save note'));
    expect(find.text('Note removed.'), findsOne);
    expect(find.text('Add a note'), findsOne);

    // Saving an empty note where there was none says nothing.
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tapAndWait(tester, find.text('Add a note'));
    await tapAndWait(tester, find.text('Save note'));
    expect(find.text('Note removed.'), findsNothing);
  });

  testWidgets('a note being written is kept when the learner leaves', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    final lesson = tester
        .widget<LessonScreen>(find.byType(LessonScreen))
        .lesson;
    await tester.scrollUntilVisible(
      find.text('Add a note'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    await tapAndWait(tester, find.text('Add a note'));
    await tester.enterText(
      find.descendant(
        of: find.byType(LessonNoteCard),
        matching: find.byType(TextField),
      ),
      'half a thought',
    );
    await tapAndWait(tester, find.byTooltip('Back'));
    expect(
      await tester.runAsync(() => LessonNotes.read(lesson.id)),
      'half a thought',
    );
  });
}
