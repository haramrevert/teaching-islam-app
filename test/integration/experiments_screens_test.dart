import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/experiments/answer_store.dart';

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
  });
}
