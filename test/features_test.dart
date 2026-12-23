import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';
import 'dart:io';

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
import 'package:teaching_islam/features/search/search_index.dart';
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

        await tester.tap(find.byType(Switch));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(find.text('Text size'), findsOneWidget);
      },
    );
  });

  group('check yourself', () {
    test('every hand-written question file is well formed and points at a real quote', () async {
      final repo = ContentRepository();
      await repo.load();
      final dir = Directory('assets/content/checks');
      final files = dir.listSync().whereType<File>().toList();
      expect(files, isNotEmpty);
      for (final f in files) {
        final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        final lessonId = json['lesson'] as String;
        expect(f.uri.pathSegments.last, '$lessonId.json');
        final lesson = await repo.lesson(lessonId);
        final ids = <String>{};
        for (final raw
            in (json['questions'] as List).cast<Map<String, dynamic>>()) {
          final q = Question.fromJson(lessonId, raw);
          expect(ids.add(q.id), isTrue, reason: 'duplicate ${q.id}');
          expect(q.options.length, greaterThanOrEqualTo(2), reason: q.id);
          expect(
            q.options.toSet().length,
            q.options.length,
            reason: '${q.id} repeats an option',
          );
          expect(q.answers, isNotEmpty, reason: q.id);
          expect(
            q.answers.every((a) => a >= 0 && a < q.options.length),
            isTrue,
            reason: q.id,
          );
          expect(
            q.multiple,
            q.answers.length > 1,
            reason: '${q.id}: "multiple" must match the answers',
          );
          expect(q.explain, isNotNull, reason: '${q.id} needs an explanation');
          if (raw['ref'] != null) {
            final c = q.ref!.citationIn(lesson);
            expect(c, isNotNull, reason: '${q.id} points at nothing');
            expect(
              c!['quote'] ?? c['url'],
              isNotNull,
              reason: '${q.id} points at a citation with no quote',
            );
            final find = (raw['ref'] as Map)['find'] as String?;
            if (find != null) {
              final text = '${c['quote'] ?? ''}${c['quoteTranslation'] ?? ''}';
              expect(
                text.contains(find),
                isTrue,
                reason:
                    '${q.id}: the lesson changed and the quote moved; rebuild the checks',
              );
            }
          }
        }
      }
    });

    test('phrase questions offer the right meaning among others', () async {
      final repo = ContentRepository();
      await repo.load();
      final bank = QuestionBank(repo);
      await bank.load();
      final qs = bank.forLesson('fiqh.purity.1');
      final phrase = qs.where((q) => q.phrase != null).toList();
      expect(phrase, isNotEmpty);
      for (final q in phrase) {
        expect(q.options.length, 4);
        expect(q.options[q.answers.single], q.phrase!['translation']);
      }
      expect(bank.byId(phrase.first.id), same(phrase.first));
      expect(bank.byId('q:fiqh.purity.1:laughter')?.options[0], 'Hanafi');
      expect(bank.byId('q:no.such.lesson:x'), isNull);
    });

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
        expect(find.text('Not quite: Hanafi'), findsOneWidget);
        expect(review.has('q:fiqh.purity.1:laughter'), isTrue);
        await tester.scrollUntilVisible(find.text('Finish'), 200);
        await tester.tap(find.text('Finish'));
        await tester.pumpAndSettle();
        expect(find.text('0 of 1 right'), findsOneWidget);
      },
    );
  });

  group('review', () {
    test(
      'a remembered card comes back days later, a forgotten one sooner',
      () async {
        SharedPreferences.setMockInitialValues({});
        var now = DateTime.utc(2027, 1, 1, 9);
        final store = ReviewStore(clock: () => now);
        await store.enroll(['a', 'b']);
        expect(store.due(), ['a', 'b']);
        await store.record('a', remembered: true);
        await store.record('b', remembered: false);
        expect(store.due(), isEmpty);
        final a = store.nextDue('a')!.difference(now);
        final b = store.nextDue('b')!.difference(now);
        expect(a.inHours, greaterThanOrEqualTo(24));
        expect(b, lessThan(a));

        now = now.add(const Duration(days: 60));
        expect(store.due().toSet(), {'a', 'b'});

        final again = ReviewStore(clock: () => now);
        await again.load();
        expect(again.total, 2);
        expect(again.due().toSet(), {'a', 'b'});
      },
    );

    test('new cards are capped per session', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ReviewStore();
      await store.enroll([for (var i = 0; i < 50; i++) 'c$i']);
      expect(store.due().length, ReviewStore.maxNewPerDay);
    });

    test('a damaged store is dropped instead of blocking the app', () async {
      SharedPreferences.setMockInitialValues({'review.v1': '{not json'});
      final store = ReviewStore();
      await store.load();
      expect(store.total, 0);
    });
  });

  group('rulings grid', () {
    test('every grid matches its positions block and every cell points at a quote', () async {
      final repo = ContentRepository();
      await repo.load();
      final files = Directory('assets/content/grids')
          .listSync()
          .whereType<File>();
      expect(files, isNotEmpty);
      for (final f in files) {
        final grid = RulingsGrid.fromJson(
          jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
        );
        final lesson = await repo.lesson(grid.lessonId);
        expect(lesson.blocks[grid.block]['type'], 'positions', reason: f.path);
        for (final row in grid.rows) {
          expect(
            row.cells.keys.toSet(),
            grid.schools.toSet(),
            reason: '${row.label} misses a school',
          );
          for (final e in row.cells.entries) {
            expect(['yes', 'if', 'no', 'none'], contains(e.value.verdict));
            if (e.value.verdict == 'none') {
              expect(e.value.source, isNull, reason: '${row.label}/${e.key}');
            } else {
              final c = grid.citation(lesson, e.key, e.value);
              expect(
                c?['quote'],
                isA<String>(),
                reason: '${row.label}/${e.key} has no quote',
              );
              final find = e.value.find;
              if (find != null) {
                expect(
                  '${c!['quote']}${c['quoteTranslation'] ?? ''}',
                  contains(find),
                  reason:
                      '${row.label}/${e.key}: the lesson changed and the quote moved',
                );
              }
            }
          }
        }
      }
    });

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

    test('reads roots, counts and verses from the data files', () async {
      final data = QuranData(bundle: fixture);
      expect(await data.rootOfTerm('tahara'), 'طهر');
      final r = (await data.root('طهر'))!;
      expect(r.occurrences.length, 3);
      expect(r.suraCount, 2);
      expect(r.forms.length, 2);
      expect(r.bySura().first, (2, 2));
      expect(await data.verse('56:79'), 'لا يمسه إلا المطهرون');
    });

    test(
      'without the data files, word pages leave the Quran card out',
      () async {
        final data = QuranData(bundle: _FakeBundle({}));
        expect(await data.rootOfTerm('tahara'), isNull);
        expect(await data.root('طهر'), isNull);
        expect(await data.verse('1:1'), isNull);
      },
    );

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

  group('quran data from MASAQ', () {
    // The real files in assets/quran/, built by tool/build_quran.py.
    final bundle = _FileBundle();

    test('every verse is there', () async {
      final data = QuranData(bundle: bundle);
      expect(await data.verse('1:1'), startsWith('بِسْمِ'));
      expect(await data.verse('114:6'), isNotNull);
      final lines = File('assets/quran/verses.tsv').readAsLinesSync();
      expect(lines.where((l) => l.isNotEmpty).length, 6236);
    });

    test('hand-checked roots have the expected counts', () async {
      final data = QuranData(bundle: bundle);
      expect(data.source, isEmpty);
      // Counts that match the Quranic Arabic Corpus for the same roots.
      for (final (root, n) in [('رسل', 513), ('كفر', 525), ('عمل', 360)]) {
        expect((await data.root(root))!.occurrences.length, n, reason: root);
      }
      expect(data.source, contains('MASAQ'));
      expect(data.source, contains('CC BY 4.0'));
    });

    test(
      'every glossary term with a root points at a root in the data',
      () async {
        final data = QuranData(bundle: bundle);
        Map<String, dynamic> read(String path) =>
            jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
        final terms =
            read('assets/quran/term_roots.json')['roots']
                as Map<String, dynamic>;
        final ids = {
          for (final t in read('assets/content/terms.json')['terms'] as List)
            (t as Map)['id'],
        };
        for (final MapEntry(:key, :value) in terms.entries) {
          expect(ids, contains(key));
          final r = await data.root(value as String);
          expect(r, isNotNull, reason: key);
          expect(r!.meaning, isNotNull, reason: key);
        }
        expect(await data.rootOfTerm('sunna'), 'سنن');
        final sunna = (await data.root('سنن'))!;
        expect(sunna.forms.first.transliteration, 'sunna');
        expect(sunna.occurrences.length, 19);
        // Roots checked in the second batch, against the same QAC totals.
        for (final (term, n) in [
          ('iman', 878),
          ('ulama', 854),
          ('zakat', 59),
        ]) {
          final root = (await data.rootOfTerm(term))!;
          expect((await data.root(root))!.occurrences.length, n, reason: term);
        }
        // One stem spells both jinn and janna (garden); they are listed apart.
        final jinn = (await data.root((await data.rootOfTerm('jinn'))!))!;
        expect(
          jinn.forms.map((f) => f.transliteration),
          containsAll(['jinn', 'jannāt']),
        );
        // qiyas is not a Quranic word: its root has a meaning but no verses.
        expect((await data.root('قيس'))!.occurrences, isEmpty);
      },
    );
  });

  group('search', () {
    test('spellings of one word fold to the same key', () {
      expect(fold('wudhu'), fold('wudu'));
      expect(fold('wuḍūʾ'), fold('wudu'));
      expect(fold('Wudoo'), fold('wudu'));
      expect(fold('وُضُوء'), fold('وضوء'));
      expect(fold('الصلاة'), fold('الصلاه'));
    });

    test('finds the wudu lesson under several spellings', () async {
      final content = ContentRepository();
      await content.load();
      final index = SearchIndex(content);
      await index.load();
      for (final q in ['wudhu', 'wuḍūʾ', 'wudu breaks', 'وضوء']) {
        final ids = index.search(q).map((h) => h.id).toList();
        expect(ids, contains('fiqh.purity.1'), reason: q);
      }
      expect(index.search('zzzqqq'), isEmpty);
    });
  });

  group('progress map', () {
    test('question ids name their lesson', () {
      expect(lessonOfQuestion('q:fiqh.purity.1:sleep'), 'fiqh.purity.1');
      expect(lessonOfQuestion('p:fiqh.purity.1:4'), 'fiqh.purity.1');
      expect(lessonOfQuestion('odd'), isNull);
    });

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
      expect(find.text('lessons read'), findsOneWidget);
      final wudu = find.bySemanticsLabel('Wudu: what breaks it, read');
      await tester.scrollUntilVisible(wudu, 300);
      expect(wudu, findsOneWidget);
      expect(find.textContaining('days in a row'), findsNothing);
    });
  });
}

/// Serves the given text files, and an asset manifest that lists them.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final manifest = {
        for (final f in Directory('assets').listSync(recursive: true))
          if (f is File)
            f.path: [
              <String, Object>{'asset': f.path},
            ],
      };
      return const StandardMessageCodec().encodeMessage(manifest)!;
    }
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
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
