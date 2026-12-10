import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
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
      final raw = jsonDecode(File('assets/content/sections.json').readAsStringSync()) as Map;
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
      for (final f in Directory('assets/content/lessons').listSync().whereType<File>()) {
        final lesson = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final b in (lesson['blocks'] as List).cast<Map<String, dynamic>>()) {
          final phrase = (b['phrase'] ?? b['text']) as Object?;
          if (phrase is Map) {
            for (final key in ['arabic', 'transliteration', 'translation']) {
              expect(phrase[key], isA<String>(), reason: '${f.path} is missing $key');
            }
          }
        }
      }
    });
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
      expect(t.matchScore(const Group(tradition: 'sunni', madhab: 'shafii')),
          greaterThan(t.matchScore(const Group(tradition: 'sunni', madhab: 'hanafi'))));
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
          if (step.lessonId != null) expect(() => repo.lessonNow(step.lessonId!), returnsNormally);
          if (step.choice != null) expect(choices.containsKey(step.choice), isTrue);
        }
      }
    });

    test('a newcomer starts at the first lesson, later stages wait on the Sunni/Shia choice', () {
      final t = Track()..muslim = 'no';
      final views = buildRoadmap(repo.roadmap, t);
      expect(nextStep(views, t)!.lessonId, 'foundations.core-beliefs.1');
      expect(views.firstWhere((v) => v.stage.id == 'sources').status, StageStatus.locked);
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
      expect(steps.where((s) => s.choice == 'aqeedah' || s.choice == 'madhab'), hasLength(2));
      expect(steps.any((s) => s.lessonId == 'aqeedah.schools.4'), isTrue, reason: 'Mu\'tazili lesson on Sunni path');
    });

    test('a Twelver gets no Sunni school choices, but the marja\' lesson', () {
      final t = Track()
        ..muslim = 'yes'
        ..setBranch('twelver');
      final steps = buildRoadmap(repo.roadmap, t).expand((v) => v.steps).toList();
      expect(steps.any((s) => s.choice == 'madhab'), isFalse);
      expect(steps.any((s) => s.lessonId == 'fiqh.madhabs.9'), isTrue);
      expect(steps.any((s) => s.lessonId == 'fiqh.madhabs.1'), isFalse);
    });
  });

  testWidgets('first launch asks questions, then shows the path and Explore', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    final track = Track();
    await tester.runAsync(() async {
      await content.load();
      await track.load();
    });
    await tester.pumpWidget(TeachingIslamApp(content: content, track: track));
    expect(find.text('Are you Muslim?'), findsOneWidget);

    await tester.tap(find.text('No'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Little or nothing'));
    await tester.pump();
    await tester.tap(find.text('Start my path'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Continue with'), findsOneWidget);
    expect(find.text('The shahada: the declaration of faith'), findsWidgets);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Foundations'), findsOneWidget);
  });

  testWidgets('"only my school" hides other madhabs until asked', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final track = Track()
      ..muslim = 'yes'
      ..setFamily('sunni')
      ..madhab = 'shafii'
      ..rulingsView = 'mine';
    final lesson = Lesson.fromJson({
      'id': 'x', 'section': 'fiqh', 'module': 'purity', 'order': 1, 'stage': 'specialist',
      'title': 'Test', 'summary': 'Test', 'review': {'status': 'draft'},
      'blocks': [
        {
          'type': 'positions',
          'question': 'Does touching break wudu?',
          'positions': [
            {'heldBy': [{'madhab': 'hanafi'}], 'position': 'Hanafi view', 'evidence': []},
            {'heldBy': [{'madhab': 'shafii'}], 'position': 'Shafii view', 'evidence': []},
          ],
        },
      ],
    });
    await tester.pumpWidget(ContentScope(
      content: content,
      child: TrackScope(
        track: track,
        child: MaterialApp(home: LessonScreen(section: content.section('fiqh'), lesson: lesson)),
      ),
    ));
    expect(find.text('Shafii view'), findsOneWidget);
    expect(find.text('Hanafi view'), findsNothing);
    await tester.tap(find.text('Show other views (1)'));
    await tester.pump();
    expect(find.text('Hanafi view'), findsOneWidget);
  });
}
