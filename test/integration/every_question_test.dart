import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/main.dart';

import '../support/app_driver.dart';
import '../support/screen_checker.dart';

/// Opens every question, answers it and checks it, like every_screen_test.dart does with the
/// other screens. A file of its own, so that both run at the same time.
void main() {
  setUpAll(loadRealFonts);

  // In light mode every question is opened, thousands of them, in parts that each stay far
  // from the time limit of a test. Together the parts leave none out.
  const parts = 4;
  for (final (name, mode, black, part) in [
    for (final (name, mode, black) in screenModes)
      if (mode == ThemeMode.dark)
        (name, mode, black, null)
      else
        for (var i = 0; i < parts; i++) (name, mode, black, i),
  ]) {
    final which = part == null ? '' : ', part ${part + 1} of $parts';
    testWidgets('every question fits and is readable, $name mode$which', (
      tester,
    ) async {
      final checker = await ScreenChecker.start(
        tester,
        mode: mode,
        black: black,
      );
      final ScreenChecker(:navigator, :problems, :open) = checker;
      final content = ContentScope.of(navigator.context);
      // Without My path behind the questions, which would be built anew after every answer.
      navigator.pushAndRemoveUntil(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const Scaffold(
            backgroundColor: Colors.black,
            body: SizedBox.shrink(),
          ),
        ),
        (_) => false,
      );
      await tester.pumpAndSettle();
      final bank = BankScope.of(navigator.context);
      final questions = [
        for (final s in content.sections)
          for (final id in s.modules.expand((m) => m.lessonIds)) ...[
            ...bank.forLesson(id).where((q) => q.id.startsWith('q:')),
            ...bank.peopleOf(id),
          ],
        ...bank.chains,
      ];
      expect(questions.length, greaterThan(50));
      // Every question in light mode. The dark modes change only colours, and those hang on
      // the subject, the kind of question and whether the answer is marked right or wrong,
      // so there one of each is enough.
      final shown = <String>{};
      for (final (i, question) in questions.indexed) {
        if (part != null && i % parts != part) continue;
        final section = content.sectionOfLesson(question.lessonId).id;
        final look =
            '$section ${question.kind} ${question.phrase != null} '
            '${question.answers.contains(0)}';
        if (!shown.add(look) && mode == ThemeMode.dark) continue;
        await open(
          'Question ${question.id}',
          PracticeScreen(
            title: 'Check yourself',
            subtitle: content.lessonNow(question.lessonId).title,
            color: content.sectionOfLesson(question.lessonId).color,
            questions: [question],
          ),
          then: () async {
            Future<void> tap(Finder what) async {
              await tester.ensureVisible(what);
              await tester.pump();
              await tester.tap(what);
              await tester.pump();
            }

            switch (question.kind) {
              case QuestionKind.build:
                await tap(find.byKey(const ValueKey('tile-0')));
              case QuestionKind.match:
                for (var i = 0; i < question.pairs.length; i++) {
                  await tap(find.byKey(ValueKey('arabic-$i')));
                  await tap(find.byKey(ValueKey('other-$i')));
                }
              case QuestionKind.type:
                await tap(find.byKey(ValueKey('key-${question.target![0]}')));
              case QuestionKind.say:
                await tap(find.text('Show how it is read'));
                await tap(find.text('Read aloud without recording'));
                await tap(find.text('Nearly'));
                return;
              default:
                await tap(find.text(question.options.first).last);
            }
            await tap(find.text('Check'));
          },
        );
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
