import 'dart:ui' show LocaleStringAttribute;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/settings_screen.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:teaching_islam/widgets/blocks.dart';
import 'package:teaching_islam/widgets/lesson_words.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets('a lesson with many words shows six first, the rest on a tap', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t..muslim = 'yes');
    final content = ContentScope.of(tester.element(find.byType(AppShell)));
    Future<void> open(String id) async {
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => LessonScreen(
                section: content.sectionOfLesson(id),
                lesson: content.lessonNow(id),
              ),
            ),
          );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(LessonWords),
        600,
        scrollable: find
            .descendant(
              of: find.byType(LessonScreen).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    final chips = find.descendant(
      of: find.byType(LessonWords).last,
      matching: find.byType(ActionChip),
    );
    await open('fiqh.prayer.3');
    expect(chips, findsNWidgets(6));
    await tapAndWait(tester, find.text('5 more words'));
    expect(chips, findsNWidgets(11));
    await tapAndWait(tester, find.text('Show fewer words'));
    expect(chips, findsNWidgets(6));

    // Here the list is the lesson, so nothing is held back.
    await open('foundations.vocabulary.1');
    expect(chips, findsNWidgets(20));
    expect(find.text('Show fewer words'), findsNothing);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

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
      // The first view, the Hanafi one. The lesson may be given more texts later.
      final views =
          lesson.blocks.firstWhere((b) => b['positions'] != null)['positions']
              as List;
      final texts = (views.first as Map)['evidence'] as List;
      final button = find.text('Read the texts (${texts.length})');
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
    // Scrolled into view, the label can still sit at the edge, where a tap misses it.
    await tester.ensureVisible(label);
    await tester.pumpAndSettle();
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.text(lesson.openIssues.first), findsOneWidget);
  });

  testWidgets('a closed stage stays closed after scrolling it off screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 600);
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
    // Back to the very top, however long My path has grown.
    await tester.drag(list, const Offset(0, 100000));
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
      await tester.scrollUntilVisible(find.text('About this app'), 200);
      await tester.pumpAndSettle();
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
      final licences = find.text('Licences');
      await tester.scrollUntilVisible(
        licences,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Commissioner'), findsOneWidget);
      await tester.tap(licences);
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    },
  );

  testWidgets('Settings says what Android backs up and how to stop it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      TrackScope(
        track: Track()..muslim = 'no',
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    final backup = find.textContaining('your own Google account');
    await tester.scrollUntilVisible(
      backup,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(backup, findsOneWidget);
    expect(find.textContaining('turn backup off'), findsOneWidget);
  });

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
