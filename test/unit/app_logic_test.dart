import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/state/choices.dart';
import 'package:teaching_islam/state/roadmap_logic.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('content', () {
    test('every lesson listed in sections.json exists and parses', () async {
      final repo = ContentRepository();
      await repo.load();
      expect(repo.sections, hasLength(15));
      for (final s in repo.sections) {
        for (final m in s.modules) {
          for (final id in m.lessonIds) {
            final lesson = await repo.lesson(id);
            expect(lesson.id, id);
            expect(lesson.section, s.id);
            expect(lesson.module, m.id);
            expect(lesson.blocks, isNotEmpty);
          }
        }
      }
    });

    test('no lesson file is left out of sections.json', () {
      final listed = <String>{};
      final raw = jsonDecode(
        File('assets/content/sections.json').readAsStringSync(),
      ) as Map;
      for (final s in raw['sections'] as List) {
        for (final m in (s as Map)['modules'] as List) {
          listed.addAll(((m as Map)['lessons'] as List).cast<String>());
        }
      }
      final files = Directory('assets/content/lessons')
          .listSync()
          .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
          .toSet();
      expect(files.difference(listed), isEmpty);
    });

    test('arabic phrases always have all three lines', () {
      for (final f in Directory(
        'assets/content/lessons',
      ).listSync().whereType<File>()) {
        final lesson = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final b
            in (lesson['blocks'] as List).cast<Map<String, dynamic>>()) {
          final phrase = (b['phrase'] ?? b['text']) as Object?;
          if (phrase is Map) {
            for (final key in ['arabic', 'transliteration', 'translation']) {
              expect(
                phrase[key],
                isA<String>(),
                reason: '${f.path} is missing $key',
              );
            }
          }
        }
      }
    });
    test(
      'every quote has a translation and every book citation a known book',
      () {
        final books = {
          for (final b
              in (jsonDecode(
                    File('assets/content/books.json').readAsStringSync(),
                  ) as Map<String, dynamic>)['books']
                  as List)
            (b as Map<String, dynamic>)['id'] as String,
        };
        void check(Object? node, String path) {
          if (node is Map) {
            if (node['kind'] == 'book') {
              expect(
                books,
                contains(node['book']),
                reason: '$path cites unknown book ${node['book']}',
              );
            }
            if (node['quote'] is String &&
                RegExp(r'[\u0600-\u06FF]').hasMatch(node['quote'] as String)) {
              expect(
                node['quoteTranslation'],
                isA<String>(),
                reason: '$path has a quote with no translation',
              );
            }
            for (final v in node.values) {
              check(v, path);
            }
          } else if (node is List) {
            for (final v in node) {
              check(v, path);
            }
          }
        }

        for (final f in Directory(
          'assets/content/lessons',
        ).listSync().whereType<File>()) {
          check(jsonDecode(f.readAsStringSync()), f.path);
        }
      },
    );
  });

  group('track', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('a Shia branch sets its school of law and theology', () {
      final t = Track()..setBranch('twelver');
      expect(t.madhab, 'jafari');
      expect(t.aqeedah, 'twelver');
      expect(t.family, 'shia');
    });

    test('positions from the learner\'s own school rank first', () {
      final t = Track()
        ..setFamily('sunni')
        ..madhab = 'shafii';
      expect(
        t.matchScore(const Group(tradition: 'sunni', madhab: 'shafii')),
        greaterThan(
          t.matchScore(const Group(tradition: 'sunni', madhab: 'hanafi')),
        ),
      );
    });

    test('track-only blocks are hidden from other paths', () {
      final t = Track()..setFamily('sunni');
      expect(t.canSee(const [Group(tradition: 'twelver')]), isFalse);
      t.setFamily('other');
      expect(t.canSee(const [Group(tradition: 'twelver')]), isTrue);
    });

    test('profile survives a restart', () async {
      final t = Track()
        ..muslim = 'yes'
        ..setFamily('sunni')
        ..aqeedah = 'mutazili'
        ..madhab = 'hanafi'
        ..rulingsView = 'mine';
      await t.toggleDone('foundations.core-beliefs.1');
      final again = Track();
      await again.load();
      expect(again.aqeedah, 'mutazili');
      expect(again.onlyMine, isTrue);
      expect(again.done, contains('foundations.core-beliefs.1'));
    });
  });

  group('roadmap', () {
    late ContentRepository repo;
    setUpAll(() async {
      repo = ContentRepository();
      await repo.load();
    });

    test('every roadmap lesson and choice exists', () {
      for (final stage in repo.roadmap) {
        for (final step in stage.steps) {
          if (step.lessonId != null) {
            expect(() => repo.lessonNow(step.lessonId!), returnsNormally);
          }
          if (step.choice != null) {
            expect(choices.containsKey(step.choice), isTrue);
          }
        }
      }
    });

    test('a newcomer starts at the first lesson, later stages wait on the Sunni/Shia choice', () {
      final t = Track()..muslim = 'no';
      final views = buildRoadmap(repo.roadmap, t);
      expect(nextStep(views, t)!.lessonId, 'foundations.core-beliefs.1');
      expect(
        views.firstWhere((v) => v.stage.id == 'sources').status,
        StageStatus.locked,
      );
      expect(views.any((v) => v.stage.id == 'shia-branch'), isFalse);
    });

    test('someone who knows the basics and is Hanafi Maturidi skips ahead', () {
      final t = Track()
        ..muslim = 'yes'
        ..knowledge = 'basics'
        ..setFamily('sunni')
        ..aqeedah = 'maturidi'
        ..madhab = 'hanafi';
      final views = buildRoadmap(repo.roadmap, t);
      expect(views.first.status, StageStatus.optional);
      expect(nextStep(views, t)!.lessonId, 'foundations.choosing-tradition.1');
      final steps = views.expand((v) => v.steps).toList();
      expect(
        steps.where((s) => s.choice == 'aqeedah' || s.choice == 'madhab'),
        hasLength(2),
      );
      expect(
        steps.any((s) => s.lessonId == 'aqeedah.schools.4'),
        isTrue,
        reason: 'Mu\'tazili lesson on Sunni path',
      );
    });

    test('a learner who keeps comparing sees every school lesson but no school choices', () {
      final t = Track()
        ..muslim = 'no'
        ..setFamily('other');
      final steps = buildRoadmap(
        repo.roadmap,
        t,
      ).expand((v) => v.steps).toList();
      for (final id in [
        'aqeedah.schools.1',
        'aqeedah.schools.5',
        'fiqh.madhabs.1',
        'fiqh.madhabs.6',
        'hadith-collections.sunni.1',
        'hadith-collections.shia.1',
        'sects.shia-branches.1',
      ]) {
        expect(steps.any((s) => s.lessonId == id), isTrue, reason: id);
      }
      final made = steps.map((s) => s.choice).whereType<String>().toSet();
      expect(
        made.intersection({'madhab', 'aqeedah', 'branch', 'sufism'}),
        isEmpty,
      );
      final ids = steps.map((s) => s.lessonId).whereType<String>().toList();
      expect(
        ids.indexOf('aqeedah.schools.1'),
        lessThan(ids.indexOf('aqeedah.schools.5')),
        reason: 'Sunni first, then Shia',
      );
    });

    test('every lesson has its prerequisites, and My path never runs ahead of them', () {
      final ids = [
        for (final s in repo.sections)
          for (final m in s.modules) ...m.lessonIds,
      ];
      for (final id in ids) {
        expect(repo.prerequisites.containsKey(id), isTrue, reason: id);
      }
      expect(repo.prerequisitesOf('fiqh.prayer.1'), contains('fiqh.purity.1'));
      expect(repo.leadsTo('fiqh.purity.1'), contains('fiqh.prayer.1'));
      final path = [
        for (final st in repo.roadmap)
          for (final s in st.steps)
            if (s.lessonId != null) s.lessonId!,
      ];
      for (final (i, id) in path.indexed) {
        for (final p in repo.prerequisitesOf(id)) {
          final at = path.indexOf(p);
          if (at >= 0) expect(at, lessThan(i), reason: '$id builds on $p');
        }
      }
    });

    test('the story comes before the Sunni/Shia choice, and Next skips unwritten lessons', () {
      final ids = repo.roadmap.map((s) => s.id).toList();
      expect(ids.indexOf('story'), lessThan(ids.indexOf('sunni-shia')));
      final t = Track()..muslim = 'no';
      for (final id in [
        'foundations.core-beliefs.1',
        'foundations.core-beliefs.2',
        'foundations.core-beliefs.3',
        'foundations.vocabulary.1',
        'foundations.map.1',
        'foundations.map.2',
      ]) {
        t.done.add(id);
      }
      final views = buildRoadmap(repo.roadmap, t);
      final next = nextStep(
        views,
        t,
        ready: (id) => !repo.lessonNow(id).isPlaceholder,
      )!;
      expect(repo.lessonNow(next.lessonId!).isPlaceholder, isFalse);
    });

    test('for a Twelver, "only my school" keeps the rows tagged Twelver', () {
      final t = Track()..setBranch('twelver');
      expect(
        t.matchScore(const Group(tradition: 'twelver')),
        greaterThanOrEqualTo(2),
      );
      expect(t.matchScore(const Group(tradition: 'sunni')), 0);
      final s = Track()..setFamily('sunni');
      expect(s.matchScore(const Group(tradition: 'sunni')), 1);
    });

    test('a Twelver gets no Sunni school choices, but the marja\' lesson', () {
      final t = Track()
        ..muslim = 'yes'
        ..setBranch('twelver');
      final steps = buildRoadmap(
        repo.roadmap,
        t,
      ).expand((v) => v.steps).toList();
      expect(steps.any((s) => s.choice == 'madhab'), isFalse);
      expect(steps.any((s) => s.lessonId == 'fiqh.madhabs.9'), isTrue);
      expect(steps.any((s) => s.lessonId == 'fiqh.madhabs.1'), isFalse);
    });
  });

  test(
    'every word record has an Arabic, transliteration and English form',
    () async {
      // Words a lesson lists without a record fall back to a readable name; tool/check_content.py
      // lists them as warnings so they can be added.
      final repo = ContentRepository();
      await repo.load();
      expect(repo.terms, isNotEmpty);
      for (final t in repo.terms.values) {
        expect(
          RegExp(r'[\u0600-\u06FF]').hasMatch(t.arabic),
          isTrue,
          reason: t.id,
        );
        expect(t.transliteration, isNotEmpty, reason: t.id);
        expect(t.translation, isNotEmpty, reason: t.id);
      }
    },
  );

  test('ids are turned into readable names', () {
    expect(displayName('al-bukhari'), 'al-Bukhari');
    expect(displayName('ibn-kathir'), 'Ibn Kathir');
    expect(displayName('abd-al-rahman'), 'Abd al-Rahman');
  });

  test('section text colours reach 4.5:1 contrast on their tints', () async {
    final repo = ContentRepository();
    await repo.load();
    for (final s in repo.sections) {
      for (final bg in [
        s.tint,
        Color.alphaBlend(s.color.withValues(alpha: 0.14), Colors.white),
      ]) {
        final la = s.ink.computeLuminance(), lb = bg.computeLuminance();
        final ratio =
            (la > lb ? la + 0.05 : lb + 0.05) /
            (la > lb ? lb + 0.05 : la + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: s.id);
      }
    }
  });

  test('a malformed lesson file is shown as a stand-in instead of stopping the app', () async {
    final repo = ContentRepository(
      bundle: _BrokenLessonBundle('fiqh.purity.1'),
    );
    await repo.load();
    final lesson = repo.lessonNow('fiqh.purity.1');
    expect(lesson.status, 'broken');
    expect(lesson.section, 'fiqh');
    expect(lesson.module, 'purity');
    expect(repo.brokenLessons.keys, ['fiqh.purity.1']);
    expect(repo.lessonNow('fiqh.prayer.1').status, isNot('broken'));
  });
}

/// The real assets, except that one lesson file is cut off half way.
class _BrokenLessonBundle extends CachingAssetBundle {
  _BrokenLessonBundle(this.brokenId);

  final String brokenId;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final text = await rootBundle.loadString(key, cache: cache);
    return key.endsWith('/$brokenId.json')
        ? text.substring(0, text.length ~/ 2)
        : text;
  }
}
