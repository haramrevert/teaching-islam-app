import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/cards/deck_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/features/presentation/presentation_prefs.dart';
import 'package:teaching_islam/features/report/report_service.dart';

import '../support/app_driver.dart';

void main() {
  final arrived = <Map<String, dynamic>>[];
  var online = true;
  setUp(() {
    arrived.clear();
    online = true;
    reportService = ReportService(
      url: 'https://reports.example/',
      send: (url, r) async {
        if (!online) throw Exception('no internet');
        expect(url.path, '/feedback');
        arrived.add(r);
        return (status: 201, number: 1);
      },
    );
  });
  tearDown(() => reportService = ReportService());

  Future<void> openPage(WidgetTester tester) async {
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
  }

  Future<void> send(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Send');
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndWait(tester, button);
  }

  /// Taps [text] on the page, wherever it is in the list.
  Future<void> tapInList(WidgetTester tester, String text) async {
    final list = find.byType(Scrollable).first;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
    await tapAndWait(tester, find.text(text));
  }

  testWidgets('a tester tries a sound, rates it, and finds the answer again', (
    tester,
  ) async {
    final calls = <Map<Object?, Object?>>[];
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('org.teachingislam/feedback');
    // Answered at once, so that sending does not depend on how busy the computer is.
    const system = MethodChannel('org.teachingislam/updates');
    messenger
      ..setMockMethodCallHandler(
        system,
        (call) async => call.method == 'androidVersion' ? '16' : null,
      )
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call.arguments as Map<Object?, Object?>);
        return 'played';
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(channel, null)
        ..setMockMethodCallHandler(system, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await openPage(tester);
    expect(find.text('Copy my answers'), findsNothing);

    const question = 'Which sound feels like a reward?';
    await tapInList(tester, question);
    // Trying works although sounds are off in Settings.
    await tapAndWait(tester, find.text('Topic passed').first);
    expect(calls.single['sound'], startsWith('assets/sounds/pen/topic_passed'));

    await tapAndWait(tester, find.byKey(const ValueKey('pen-4')));
    await send(tester);
    expect(find.text('Sent. Thank you!'), findsOneWidget);
    expect(arrived.single['question'], 'reward-sounds');
    expect(arrived.single['answers'], {'pen': '4'});
    expect(arrived.single['system'], 'Android 16');
    expect(find.textContaining('Answered.'), findsOneWidget);

    await tapInList(tester, 'Copy my answers');
    expect(copied, contains('- Pen and paper: 4'));

    await tapInList(tester, question);
    final chip = tester.widget<ChoiceChip>(find.byKey(const ValueKey('pen-4')));
    expect(chip.selected, isTrue);

    // Leaving with a change asks first, and not sending keeps the earlier answer.
    await tapAndWait(tester, find.byKey(const ValueKey('pen-2')));
    await tapAndWait(tester, find.byTooltip('Back'));
    expect(find.text('Send your answer?'), findsOneWidget);
    await tapAndWait(tester, find.text("Don't send"));
    expect(arrived, hasLength(1));

    // Without internet the change is kept, and goes out later under the same number.
    online = false;
    await tapInList(tester, question);
    await tapAndWait(tester, find.byKey(const ValueKey('pen-2')));
    await send(tester);
    expect(find.textContaining('Saved. It goes out'), findsOneWidget);
    online = true;
    await tester.runAsync(reportService.sendWaiting);
    expect(arrived.last['answers'], {'pen': '2'});
    expect(arrived.last['id'], arrived.first['id']);
  });

  testWidgets('"No music" leaves out sounds like an instrument', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final prefs = PresentationScope.maybeOf(
      tester.element(find.byType(Scaffold).first),
    )!;
    await tester.runAsync(() => prefs.set(noMusic: true));
    await openPage(tester);
    await tapAndWait(tester, find.text('Which sound feels like a reward?'));
    await tester.scrollUntilVisible(
      find.byType(TextField),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // The list builds what is near the screen, so look for the last sounds offered.
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Wooden bars'), findsNothing);
    expect(find.text('Glass'), findsNothing);
  });

  testWidgets('a tester opens the same lesson as a page and as cards', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
    await tapInList(tester, 'How do you like to learn a lesson?');

    await tapAndWait(tester, find.text('Try it').first);
    final page = tester.widget<LessonScreen>(find.byType(LessonScreen));
    await tapAndWait(tester, find.byTooltip('Back'));

    await tapAndWait(tester, find.text('Try it').last);
    final deck = tester.widget<DeckScreen>(find.byType(DeckScreen));
    expect(deck.lesson.id, page.lesson.id);
    await tapAndWait(tester, find.byType(CloseButton));
    expect(find.text('Your opinion'), findsOneWidget);
  });

  testWidgets('a tester switches lessons to steps from the question', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
    final question = find.text('Whole lesson or in short steps?');
    await tester.scrollUntilVisible(question, 200);
    await tapAndWait(tester, question);
    // Lessons start whole, so only the other variant offers a switch.
    expect(find.text('This is how lessons are shown now.'), findsOneWidget);
    await tapAndWait(
      tester,
      find.bySemanticsLabel('Use this for lessons, In short steps'),
    );
    final p = await SharedPreferences.getInstance();
    expect(p.getBool('reading.lessonSteps'), isTrue);
    expect(
      find.textContaining('Lessons are now shown: In short steps'),
      findsOneWidget,
    );
  });
}
