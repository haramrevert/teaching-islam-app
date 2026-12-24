import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/game/checks.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/skills/skills_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/settings_screen.dart';
import 'package:teaching_islam/widgets/blocks.dart';

import '../support/app_driver.dart';

Finder keyFor(String letter) => find.byKey(ValueKey('key-$letter'));

Finder arabic(String text) =>
    find.byWidgetPredicate((w) => w is ArabicText && w.text == text);

void main() {
  const channel = MethodChannel('org.teachingislam/keyboard');

  Future<(RunningApp, BuildContext)> start(WidgetTester tester) async {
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
    return (app, tester.element(find.byType(AppShell)));
  }

  Future<void> open(WidgetTester tester, BuildContext context, Widget w) async {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    await tester.pumpAndSettle();
  }

  Future<List<String>> ask(
    WidgetTester tester,
    BuildContext context,
    Map<String, dynamic> q, {
    String? keyboard,
  }) async {
    final log = <String>[];
    await open(
      tester,
      context,
      Scaffold(
        body: SingleChildScrollView(
          child: QuestionView(
            question: Question.fromJson('arabic.script.1', {
              'id': 'x',
              'kind': 'type',
              'prompt': 'Type it.',
              'explain': 'Because.',
              ...q,
            }, keyboard: keyboard),
            content: ContentScope.of(context),
            color: Colors.indigo,
            onAnswered: (right) => log.add(right ? 'right' : 'wrong'),
            onPostponed: () => log.add('later'),
          ),
        ),
      ),
    );
    return log;
  }

  testWidgets('typing a word on the keyboard of the letters known so far', (
    tester,
  ) async {
    final (app, context) = await start(tester);
    final log = await ask(tester, context, {
      'answer': 'بين',
    }, keyboard: 'ابتثني');
    expect(keyFor('ق'), findsNothing);
    expect(find.text("Use my phone's keyboard"), findsNothing);
    for (final k in ['ب', 'ت', 'backspace', 'ي', 'ن']) {
      await tester.tap(keyFor(k));
      await tester.pump();
    }
    expect(arabic('بين'), findsOneWidget);
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(log, ['right']);
    expect(find.text('Right'), findsOneWidget);
    expect(app.skills.levelOf(Skill.writing).right, 1);
  });

  testWidgets('a wrong word shows the right one', (tester) async {
    final (app, context) = await start(tester);
    final log = await ask(tester, context, {'answer': 'قال'});
    await tester.tap(keyFor('ق'));
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(log, ['wrong']);
    expect(find.text('Not quite'), findsOneWidget);
    expect(arabic('قال'), findsOneWidget);
    expect(app.skills.levelOf(Skill.writing).started, isFalse);
  });

  testWidgets('vowel signs have keys when the question is about them', (
    tester,
  ) async {
    final (_, context) = await start(tester);
    final log = await ask(tester, context, {'answer': 'بِ', 'vowels': true});
    await tester.tap(keyFor('ب'));
    await tester.tap(keyFor('\u0650'));
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(log, ['right']);
  });

  testWidgets("the phone's own keyboard can be used instead", (tester) async {
    final (app, context) = await start(tester);
    final log = await ask(tester, context, {'answer': 'قال'});
    await tester.tap(find.text("Use my phone's keyboard"));
    await tester.pumpAndSettle();
    expect(app.skills.phoneKeyboard, isTrue);
    expect(keyFor('ق'), findsNothing);
    await tester.enterText(find.byType(TextField), 'قَالَ');
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(log, ['right']);
  });

  testWidgets('a typing test can wait, and is found under "Your Arabic"', (
    tester,
  ) async {
    final (app, context) = await start(tester);
    final bank = BankScope.of(context);
    final q = bank
        .forLesson('arabic.script.1')
        .firstWhere((q) => q.kind == QuestionKind.type);
    await open(
      tester,
      context,
      Scaffold(
        body: SingleChildScrollView(
          child: QuestionView(
            question: q,
            content: ContentScope.of(context),
            color: Colors.indigo,
            onAnswered: (_) => fail('not answered'),
            onPostponed: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Do this later'));
    await tester.pumpAndSettle();
    expect(app.skills.postponed, [q.id]);

    // It stays out of the daily review until it is done.
    await tester.runAsync(() => app.review.enroll([q.id]));
    expect(app.review.due(), isNot(contains(q.id)));

    await open(tester, context, const SkillsScreen(color: Colors.indigo));
    await tester.tap(find.text('Do the test you saved for later'));
    await tester.pumpAndSettle();
    expect(find.text(q.prompt), findsOneWidget);
  });

  testWidgets('typing tests can be switched off for good', (tester) async {
    final (app, context) = await start(tester);
    await open(tester, context, const SkillsScreen(color: Colors.indigo));
    expect(find.text('Writing: not started yet'), findsOneWidget);
    await tester.tap(find.text('Typing tests'));
    await tester.pumpAndSettle();
    expect(app.skills.isOff(QuestionKind.type), isTrue);
  });

  testWidgets("the guide finds the phone's Arabic and opens its settings", (
    tester,
  ) async {
    var arabicOn = false;
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return call.method == 'hasArabic' ? arabicOn : true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final (_, context) = await start(tester);
    await open(tester, context, const SkillsScreen(color: Colors.indigo));
    await tester.tap(find.text("Arabic on your phone's keyboard"));
    await tester.pumpAndSettle();
    expect(find.text('Arabic is switched on.'), findsNothing);

    await tester.tap(find.text("Open my phone's keyboard settings"));
    arabicOn = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls, contains('openSettings'));
    expect(find.text('Arabic is switched on.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'بيت');
    await tester.pump();
    expect(find.text('It works: you typed Arabic.'), findsOneWidget);
  });

  testWidgets('the guide says so when the settings do not open', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final (_, context) = await start(tester);
    await open(tester, context, const SkillsScreen(color: Colors.indigo));
    await tester.tap(find.text("Arabic on your phone's keyboard"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Open my phone's keyboard settings"));
    await tester.pumpAndSettle();
    expect(find.textContaining('The settings did not open.'), findsOneWidget);
  });

  Question typing(int n) => Question.fromJson('arabic.script.1', {
    'id': 'x$n',
    'kind': 'type',
    'prompt': 'Type number $n.',
    'explain': 'Because.',
    'answer': 'بيت',
    'reveal': const {
      'arabic': 'بيت',
      'transliteration': 'bayt',
      'translation': 'a house',
    },
  });

  testWidgets('a check goes on without the tests put off, but keeps five', (
    tester,
  ) async {
    final (app, context) = await start(tester);
    await open(
      tester,
      context,
      PracticeScreen(
        title: 'Check yourself',
        subtitle: '',
        color: Colors.indigo,
        questions: [for (var n = 1; n <= 7; n++) typing(n)],
        goal: CheckGoal(
          needed: 6,
          onPassed: () async {},
          retry: () => const [],
          passedText: '',
        ),
      ),
    );
    expect(find.text('Pass with 6 right · 1 of 7'), findsOneWidget);
    await tapAndWait(tester, find.text('Do this later'));
    expect(find.text('Type number 2.'), findsOneWidget);
    await tapAndWait(tester, find.text('Do this later'));
    expect(find.text('Pass with 4 right · 1 of 5'), findsOneWidget);
    expect(find.text('Do this later'), findsNothing);
    expect(app.skills.postponed, [
      'q:arabic.script.1:x1',
      'q:arabic.script.1:x2',
    ]);
  });

  testWidgets('a review of one test that is put off closes', (tester) async {
    final (_, context) = await start(tester);
    await open(
      tester,
      context,
      PracticeScreen(
        title: 'Review',
        subtitle: '',
        color: Colors.indigo,
        questions: [typing(1)],
      ),
    );
    await tapAndWait(tester, find.text('Do this later'));
    expect(find.byType(PracticeScreen), findsNothing);
  });

  testWidgets('every typing and speaking test in a check can be put off', (
    tester,
  ) async {
    final (_, context) = await start(tester);
    final checks = CheckBuilder(
      ContentScope.of(context),
      BankScope.of(context),
    );
    for (var lesson = 1; lesson <= 7; lesson++) {
      for (var i = 0; i < 20; i++) {
        final asked = checks.forTopic('arabic.script.$lesson');
        expect(asked.length, checkLength);
        expect(
          asked.where((q) => !q.canWait).length,
          greaterThanOrEqualTo(fewestInCheck),
        );
      }
    }
  });

  testWidgets('starting over says that the Arabic levels go too', (
    tester,
  ) async {
    final (_, context) = await start(tester);
    await open(tester, context, const SettingsScreen());
    await tapAndWait(tester, find.text('Start over'));
    expect(find.textContaining('your Arabic levels'), findsOneWidget);
  });

  testWidgets('switched-off tests are not in the check of a lesson', (
    tester,
  ) async {
    final (app, context) = await start(tester);
    CheckBuilder checks() => CheckBuilder(
      ContentScope.of(context),
      BankScope.of(context),
      skip: app.skills.leavesOut,
    );
    bool typed(Question q) => q.kind == QuestionKind.type;
    Iterable<Question> asked() => [
      for (var i = 0; i < 10; i++) ...checks().forTopic('arabic.script.1'),
    ];
    expect(asked().where(typed), isNotEmpty);
    await tester.runAsync(
      () => app.skills.setOff(QuestionKind.type, off: true),
    );
    expect(asked().where(typed), isEmpty);
  });
}
