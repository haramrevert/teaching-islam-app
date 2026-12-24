import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/cards/deck_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/experiments/answer_store.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';

import '../support/app_driver.dart';

void main() {
  testWidgets('a tester tries a sound, rates it, and finds the answer again', (
    tester,
  ) async {
    final calls = <Map<Object?, Object?>>[];
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('org.teachingislam/feedback');
    messenger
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
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
    expect(find.text('Copy my answers'), findsNothing);

    const question = 'Which sound feels like a reward?';
    await tapAndWait(tester, find.text(question));
    // Trying works although sounds are off in Settings.
    await tapAndWait(tester, find.text('Topic passed').first);
    expect(calls.single['sound'], startsWith('assets/sounds/pen/topic_passed'));

    await tapAndWait(tester, find.byKey(const ValueKey('pen-4')));
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndWait(tester, save);
    expect((await AnswerStore.load())['reward-sounds']!.ratings, {'pen': 4});
    expect(find.textContaining('Answered.'), findsOneWidget);

    await tapAndWait(tester, find.text('Copy my answers'));
    expect(copied, contains('- Pen and paper: 4'));

    await tapAndWait(tester, find.text(question));
    final chip = tester.widget<ChoiceChip>(find.byKey(const ValueKey('pen-4')));
    expect(chip.selected, isTrue);

    // Leaving with a change asks first, and not saving keeps the earlier answer.
    await tapAndWait(tester, find.byKey(const ValueKey('pen-2')));
    await tapAndWait(tester, find.byTooltip('Back'));
    expect(find.text('Save your answer?'), findsOneWidget);
    await tapAndWait(tester, find.text("Don't save"));
    expect((await AnswerStore.load())['reward-sounds']!.ratings, {'pen': 4});

    // The last rating can be taken back.
    await tapAndWait(tester, find.text(question));
    await tapAndWait(tester, find.byKey(const ValueKey('pen-4')));
    await tapAndWait(tester, find.byTooltip('Back'));
    await tapAndWait(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );
    expect(await AnswerStore.load(), isEmpty);
    expect(find.textContaining('Answered.'), findsNothing);
  });

  testWidgets('a tester opens the same lesson as a page and as cards', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    final entry = find.text('Feedback on new options');
    await tester.scrollUntilVisible(entry, 200);
    await tapAndWait(tester, entry);
    await tapAndWait(tester, find.text('How do you like to learn a lesson?'));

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
