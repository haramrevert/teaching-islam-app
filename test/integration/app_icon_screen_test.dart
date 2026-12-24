import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/icons/app_icon_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/theme/app_colors.dart';

import '../support/app_driver.dart';

/// Choosing an icon; Android's side is played by a stand-in.
void main() {
  const channel = MethodChannel('org.teachingislam/icon');
  late String current;
  late bool works;
  late bool staysOpen;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    current = 'MainActivity';
    works = true;
    staysOpen = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'current') return current;
          if (!works) throw PlatformException(code: 'not-switched');
          final args = call.arguments as Map<Object?, Object?>;
          current = args['entry']! as String;
          return staysOpen;
        });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Future<void> open(WidgetTester tester, {int? branchTests}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(AppColors.light),
        home: AppIconScreen(key: UniqueKey(), branchTests: branchTests),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inUse(String name) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Column)).first,
    matching: find.text('In use'),
  );

  testWidgets('Settings leads to the icons, and tapping one switches to it', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('App icon'), 100);
    await tapAndWait(tester, find.text('App icon'));
    expect(inUse('Night blue'), findsOneWidget);

    await tapAndWait(tester, find.text('Woven star'));
    expect(current, 'woven_star');
    expect(inUse('Woven star'), findsOneWidget);
    expect(find.text('In use'), findsOneWidget);
    expect(find.textContaining('Icon changed'), findsOneWidget);
  });

  testWidgets('icons to be earned stay out of sight without branch tests', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Lamp'), findsNothing);
    expect(find.textContaining('chapter test'), findsNothing);
  });

  testWidgets('a locked icon says how to earn it, and opens once earned', (
    tester,
  ) async {
    await open(tester, branchTests: 1);
    expect(find.text('Pass 3 chapter tests'), findsOneWidget);
    await tapAndWait(tester, find.text('Gold'));
    expect(current, 'MainActivity');
    expect(find.textContaining('To earn this icon'), findsOneWidget);
    await tapAndWait(tester, find.text('Lamp'));
    expect(current, 'lamp');

    await open(tester, branchTests: 3);
    await tapAndWait(tester, find.text('Gold'));
    expect(current, 'golden_star_book');
  });

  testWidgets('says so when the phone refuses, and keeps the old icon', (
    tester,
  ) async {
    works = false;
    await open(tester);
    await tapAndWait(tester, find.text('Arch'));
    expect(find.textContaining('could not be changed'), findsOneWidget);
    expect(inUse('Night blue'), findsOneWidget);
  });

  testWidgets('warns when an old Android is about to close the app', (
    tester,
  ) async {
    staysOpen = false;
    await open(tester);
    await tapAndWait(tester, find.text('Arch'));
    expect(current, 'arch');
    expect(find.textContaining('now closes the app'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester, branchTests: 0);
    expect(tester.takeException(), isNull);
  });
}
