import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/arabic/arabic_blocks.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/practice/question_view.dart';
import 'package:teaching_islam/widgets/blocks.dart';

/// Finds Arabic script shown through [ArabicText].
Finder arabic(String text) =>
    find.byWidgetPredicate((w) => w is ArabicText && w.text == text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentRepository content;
  setUpAll(() async {
    content = ContentRepository();
    await content.load();
  });

  Future<List<bool>> show(WidgetTester tester, Map<String, dynamic> q) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final answers = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuestionView(
              question: Question.fromJson('arabic.alphabet.1', {
                'id': 'x',
                'explain': 'Because.',
                ...q,
              }),
              content: content,
              color: Colors.indigo,
              onAnswered: answers.add,
            ),
          ),
        ),
      ),
    );
    return answers;
  }

  const build = {
    'kind': 'build',
    'prompt': 'Build the word binā.',
    'tiles': ['بِ', 'نَ', 'ا'],
    'extra': ['تَ'],
  };

  testWidgets('letters tapped in order build the word', (tester) async {
    final answers = await show(tester, build);
    for (final t in ['بِ', 'تَ']) {
      await tester.tap(arabic(t));
      await tester.pump();
    }
    expect(arabic('بِتَ'), findsOneWidget);
    await tester.tap(find.byTooltip('Take back the last tile'));
    await tester.pump();
    for (final t in ['نَ', 'ا']) {
      await tester.tap(arabic(t));
      await tester.pump();
    }
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(answers, [true]);
    expect(find.text('Right'), findsOneWidget);
    expect(find.text('Check'), findsNothing);
  });

  testWidgets('a wrongly built word shows the right one', (tester) async {
    final answers = await show(tester, build);
    await tester.tap(arabic('تَ'));
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(answers, [false]);
    expect(find.text('Not quite'), findsOneWidget);
    expect(arabic('بِنَا'), findsOneWidget);
  });

  testWidgets('the right word stands there once when its meaning follows', (
    tester,
  ) async {
    await show(tester, {
      ...build,
      'reveal': {
        'arabic': 'بِنَا',
        'transliteration': 'binā',
        'translation': 'with us',
      },
    });
    await tester.tap(arabic('تَ'));
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(arabic('بِنَا'), findsOneWidget);
    expect(find.text('with us'), findsOneWidget);
  });

  group('matching', () {
    const match = {
      'kind': 'match',
      'prompt': 'Match each letter with its sound.',
      'pairs': [
        ['ب', 'b'],
        ['ت', 't'],
        ['ن', 'n'],
      ],
    };

    Future<void> pair(WidgetTester tester, String a, String b) async {
      await tester.tap(arabic(a));
      await tester.pump();
      await tester.tap(find.text(b));
      await tester.pump();
    }

    testWidgets('all pairs right', (tester) async {
      final answers = await show(tester, match);
      await pair(tester, 'ب', 'b');
      await pair(tester, 'ت', 't');
      final check = find.widgetWithText(FilledButton, 'Check');
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      await pair(tester, 'ن', 'n');
      await tester.tap(check);
      await tester.pump();
      expect(answers, [true]);
      expect(find.text('What belongs together'), findsNothing);
    });

    testWidgets('a pair can be taken apart, and wrong pairs are corrected', (
      tester,
    ) async {
      final answers = await show(tester, match);
      await pair(tester, 'ب', 'n');
      await tester.tap(arabic('ب'));
      await tester.pump();
      await pair(tester, 'ب', 't');
      await pair(tester, 'ت', 'b');
      await pair(tester, 'ن', 'n');
      await tester.tap(find.text('Check'));
      await tester.pump();
      expect(answers, [false]);
      expect(find.byIcon(Icons.close), findsNWidgets(4));
      expect(find.text('b'), findsNWidgets(2));
      expect(find.text('What belongs together'), findsOneWidget);
    });
  });

  testWidgets('a wrong choice between Arabic options shows the right one', (
    tester,
  ) async {
    final answers = await show(tester, {
      'prompt': 'Which letter is bāʾ?',
      'arabicOptions': true,
      'options': ['ب', 'ت', 'ث'],
      'answers': [0],
    });
    await tester.tap(arabic('ت'));
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(answers, [false]);
    expect(arabic('ب'), findsNWidgets(2));
  });

  testWidgets('a passage opens word by word and can hide its vowels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReadingBlock(
              color: Colors.indigo,
              content: content,
              block: const {
                'source': {'kind': 'quran', 'surah': 112, 'ayah': '1'},
                'words': [
                  {
                    'arabic': 'قُلْ',
                    'transliteration': 'qul',
                    'translation': 'say!',
                  },
                  {
                    'arabic': 'هُوَ',
                    'transliteration': 'huwa',
                    'translation': 'he',
                  },
                ],
                'translation': 'Say: He',
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('Quran 112:1'), findsOneWidget);
    expect(find.text('qul'), findsNothing);
    await tester.tap(arabic('قُلْ'));
    await tester.pump();
    expect(find.text('qul'), findsOneWidget);
    expect(find.text('Say: He'), findsNothing);
    await tester.tap(find.text('Show the translation'));
    await tester.tap(find.text('Hide the vowels'));
    await tester.pump();
    expect(find.text('Say: He'), findsOneWidget);
    expect(arabic('هو'), findsOneWidget);
  });

  testWidgets('a tapped letter opens its card where it can be seen', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final grid = content
        .lessonNow('arabic.alphabet.1')
        .blocks
        .firstWhere((b) => b['type'] == 'letters' && b['grid'] == true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [LettersBlock(block: grid, color: Colors.indigo)],
          ),
        ),
      ),
    );
    for (final l in (grid['letters'] as List).cast<Map<String, dynamic>>()) {
      final tile = find.descendant(
        of: find.byType(InkWell),
        matching: arabic(l['letter'] as String),
      );
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final sound = tester.getRect(find.text(l['sound'] as String));
      expect(sound.top, greaterThanOrEqualTo(0), reason: '${l['name']}');
      expect(sound.bottom, lessThanOrEqualTo(640), reason: '${l['name']}');
    }
  });

  testWidgets('every Arabic lesson block fits a narrow phone', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final blocks = [
      for (final m in content.section('arabic').modules)
        for (final id in m.lessonIds)
          for (final b in content.lessonNow(id).blocks)
            if (const {
              'letters',
              'words',
              'table',
              'reading',
            }.contains(b['type']))
              b,
    ];
    expect(blocks, isNotEmpty);
    for (final b in blocks) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              key: UniqueKey(),
              child: switch (b['type']) {
                'letters' => LettersBlock(block: b, color: Colors.indigo),
                'words' => WordsBlock(block: b),
                'table' => TableBlock(block: b),
                _ => ReadingBlock(
                  block: b,
                  content: content,
                  color: Colors.indigo,
                ),
              },
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
