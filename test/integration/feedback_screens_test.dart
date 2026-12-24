import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

void main() {
  const channel = MethodChannel('org.teachingislam/feedback');

  testWidgets('sounds and vibrations: off at first, then picked and tried', (
    tester,
  ) async {
    final calls = <Map<Object?, Object?>>[];
    var answer = 'played';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.arguments as Map<Object?, Object?>);
      return answer;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tapAndWait(tester, find.byTooltip('Settings'));
    await tapAndWait(tester, find.text('Sounds and vibrations'));
    for (final s in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(s.value, isFalse);
    }
    expect(find.text('Water'), findsNothing);

    await tapAndWait(tester, find.text('Sounds'));
    await tapAndWait(tester, find.text('Water'));
    expect(calls.last['sound'], startsWith('assets/sounds/water/'));
    expect(calls.last.containsKey('beats'), isFalse);

    await tapAndWait(tester, find.text('Vibrations'));
    await tapAndWait(tester, find.text('Heartbeat'));
    expect(calls.last.containsKey('sound'), isFalse);

    answer = 'phoneSilent';
    await tester.scrollUntilVisible(find.text('A new level'), 200);
    await tapAndWait(tester, find.text('A new level'));
    expect(calls.last['sound'], contains('water/level_gained'));
    expect(calls.last['beats'], isNotEmpty);
    expect(find.textContaining('on silent'), findsOneWidget);
  });
}
