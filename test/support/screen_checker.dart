import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/theme/app_look.dart';
import 'package:teaching_islam/widgets/blocks.dart';

import 'app_driver.dart';
import 'readable.dart';

/// Another look than the usual one, for a run by hand after changing a look:
/// `flutter test --dart-define=LOOK=desert test/integration/every_screen_test.dart`.
final _look = AppLook.byId(const String.fromEnvironment('LOOK'));

/// The modes every screen has to work in: name, theme, and whether dark is true black.
const screenModes = [
  ('light', ThemeMode.light, false),
  ('soft dark', ThemeMode.dark, false),
  ('true black', ThemeMode.dark, true),
];

/// Opens screens on a small phone with the largest text and collects what is wrong with
/// them: layout errors (text that does not fit shows up as one), text too pale to read, words
/// split over two lines, cut-off titles, Arabic and English on one line, other languages
/// shown as Arabic, and pages that are not black in true black mode.
class ScreenChecker {
  ScreenChecker._(this.tester, this.app, this.navigator, this._black);

  static Future<ScreenChecker> start(
    WidgetTester tester, {
    required ThemeMode mode,
    required bool black,
  }) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    // As narrow as a small phone, and long enough to lay out a whole lesson at once.
    tester.view.physicalSize = const Size(320, 6000);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'yes'
        ..setFamily('sunni')
        ..aqeedah = 'maturidi'
        ..madhab = 'hanafi'
        ..done.add('fiqh.purity.1'),
      reading: (r) => r
        ..textScale = 1.5
        ..spacing = 2
        ..arabicScale = 1.6
        ..look = _look
        ..themeMode = mode
        ..oledScreen = black,
    );
    expect(find.byType(AppShell), findsOneWidget);
    return ScreenChecker._(
      tester,
      app,
      tester.state<NavigatorState>(find.byType(Navigator).first),
      black,
    );
  }

  final WidgetTester tester;
  final RunningApp app;
  final NavigatorState navigator;
  final bool _black;
  final List<String> problems = [];

  void check(String name) {
    final error = tester.takeException();
    if (error != null) {
      problems.add('$name: ${error.toString().split('\n').first}');
    }
    for (final text in [...paleTexts(tester), ...brokenTexts(tester)]) {
      problems.add('$name: $text');
    }
    // A page left in the soft dark would glow on an OLED screen.
    if (_black) {
      for (final page in tester.elementList(find.byType(Scaffold))) {
        final colour =
            (page.widget as Scaffold).backgroundColor ??
            Theme.of(page).scaffoldBackgroundColor;
        if (colour != const Color(0xFF000000)) {
          problems.add('$name: the page is not black in true black mode');
        }
      }
    }
    for (final arabic in tester.widgetList<ArabicText>(
      find.byType(ArabicText),
    )) {
      if (!RegExp(r'\p{Script=Arabic}', unicode: true).hasMatch(arabic.text)) {
        problems.add('$name: "${arabic.text}" is shown as Arabic');
      }
    }
  }

  Future<void> open(
    String name,
    Widget screen, {
    Future<void> Function()? then,
  }) async {
    // Without a transition: this happens thousands of times.
    navigator.push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => screen,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();
    check(name);
    if (then != null) {
      await then();
      await tester.pumpAndSettle();
      check('$name, used');
    }
    navigator.pop();
    await tester.pumpAndSettle();
  }
}
