import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/skills/skills_screen.dart';
import 'package:teaching_islam/main.dart';

import '../support/app_driver.dart';

/// Speaking tests in the Arabic lessons. The recorder itself is tested in
/// voice_practice_test.dart.
void main() {
  final question = Question.fromJson('arabic.script.1', const {
    'id': 'x',
    'kind': 'say',
    'prompt': 'Read this aloud.',
    'explain': 'Two short u-sounds.',
    'reveal': {
      'arabic': 'تُبْتُ',
      'transliteration': 'tubtu',
      'translation': 'I have repented',
    },
  });

  Future<(SkillStore, List<String>)> show(
    WidgetTester tester, {
    bool canWait = true,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'yes'
        ..setFamily('sunni'),
    );
    final context = tester.element(find.byType(AppShell));
    final log = <String>[];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SingleChildScrollView(
            child: QuestionView(
              question: question,
              content: ContentScope.of(context),
              color: Colors.indigo,
              onAnswered: (right) => log.add(right ? 'right' : 'wrong'),
              onPostponed: canWait ? () => log.add('later') : null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (app.skills, log);
  }

  Future<void> rate(WidgetTester tester, String rating) async {
    await tester.tap(find.text('Read aloud without recording'));
    await tester.pump();
    await tester.tap(find.text(rating));
    await tester.pumpAndSettle();
  }

  testWidgets('how it is read is hidden until asked for, the meaning longer', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('tubtu'), findsNothing);
    await tester.tap(find.text('Show how it is read'));
    await tester.pump();
    expect(find.text('tubtu'), findsOneWidget);
    expect(find.text('I have repented'), findsNothing);
    await rate(tester, 'Good');
    expect(find.text('Well read'), findsOneWidget);
    expect(find.text('I have repented'), findsOneWidget);
  });

  testWidgets('a good reading raises the speaking level', (tester) async {
    final (skills, log) = await show(tester);
    await rate(tester, 'Good');
    expect(log, ['right']);
    expect(skills.levelOf(Skill.speaking).right, 1);
  });

  testWidgets('a nearly good reading is no mistake, and raises no level', (
    tester,
  ) async {
    final (skills, log) = await show(tester);
    await rate(tester, 'Nearly');
    expect(log, ['right']);
    expect(skills.levelOf(Skill.speaking).right, 0);
  });

  testWidgets('a reading that did not work comes back', (tester) async {
    final (skills, log) = await show(tester);
    await rate(tester, 'Not yet');
    expect(log, ['wrong']);
    expect(find.text('It will come back later'), findsOneWidget);
    expect(skills.levelOf(Skill.speaking).right, 0);
  });

  testWidgets('someone who cannot speak now does it later', (tester) async {
    final (skills, log) = await show(tester);
    await tester.tap(find.text("I can't speak right now"));
    await tester.pumpAndSettle();
    expect(log, ['later']);
    expect(skills.postponed, [question.id]);
  });

  testWidgets('speaking tests can be switched off for good', (tester) async {
    final (skills, _) = await show(tester, canWait: false);
    expect(find.text("I can't speak right now"), findsNothing);
    Navigator.of(tester.element(find.byType(QuestionView))).push(
      MaterialPageRoute<void>(
        builder: (_) => const SkillsScreen(color: Colors.indigo),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speaking tests'));
    await tester.pumpAndSettle();
    expect(skills.leavesOut(question), isTrue);
  });
}
