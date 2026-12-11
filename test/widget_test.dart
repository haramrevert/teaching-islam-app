import 'dart:convert';
import 'dart:io';
import 'dart:ui' show LocaleStringAttribute;

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/settings_screen.dart';
import 'package:teaching_islam/state/choices.dart';
import 'package:teaching_islam/state/roadmap_logic.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:teaching_islam/widgets/blocks.dart';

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

  testWidgets('first launch asks questions, then shows the path and Explore', (
    tester,
  ) async {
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
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with'), findsOneWidget);
    expect(find.text('The shahada: the declaration of faith'), findsWidgets);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Foundations'), findsOneWidget);
  });

  testWidgets('"only my school" hides other madhabs until asked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final track = Track()
      ..muslim = 'yes'
      ..setFamily('sunni')
      ..madhab = 'shafii'
      ..rulingsView = 'mine';
    final lesson = Lesson.fromJson({
      'id': 'x',
      'section': 'fiqh',
      'module': 'purity',
      'order': 1,
      'stage': 'specialist',
      'title': 'Test',
      'summary': 'Test',
      'review': {'status': 'draft'},
      'blocks': [
        {
          'type': 'positions',
          'question': 'Does touching break wudu?',
          'positions': [
            {
              'heldBy': [
                {'madhab': 'hanafi'},
              ],
              'position': 'Hanafi view',
              'evidence': [],
            },
            {
              'heldBy': [
                {'madhab': 'shafii'},
              ],
              'position': 'Shafii view',
              'evidence': [],
            },
          ],
        },
      ],
    });
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: TrackScope(
          track: track,
          child: MaterialApp(
            home: LessonScreen(
              section: content.section('fiqh'),
              lesson: lesson,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Shafii view'), findsOneWidget);
    expect(find.text('Hanafi view'), findsNothing);
    await tester.tap(find.text('Show other views (1)'));
    await tester.pump();
    expect(find.text('Hanafi view'), findsOneWidget);
  });

  testWidgets(
    'a view\'s source texts open with Arabic and English on separate lines',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final content = ContentRepository();
      await tester.runAsync(content.load);
      final track = Track()..muslim = 'yes';
      final lesson = await tester.runAsync(
        () => content.lesson('fiqh.purity.1'),
      );
      await tester.pumpWidget(
        ContentScope(
          content: content,
          child: TrackScope(
            track: track,
            child: MaterialApp(
              home: LessonScreen(
                section: content.section('fiqh'),
                lesson: lesson!,
              ),
            ),
          ),
        ),
      );
      final button = find.text('Read the texts (7)');
      await tester.scrollUntilVisible(
        button,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(find.textContaining('The things that break wudu'), findsNothing);
      await tester.tap(button);
      await tester.pump();
      expect(
        find.textContaining(
          'al-Marghinani (d. 593 AH), al-Hidaya fi Sharh Bidayat al-Mubtadi, 1/17',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('المعاني الناقضة للوضوء'), findsOneWidget);
      expect(find.textContaining('The things that break wudu'), findsOneWidget);
    },
  );

  testWidgets('a sourced lesson lists what is still being checked at the end', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lesson = await tester.runAsync(() => content.lesson('fiqh.purity.1'));
    expect(lesson!.openIssues, isNotEmpty);
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: TrackScope(
          track: Track()..muslim = 'yes',
          child: MaterialApp(
            home: LessonScreen(
              section: content.section('fiqh'),
              lesson: lesson,
            ),
          ),
        ),
      ),
    );
    final label = find.text(
      'Still being checked (${lesson.openIssues.length})',
    );
    await tester.scrollUntilVisible(
      label,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.text(lesson.openIssues.first), findsOneWidget);
  });

  testWidgets('a closed stage stays closed after scrolling it off screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'flutter.profile.v1': ['muslim=no', 'knowledge=new'],
    });
    final content = ContentRepository();
    final track = Track();
    await tester.runAsync(() async {
      await content.load();
      await track.load();
    });
    await tester.pumpWidget(TeachingIslamApp(content: content, track: track));
    await tester.pumpAndSettle();
    final stage = find.text('Starting out');
    expect(find.text('Core vocabulary').hitTestable(), findsNothing);
    final lessonTitle = find.text('The shahada: the declaration of faith');
    expect(
      lessonTitle,
      findsNWidgets(2),
    ); // the Continue card and the open stage
    await tester.tap(stage);
    await tester.pumpAndSettle();
    expect(lessonTitle, findsOneWidget);
    // Opening another stage must not change what the first one remembers.
    final list = find.byType(Scrollable).first;
    final other = find.text('Sunni and Shia');
    await tester.scrollUntilVisible(other, 100, scrollable: list);
    await tester.ensureVisible(other);
    await tester.pumpAndSettle();
    await tester.tap(other);
    await tester.pumpAndSettle();

    await tester.drag(list, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(
      stage,
      findsNothing,
      reason: 'the first stage card should be scrolled away and disposed',
    );
    await tester.drag(list, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(lessonTitle, findsOneWidget);
  });

  testWidgets(
    'Settings opens the About page, which says how lessons are written',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final track = Track()..muslim = 'no';
      await tester.pumpWidget(
        TrackScope(
          track: track,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.tap(find.text('About this app'));
      await tester.pumpAndSettle();
      expect(find.textContaining('does not assume'), findsOneWidget);
      expect(find.textContaining('quoted from its own books'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('GPL v3'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('GPL v3'), findsOneWidget);
    },
  );

  testWidgets('a quote with a page link shows "Open page"', (tester) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CitationView(
            content: content,
            citation: const {
              'kind': 'book',
              'book': 'sahih-bukhari',
              'quote': 'نص',
              'quoteTranslation': 'text',
              'url': 'https://shamela.ws/book/1/2',
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('Open page · shamela.ws'), findsOneWidget);
  });

  testWidgets('a myth box shows the claim, the correction and sources', (
    tester,
  ) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lesson = await tester.runAsync(() => content.lesson('fiqh.prayer.3'));
    final block = lesson!.blocks.firstWhere((b) => b['kind'] == 'myth');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LessonBlock(
              block: block,
              section: content.sections.first,
              track: Track(),
              content: content,
            ),
          ),
        ),
      ),
    );
    expect(find.text('You may have heard…'), findsOneWidget);
    expect(find.text('What the sources say'), findsOneWidget);
    expect(find.textContaining(block['claim'] as String), findsOneWidget);
    expect(find.textContaining('Open page · shamela.ws'), findsWidgets);
  });

  testWidgets('a hadith block links to its page', (tester) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lesson = await tester.runAsync(
      () => content.lesson('foundations.core-beliefs.1'),
    );
    final block = lesson!.blocks.firstWhere((b) => b['type'] == 'hadith');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LessonBlock(
              block: block,
              section: content.sections.first,
              track: Track(),
              content: content,
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('Open page · sunnah.com'), findsOneWidget);
    expect(
      find.textContaining('Collection accepted by').evaluate().length,
      lessThanOrEqualTo(1),
    );
  });

  testWidgets(
    'lesson text shows italics, bold and headings without markdown marks',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RichMarkdown(
              "## The Sunni list\n\nAl-Kulayni's *al-Kafi* and **the *Muqaddima* of Ibn Khaldun**.\n\n- one\n- two",
            ),
          ),
        ),
      );
      final all = tester
          .widgetList<RichText>(find.byType(RichText))
          .map((r) => r.text.toPlainText())
          .join('|');
      expect(all, contains('The Sunni list'));
      expect(
        all,
        contains("Al-Kulayni's al-Kafi and the Muqaddima of Ibn Khaldun."),
      );
      expect(all, isNot(contains('*')));
      expect(all, isNot(contains('#')));
      expect(all, contains('two'));
    },
  );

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

  testWidgets('a hadith block names its collection by title, not by id', (
    tester,
  ) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lesson = await tester.runAsync(
      () => content.lesson('foundations.core-beliefs.1'),
    );
    final block = lesson!.blocks.firstWhere((b) => b['type'] == 'hadith');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LessonBlock(
              block: block,
              section: content.sections.first,
              track: Track(),
              content: content,
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('sahih-bukhari'), findsNothing);
    expect(find.textContaining('al-Bukhari'), findsWidgets);
  });

  testWidgets('Arabic text is tagged as Arabic for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ArabicText('بسم الله'))),
    );
    final data = tester
        .getSemantics(find.byType(ArabicText))
        .getSemanticsData();
    expect(
      data.attributedLabel.attributes.whereType<LocaleStringAttribute>().map(
        (a) => a.locale.languageCode,
      ),
      contains('ar'),
    );
    handle.dispose();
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

  testWidgets(
    'the back button on a starting question goes to the previous question',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final content = ContentRepository();
      final track = Track();
      await tester.runAsync(() async {
        await content.load();
        await track.load();
      });
      await tester.pumpWidget(TeachingIslamApp(content: content, track: track));
      await tester.tap(find.text('No'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        find.text('How much do you already know about Islam?'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Are you Muslim?'), findsOneWidget);
    },
  );

  testWidgets(
    'a consistency note names the scholar and reports a stated reason instead of a flag',
    (tester) async {
      final content = ContentRepository();
      await tester.runAsync(content.load);
      Map<String, dynamic> part(String text) => {
        'text': text,
        'sources': [
          {
            'kind': 'book',
            'book': 'sahih-bukhari',
            'quote': 'نص',
            'quoteTranslation': 'text',
          },
        ],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LessonBlock(
                block: {
                  'type': 'consistencyNote',
                  'scholar': 'ibn-hazm',
                  'standard': part('Rejects analogy'),
                  'appliedTo': part('Hanafi rulings'),
                  'notAppliedTo': part('his own ruling'),
                  'statedException': part('he calls it a textual inference'),
                },
                section: content.sections.first,
                track: Track(),
                content: content,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Ibn Hazm'), findsOneWidget);
      expect(find.text('A difference with a stated reason'), findsOneWidget);
      expect(find.textContaining('textual inference'), findsOneWidget);
      expect(find.text('Read the texts (4)'), findsOneWidget);
    },
  );

  testWidgets('a lesson that is not written yet has no "Mark as done" button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    await tester.runAsync(content.load);
    final lesson = Lesson.fromJson({
      'id': 'fiqh.food.1',
      'section': 'fiqh',
      'module': 'food',
      'order': 1,
      'stage': 'specialist',
      'title': 'Halal and haram food',
      'summary': 'Test',
      'review': {'status': 'placeholder'},
      'blocks': [
        {'type': 'text', 'markdown': 'This lesson has not been written yet.'},
      ],
    });
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: TrackScope(
          track: Track()..muslim = 'yes',
          child: MaterialApp(
            home: LessonScreen(
              section: content.section('fiqh'),
              lesson: lesson,
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Mark as done'), findsNothing);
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
