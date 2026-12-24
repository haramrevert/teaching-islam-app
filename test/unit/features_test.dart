import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:teaching_islam/features/cards/flash_pile.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/progress/progress_screen.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/quran/quran_data.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/features/review/review_widgets.dart';
import 'package:teaching_islam/features/search/search_index.dart';
import 'package:teaching_islam/features/typing/arabic_keyboard.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
          final q = Question.fromJson(
            lessonId,
            raw,
            keyboard: json['keyboard'] as String?,
          );
          expect(ids.add(q.id), isTrue, reason: 'duplicate ${q.id}');
          expect(q.explain, isNotNull, reason: '${q.id} needs an explanation');
          if (q.kind == QuestionKind.build) {
            expect(q.tiles.length, greaterThanOrEqualTo(2), reason: q.id);
            expect(
              q.tiles.join(q.joiner),
              isNot(q.target),
              reason: '${q.id} shows its answer',
            );
            continue;
          }
          if (q.kind == QuestionKind.type) {
            final signs = q.vowels ? arabicMarkKeys : '';
            final keys =
                ' $signs${q.keys ?? '${arabicKeyRows.join()}$arabicHeldKeys'}';
            for (final letter in q.target!.split('')) {
              expect(
                keys.contains(letter),
                isTrue,
                reason: '${q.id}: no key for "$letter"',
              );
            }
            continue;
          }
          if (q.kind == QuestionKind.say) {
            for (final line in ['arabic', 'transliteration', 'translation']) {
              expect(q.reveal![line], isNotEmpty, reason: '${q.id}: $line');
            }
            continue;
          }
          if (q.kind == QuestionKind.match) {
            expect(q.pairs.length, greaterThanOrEqualTo(3), reason: q.id);
            expect(
              {for (final p in q.pairs) p.$1}.length,
              q.pairs.length,
              reason: '${q.id} repeats an item',
            );
            continue;
          }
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

    test('the right answer is not usually in the same place', () async {
      final content = ContentRepository();
      await content.load();
      final bank = QuestionBank(content);
      await bank.load();
      final places = <int, int>{};
      for (final s in content.sections) {
        for (final id in s.modules.expand((m) => m.lessonIds)) {
          for (final q in bank.forLesson(id)) {
            if (!q.id.startsWith('q:') || q.multiple) continue;
            if (q.kind != QuestionKind.choose) continue;
            places.update(q.answers.single, (n) => n + 1, ifAbsent: () => 1);
          }
        }
      }
      final total = places.values.fold(0, (a, b) => a + b);
      expect(total, greaterThan(50));
      for (final MapEntry(key: place, value: count) in places.entries) {
        expect(
          count / total,
          lessThan(0.4),
          reason: 'place ${place + 1} is right $count of $total times',
        );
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
      final laughter = bank.byId('q:fiqh.purity.1:laughter')!;
      expect(laughter.options[laughter.answers.single], 'Hanafi');
      expect(bank.byId('q:no.such.lesson:x'), isNull);
    });
  });

  group('review', () {
    test(
      'a question counts as known after right answers on two days',
      () async {
        SharedPreferences.setMockInitialValues({});
        var now = DateTime.utc(2027, 1, 1, 9);
        final store = ReviewStore(clock: () => now);
        for (var i = 0; i < 3; i++) {
          await store.record('a', remembered: true);
        }
        expect(store.knownCount(), 0);
        now = now.add(const Duration(days: 1));
        await store.record('a', remembered: true);
        expect(store.knownCount(), 1);
      },
    );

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

    test(
      'people of a finished lesson come back from the next day, once each',
      () async {
        SharedPreferences.setMockInitialValues({});
        final content = ContentRepository();
        await content.load();
        final bank = QuestionBank(content);
        await bank.load();
        var now = DateTime(2027, 1, 1, 9).toUtc();
        final store = ReviewStore(clock: () => now);
        final track = Track();
        final sync = ReviewSync(track: track, bank: bank, store: store);
        addTearDown(sync.dispose);

        // Two lessons that share a person.
        final lessons = content.people.lessonPeople;
        final (a, b) = [
          for (final x in lessons.keys)
            for (final y in lessons.keys)
              if (x != y && lessons[x]!.any(lessons[y]!.contains)) (x, y),
        ].first;
        List<String> names() => [
          for (final id in store.ids)
            if (id.startsWith('w:') && !store.nextDue(id)!.isAfter(now)) id,
        ];

        track.done.add(a);
        await sync.sync();
        expect(names(), isEmpty, reason: 'not on the day of the lesson');
        track.done.add(b);
        await sync.sync();
        now = DateTime(2027, 1, 2, 7).toUtc();
        final people = [for (final id in names()) bank.byId(id)!.personId!];
        expect(people, hasLength(people.toSet().length));
        expect(people.toSet(), {...lessons[a]!, ...lessons[b]!});
      },
    );

    test(
      'questions and flash cards of a lesson wait until the next day',
      () async {
        SharedPreferences.setMockInitialValues({});
        final content = ContentRepository();
        await content.load();
        final bank = QuestionBank(content);
        await bank.load();
        var now = DateTime(2027, 1, 1, 9);
        final questions = ReviewStore(clock: () => now.toUtc());
        final track = Track();
        final sync = ReviewSync(track: track, bank: bank, store: questions);
        addTearDown(sync.dispose);
        final pile = FlashPile(
          track: track,
          content: content,
          store: ReviewStore(clock: () => now.toUtc(), key: 'flashcards.v1'),
          clock: () => now,
        );
        addTearDown(pile.dispose);

        await track.toggleDone('fiqh.purity.1');
        await pumpEventQueue();
        expect(questions.total, greaterThan(0));
        expect(pile.store.total, greaterThan(0));
        expect(questions.due(), isEmpty);
        expect(pile.due(), isEmpty);
        now = DateTime(2027, 1, 2, 7);
        expect(questions.due(), isNotEmpty);
        expect(pile.due(), isNotEmpty);
      },
    );

    test('"Who is this?" offers the right name among the group', () async {
      final content = ContentRepository();
      await content.load();
      final lessons = content.people.lessonPeople;
      for (final lesson in lessons.keys) {
        final questions = QuestionBank(content).peopleOf(lesson);
        expect(questions, hasLength(lessons[lesson]!.length), reason: lesson);
        for (final q in questions) {
          final name = content.people.byId[q.personId]!.name;
          expect(q.options[q.answers.single], name);
          // Four names, or everyone in a group of three.
          final group = content.people.circles.firstWhere(
            (c) => c.people.contains(q.personId),
          );
          expect(
            q.options.toSet(),
            hasLength(group.people.length < 4 ? group.people.length : 4),
            reason: q.id,
          );
          // A saved card is found again after a restart, before its lesson is opened.
          expect(QuestionBank(content).byId(q.id)?.options, q.options);
        }
      }
    });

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
            } else if (e.value.note == 'This passage is being checked.') {
              // A hidden passage (docs/TESTING.md): its cell says so and shows no quote.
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

    test('no verse loses a word that MASAQ files under the next one', () async {
      final data = QuranData(bundle: bundle);
      // Checked against the Tanzil text: MASAQ puts these words under the wrong number.
      // Each verse now has as many words as Tanzil gives it, and the lost one is back.
      for (final (ref, n, word) in [
        ('40:38', 8, 'يَاقَوْمِ'),
        ('37:102', 26, 'يَاأَبَتِ'),
        ('20:94', 18, 'لَا'),
      ]) {
        final words = (await data.verse(ref))!.split(' ');
        expect(words.length, n, reason: ref);
        expect(words, contains(word), reason: ref);
      }
    });

    test('every occurrence points at a word with the root\'s letters', () {
      // A word page colours the word at this place; one word off colours the wrong one.
      final verses = {
        for (final l in File('assets/quran/verses.tsv').readAsLinesSync())
          if (l.split('\t') case [final s, final a, final text])
            '$s:$a': text.split(' '),
      };
      final roots =
          (jsonDecode(File('assets/quran/roots.json').readAsStringSync())
                  as Map<String, dynamic>)['roots']
              as Map<String, dynamic>;
      const weak = 'اويءأإآؤئى';
      final marks = RegExp('[\u064b-\u0652\u0670]');
      var checked = 0;
      for (final MapEntry(key: root, :value) in roots.entries) {
        final letters = [
          for (var i = 0; i < root.length; i++)
            if (!weak.contains(root[i]) && (i == 0 || root[i] != root[i - 1]))
              root[i],
        ];
        final occ = (value as Map)['occ'] as String;
        for (final o in occ.isEmpty ? const <String>[] : occ.split(' ')) {
          final [s, a, w] = o.split(':');
          final words = verses['$s:$a']!;
          expect(int.parse(w), inInclusiveRange(1, words.length), reason: o);
          final word = words[int.parse(w) - 1].replaceAll(marks, '');
          var at = 0;
          for (final c in letters) {
            at = word.indexOf(c, at);
            expect(at, isNot(-1), reason: '$root at $o is $word');
            at++;
          }
          checked++;
        }
      }
      expect(checked, greaterThan(10000));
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
      // Doubled letters fold together, so this must not fold into part of a real word.
      expect(index.search('vvvxxx'), isEmpty);
    });

    test('the search is prepared once, in small pieces', () async {
      final content = ContentRepository();
      await content.load();
      final index = SearchIndex(content);
      expect(index.search('prayer'), isEmpty);
      var pieces = 0;
      final done = Future.wait([index.load(), index.load()]);
      while (!index.ready) {
        await Future<void>.delayed(Duration.zero);
        pieces++;
      }
      await done;
      // The app can draw and answer in between.
      expect(pieces, greaterThan(10));
      final ids = [for (final h in index.search('prayer')) h.id];
      expect(ids, isNotEmpty);
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('a name with "al-" is searched by the name itself', () async {
      final content = ContentRepository();
      await content.load();
      final index = SearchIndex(content);
      await index.load();
      for (final name in ['al-Kafi', 'al-Bukhari', 'al-Shafi\'i']) {
        final word = fold(name).split(' ').last;
        final hits = index.search(name).where((h) => h.kind == HitKind.lesson);
        expect(hits, isNotEmpty);
        for (final h in hits.where((h) => h.snippet.isNotEmpty)) {
          expect(fold(h.snippet.join(' ')), contains(word), reason: h.id);
        }
      }
      // Lessons that keep naming the book come before one that names it in passing.
      final kafi = index
          .search('al-Kafi')
          .firstWhere((h) => h.kind == HitKind.lesson);
      final text = jsonEncode(content.lessonNow(kafi.id).blocks);
      expect('Kafi'.allMatches(text).length, greaterThan(2));
      expect(index.search('al'), isNotEmpty);
    });

    test('equally good hits stay in the order of the sections', () async {
      final content = ContentRepository();
      await content.load();
      final index = SearchIndex(content);
      await index.load();
      final order = [
        for (final s in content.sections)
          for (final m in s.modules) ...m.lessonIds,
      ];
      final hits = index
          .search('pilgrim', limit: 1000)
          .where((h) => h.kind == HitKind.lesson)
          .toList();
      expect(hits.length, greaterThan(5));
      for (final (i, h) in hits.indexed.skip(1)) {
        if (h.score != hits[i - 1].score) continue;
        expect(order.indexOf(h.id), greaterThan(order.indexOf(hits[i - 1].id)));
      }
    });

    test('previews keep Arabic, transliteration and English apart', () async {
      final content = ContentRepository();
      await content.load();
      final index = SearchIndex(content);
      await index.load();
      final arabic = RegExp(r'\p{Script=Arabic}', unicode: true);
      final latin = RegExp(r'\p{Script=Latin}', unicode: true);
      var phrases = 0;
      // The search folds spelling itself, so each folded query is asked once.
      final queries = {
        for (final t in content.terms.values)
          for (final q in [
            t.arabic,
            t.transliteration,
            ...t.translation.split(' '),
          ])
            fold(q),
      };
      for (final query in queries) {
        for (final hit in index.search(query)) {
          if (hit.snippet.length > 1) phrases++;
          for (final line in hit.snippet) {
            expect(
              arabic.hasMatch(line) && latin.hasMatch(line),
              isFalse,
              reason: '$query in ${hit.id}: $line',
            );
          }
        }
      }
      expect(phrases, greaterThan(20));

      // The case that was reported: the match is in the English of a phrase.
      final hajj = index
          .search('pilgrim')
          .firstWhere((h) => h.id == 'fiqh.hajj.1');
      expect(hajj.snippet, hasLength(3));
      expect(arabic.hasMatch(hajj.snippet[0]), isTrue);
      expect(hajj.snippet[2].toLowerCase(), contains('pilgrim'));
    });
  });

  group('progress map', () {
    test('question ids name their lesson', () {
      expect(lessonOfQuestion('q:fiqh.purity.1:sleep'), 'fiqh.purity.1');
      expect(lessonOfQuestion('p:fiqh.purity.1:4'), 'fiqh.purity.1');
      expect(lessonOfQuestion('odd'), isNull);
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
