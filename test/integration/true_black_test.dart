import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/screens/section_screen.dart';

import '../support/app_driver.dart';

const _black = Color(0xFF000000);

/// The colour behind the page that is on top.
Color? _page(WidgetTester tester) {
  final scaffold = find.byType(Scaffold).last;
  return tester.widget<Scaffold>(scaffold).backgroundColor ??
      Theme.of(tester.element(scaffold)).scaffoldBackgroundColor;
}

void main() {
  testWidgets('true black turns dark pages black and leaves light mode alone', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Reading'));
    final prefs = ReadingScope.of(tester.element(find.text('Preview')));
    final toggle = find.widgetWithText(
      SwitchListTile,
      'True black in dark mode',
    );
    Future<void> show(Finder f) =>
        tester.scrollUntilVisible(f, 200, scrollable: _list);

    await show(toggle);
    await tapAndWait(tester, find.text('Dark'));
    expect(_page(tester), isNot(_black));

    await tapAndWait(tester, toggle);
    expect(prefs.trueBlack, isTrue);
    expect(_page(tester), _black);

    // In light mode the switch has nothing to change, so it is greyed out.
    await tapAndWait(tester, find.text('Light'));
    expect(_page(tester), isNot(_black));
    expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);

    // A subject's own pages turn black too, and so does the tab bar.
    await tapAndWait(tester, find.text('Dark'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    final bar = tester.element(find.byType(NavigationBar));
    expect(Theme.of(bar).colorScheme.surfaceContainer, _black);
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Foundations'));
    expect(find.byType(SectionScreen), findsOneWidget);
    expect(_page(tester), _black);
  });
}

final _list = find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .last;
