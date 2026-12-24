import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/practice/practice_screen.dart';
import 'package:teaching_islam/features/progress/progress_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/quran/quran_data.dart';
import 'package:teaching_islam/features/quran/root_screen.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:teaching_islam/features/reading/reading_screen.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reading settings', () {
    const phrase = {
      'arabic': 'سلام',
      'transliteration': 'salām',
      'translation': 'peace',
    };

    double arabicFontSize(WidgetTester tester) =>
        tester.widget<Text>(find.text('سلام')).style!.fontSize!;

    testWidgets(
      'Arabic lines grow with the Arabic size setting, English does not',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = ReadingPrefs();
        await tester.pumpWidget(
          ReadingScope(
            prefs: prefs,
            child: const MaterialApp(
              home: Scaffold(body: ArabicTriad(phrase: phrase)),
            ),
          ),
        );
        final before = arabicFontSize(tester);
        final englishBefore = tester
            .widget<Text>(find.text('peace'))
            .style!
            .fontSize;

        await tester.runAsync(() => prefs.setArabicScale(1.5));
        await tester.pump();

        expect(arabicFontSize(tester), closeTo(before * 1.5, 0.01));
        expect(
          tester.widget<Text>(find.text('peace')).style!.fontSize,
          englishBefore,
        );
      },
    );

    testWidgets('settings are saved and loaded again', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        final a = ReadingPrefs();
        await a.setArabicScale(1.3);
        await a.setTextScale(1.2);
        final b = ReadingPrefs();
        await b.load();
        expect(b.arabicScale, closeTo(1.3, 0.001));
        expect(b.textScale, closeTo(1.2, 0.001));
        await b.setTextScale(null);
        final c = ReadingPrefs();
        await c.load();
        expect(c.textScale, isNull);
      });
    });

    testWidgets(
      'the reading screen shows a three-line preview and both controls',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = ReadingPrefs();
        await tester.pumpWidget(
          ReadingScope(
            prefs: prefs,
            child: const MaterialApp(home: ReadingScreen()),
          ),
        );
        expect(find.text('ashhadu an lā ilāha illā-llāh'), findsOneWidget);
        expect(find.text('Arabic size'), findsOneWidget);
        expect(find.text('Text size'), findsNothing);

        await tester.tap(find.text('Text size follows my phone'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(find.text('Text size'), findsOneWidget);
      },
    );
  });

  group('check yourself', () {
    testWidgets(
      'a lesson with questions offers a check, and answers are scored',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final content = ContentRepository();
        final track = Track()
          ..muslim = 'yes'
          ..knowledge = 'new';
        final review = ReviewStore();
        late QuestionBank bank;
        await tester.runAsync(() async {
          await content.load();
          bank = QuestionBank(content);
          await bank.load();
        });
        await tester.pumpWidget(
          TeachingIslamApp(
            content: content,
            track: track,
            review: review,
            bank: bank,
          ),
        );
        await tester.pumpAndSettle();
        final ctx = tester.element(find.byType(Scaffold).first);
        Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) => PracticeScreen(
              title: 'Check yourself',
              subtitle: 'Test',
              color: Colors.blue,
              questions: [bank.byId('q:fiqh.purity.1:laughter')!],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Which school\'s manual counts loud laughter during a prayer as breaking wudu?',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Maliki'));
        await tester.pump();
        await tester.tap(find.text('Check'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(find.text('Not quite. Right answer: Hanafi'), findsOneWidget);
        expect(review.has('q:fiqh.purity.1:laughter'), isTrue);
        await tester.scrollUntilVisible(find.text('Finish'), 200);
        await tester.tap(find.text('Finish'));
        await tester.pumpAndSettle();
        expect(find.text('0 of 1 right'), findsOneWidget);
      },
    );
  });

  group('rulings grid', () {
    testWidgets(
      'the wudu grid shows above the school lists and opens the quote',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final content = ContentRepository();
        final grids = GridBank();
        await tester.runAsync(() async {
          await content.load();
          await grids.load();
        });
        final track = Track()..muslim = 'yes';
        final lesson = content.lessonNow('fiqh.purity.1');
        final grid = grids.before('fiqh.purity.1', 3)!;
        await tester.pumpWidget(
          ContentScope(
            content: content,
            child: TrackScope(
              track: track,
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: RulingsGridView(
                      grid: grid,
                      lesson: lesson,
                      section: content.section('fiqh'),
                      track: track,
                      content: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Eating camel meat'), findsOneWidget);
        await tester.tap(
          find.bySemanticsLabel(
            RegExp(r'^Hanbali, Eating camel meat: Breaks wudu'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hanbali · Eating camel meat'), findsOneWidget);
        expect(find.textContaining('وأكل لحم الإبل'), findsOneWidget);
      },
    );

    testWidgets(
      'a cell can quote from another block of the lesson (hajj: Hanafi tawaf)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final content = ContentRepository();
        final grids = GridBank();
        await tester.runAsync(() async {
          await content.load();
          await grids.load();
        });
        final track = Track()..muslim = 'yes';
        final grid = grids.before('fiqh.hajj.1', 7)!;
        await tester.pumpWidget(
          ContentScope(
            content: content,
            child: TrackScope(
              track: track,
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: RulingsGridView(
                      grid: grid,
                      lesson: content.lessonNow('fiqh.hajj.1'),
                      section: content.section('fiqh'),
                      track: track,
                      content: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(
          find.bySemanticsLabel(RegExp(r'^Hanafi, The tawaf of ifada')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('وهو ركن فيه'), findsOneWidget);
        Navigator.of(tester.element(find.byType(BottomSheet))).pop();
        await tester.pumpAndSettle();
        // A dash is explained without the subject of another table.
        await tester.tap(
          find.bySemanticsLabel(RegExp(r"^Hanafi, Standing at 'Arafa")),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('wudu'), findsNothing);
      },
    );
  });

  group('quran data', () {
    // A small made-up fixture: the real data files are not in the repository (see
    // assets/quran/README.md), so these tests check the code, not the corpus.
    final fixture = _FakeBundle({
      'assets/quran/roots.json': jsonEncode({
        'source': 'test fixture',
        'roots': {
          'طهر': {
            't': 'ṭ-h-r',
            'm': 'be clean, be pure',
            'forms': [
              ['طَهَّرَ', 'ṭahhara', 2],
              ['مُطَهَّر', 'muṭahhar', 1],
            ],
            'occ': '2:222:10 2:222:15 56:79:4',
          },
        },
      }),
      'assets/quran/term_roots.json': jsonEncode({
        'roots': {'tahara': 'طهر'},
      }),
      'assets/quran/verses.tsv':
          '2\t222\tفي الآية\n56\t79\tلا يمسه إلا المطهرون\n',
    });

    testWidgets('the root page shows counts, forms and verses', (tester) async {
      final data = QuranData(bundle: fixture);
      await tester.runAsync(() async {
        await data.root('طهر');
        await data.verse('2:222');
      });
      await tester.pumpWidget(
        QuranScope(
          data: data,
          child: const MaterialApp(home: RootScreen(root: 'طهر')),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('3'), findsWidgets);
      expect(find.text('ṭahhara'), findsOneWidget);
      expect(find.text('be clean, be pure'), findsOneWidget);
    });
  });

  group('progress map', () {
    testWidgets('shows lessons read and marks each lesson by state', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final content = ContentRepository();
      await tester.runAsync(content.load);
      final track = Track()
        ..muslim = 'yes'
        ..done.add('fiqh.purity.1');
      await tester.pumpWidget(
        ContentScope(
          content: content,
          child: TrackScope(
            track: track,
            child: const MaterialApp(home: ProgressScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('lesson read'), findsOneWidget);
      final wudu = find.bySemanticsLabel('Wudu: what breaks it, read');
      await tester.scrollUntilVisible(wudu, 300);
      expect(wudu, findsOneWidget);
      expect(find.textContaining('days in a row'), findsNothing);
    });
  });
}

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final manifest = {
        for (final f in files.keys)
          f: [
            <String, Object>{'asset': f},
          ],
      };
      return const StandardMessageCodec().encodeMessage(manifest)!;
    }
    final text = files[key];
    if (text == null) throw FlutterError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}
