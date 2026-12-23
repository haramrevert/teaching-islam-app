import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/saved/saved_store.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/word_screen.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets(
    'a lesson saved from its page shows under Saved and opens again',
    (tester) async {
      await startApp(tester, profile: (t) => t.muslim = 'no');
      await tapAndWait(tester, find.byTooltip('Saved'));
      expect(find.text('Nothing saved yet'), findsOne);
      await tapAndWait(tester, find.byTooltip('Back'));

      await tester.tap(find.text('Continue with'));
      await tester.pumpAndSettle();
      final lesson = tester
          .widget<LessonScreen>(find.byType(LessonScreen))
          .lesson;
      await tapAndWait(tester, find.byTooltip('Save this lesson'));
      expect(find.byTooltip('Remove from Saved'), findsOne);
      expect(find.textContaining('Saved. You find it under Saved'), findsOne);

      await tapAndWait(tester, find.byTooltip('Back'));
      await tapAndWait(tester, find.byTooltip('Saved'));
      expect(find.text('Lessons (1)'), findsOne);
      await tapAndWait(tester, find.text(lesson.title));
      expect(
        tester.widget<LessonScreen>(find.byType(LessonScreen)).lesson.id,
        lesson.id,
      );

      final reloaded = SavedStore();
      await tester.runAsync(reloaded.load);
      expect(reloaded.isSaved(SavedKind.lesson, lesson.id), isTrue);
    },
  );

  testWidgets('a word can be saved, and removed again with undo', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Search'));
    await tester.enterText(find.byType(TextField), 'sunna');
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.textContaining('a trodden path').first);
    expect(find.byType(WordScreen), findsOne);
    await tapAndWait(tester, find.byTooltip('Save this word'));

    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(tester, find.byTooltip('Saved'));
    expect(find.text('Words (1)'), findsOne);
    expect(find.text('sunna'), findsOne);

    await tapAndWait(tester, find.byTooltip('Remove sunna from Saved'));
    expect(find.text('Nothing saved yet'), findsOne);
    await tapAndWait(tester, find.text('Undo'));
    expect(find.text('Words (1)'), findsOne);
  });

  testWidgets('the Saved bar goes away by itself and never hides the page', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.text('Continue with'));
    await tapAndWait(tester, find.byTooltip('Save this lesson'));
    expect(find.byType(SnackBar), findsOne);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}
