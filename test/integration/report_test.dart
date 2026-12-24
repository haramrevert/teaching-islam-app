import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/report/problem_report.dart';
import 'package:teaching_islam/features/report/report_screen.dart';
import 'package:teaching_islam/features/report/report_service.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/about_screen.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/settings_screen.dart';
import 'package:teaching_islam/state/track.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  late List<ProblemReport> arrived;
  late bool online;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    arrived = [];
    online = true;
    reportService = ReportService(
      url: 'https://reports.example/',
      send: (_, r) async {
        if (!online) throw const SocketException('no internet');
        arrived.add(ProblemReport.fromJson(r));
        return (status: 201, number: 12);
      },
      ask: (_) async => (status: 200, state: 'solved'),
    );
  });
  tearDown(() => reportService = ReportService());

  Future<void> open(WidgetTester tester, Widget screen) async {
    // Tall enough to show whole screens.
    tester.view.physicalSize = const Size(1200, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TrackScope(
        track: Track()
          ..muslim = 'no'
          ..madhab = 'hanafi',
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => screen)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('from Settings: choose, write, send, thank-you', (tester) async {
    await open(tester, const SettingsScreen());
    await tester.tap(find.text('Report a problem'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(arrived, isEmpty, reason: 'nothing chosen or written yet');

    await tester.tap(find.text(ProblemKind.broken.label));
    await tester.enterText(find.byType(TextField), ' Search finds nothing. ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(find.text('Sent. Thank you!'), findsOneWidget);
    expect(arrived.single.text, 'Search finds nothing.');
    expect(arrived.single.kind, ProblemKind.broken);
    expect(arrived.single.lessonId, isNull);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('App version'), findsOneWidget);
  });

  testWidgets('from a lesson: names it, unless switched off', (tester) async {
    const screen = ReportScreen(
      lessonId: 'fiqh.purity.1',
      lessonTitle: 'Wudu across the schools',
    );
    await open(tester, screen);
    expect(find.textContaining('Lesson: Wudu across'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.enterText(find.byType(TextField), 'A word is misspelled.');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lesson: Wudu across'), findsNothing);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(arrived.single.lessonId, isNull);
    expect(arrived.single.kind, ProblemKind.content);
  });

  testWidgets('no text is longer than the receiver takes, marks included', (
    tester,
  ) async {
    await open(tester, const ReportScreen());
    await tester.tap(find.text(ProblemKind.other.label));
    // Two marks per letter: 1200 visible letters, 3600 characters to the receiver.
    await tester.enterText(find.byType(TextField), 'بَّ' * 1200);
    await tester.pumpAndSettle();
    expect(find.text('1998/$maxReportLength'), findsOneWidget);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(arrived.single.text, 'بَّ' * 666, reason: 'cut between letters');
  });

  testWidgets('without internet it says the report is saved', (tester) async {
    online = false;
    await open(
      tester,
      const ReportScreen(lessonId: 'fiqh.purity.1', lessonTitle: 'Wudu'),
    );
    await tester.enterText(find.byType(TextField), 'A word is misspelled.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Saved, but not sent yet'), findsOneWidget);
    online = true;
    await reportService.sendWaiting();
    expect(arrived.single.lessonId, 'fiqh.purity.1');
  });

  testWidgets('a solved report is announced when the app opens', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await reportService.submit(
      const ProblemReport(
        id: '0123456789abcdef',
        kind: ProblemKind.broken,
        text: 'Search finds nothing',
        appVersion: '0.1.0',
      ),
    );
    unawaited(syncReports(tester.element(find.byType(Scaffold))));
    await tester.pumpAndSettle();
    expect(find.text('Answer to your report'), findsOneWidget);
    expect(find.textContaining('solved. The newest version'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Answer to your report'), findsNothing);
  });

  testWidgets('a written lesson has the button, an unwritten one does not', (
    tester,
  ) async {
    final content = ContentRepository();
    await tester.runAsync(content.load);
    // Every lesson of the app may be written, so the unwritten one is made here.
    final written = content.lessonNow('fiqh.purity.1');
    final unwritten = Lesson.fromJson({
      'id': written.id,
      'section': written.section,
      'module': written.module,
      'order': written.order,
      'stage': written.stage,
      'title': written.title,
      'summary': 'Test',
      'review': {'status': 'placeholder'},
      'blocks': [
        {'type': 'text', 'markdown': 'This lesson has not been written yet.'},
      ],
    });
    for (final (lesson, count) in [(written, 1), (unwritten, 0)]) {
      expect(lesson.isPlaceholder, count == 0);
      await open(
        tester,
        ContentScope(
          content: content,
          child: LessonScreen(
            section: content.sectionOfLesson(lesson.id),
            lesson: lesson,
          ),
        ),
      );
      final button = find.text('Report a problem with this lesson');
      if (count == 1) {
        await tester.scrollUntilVisible(
          button,
          800,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.textContaining('Lesson: ${lesson.title}'), findsOneWidget);
      } else {
        expect(button, findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('going back asks before losing the text', (tester) async {
    await open(tester, const ReportScreen());
    await tester.enterText(find.byType(TextField), 'Half a sentence');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep writing'));
    await tester.pumpAndSettle();
    expect(find.text('Half a sentence'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportScreen), findsNothing);
  });

  testWidgets('the button is hidden until reports have somewhere to go', (
    tester,
  ) async {
    reportService = ReportService();
    await open(tester, const SettingsScreen());
    expect(find.text('Report a problem'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await open(tester, const AboutScreen());
    expect(find.text('Report a problem'), findsNothing);
    expect(find.textContaining('is being prepared'), findsOneWidget);
    // Only the source code download may lead to the project's site.
    final links = tester.widgetList<OpenPageLink>(find.byType(OpenPageLink));
    expect(
      links.where((l) => l.url.contains('github.com')).map((l) => l.label),
      ['Download the source code'],
    );
  });

  testWidgets('no screen here mentions GitHub', (tester) async {
    for (final screen in const [
      SettingsScreen(),
      AboutScreen(),
      ReportScreen(),
    ]) {
      await open(tester, screen);
      expect(
        find.textContaining(RegExp('github', caseSensitive: false)),
        findsNothing,
        reason: '$screen',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
