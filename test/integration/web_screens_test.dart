import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/library/library.dart';
import 'package:teaching_islam/features/people/person_sheet.dart';
import 'package:teaching_islam/features/web/web_index.dart';
import 'package:teaching_islam/features/web/web_layout.dart';
import 'package:teaching_islam/features/web/web_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';

import '../support/app_driver.dart';

Future<void> _openFromMap(WidgetTester tester, {double text = 1}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await startApp(tester, profile: (t) => t.muslim = 'no');
  await tapAndWait(tester, find.text('Map'));
  await tapAndWait(tester, find.byTooltip('Connections'));
  expect(find.byType(WebScreen), findsOne);
}

void main() {
  testWidgets('connections: walk from a topic to a neighbour and back', (
    tester,
  ) async {
    await _openFromMap(tester);
    const start = 'The shahada: the declaration of faith';
    const pillars = 'The five pillars';
    expect(find.text('Open the lesson'), findsOne);
    // On the picture, and in the list with how the two belong together.
    expect(find.text(start), findsNWidgets(2));
    expect(find.text('Builds on this topic'), findsWidgets);
    await tapAndWait(tester, find.text(pillars).first);
    expect(find.text('Comes before this topic'), findsOne);

    // The phone's own back button goes back one step, and then out.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WebScreen), findsOne);
    expect(find.text('Comes before this topic'), findsNothing);
    await tapAndWait(tester, find.text('Open the lesson'));
    expect(find.byType(LessonScreen), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WebScreen), findsNothing);
  });

  testWidgets('connections: a person and a book open their own page', (
    tester,
  ) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final context = tester.element(find.byType(Scaffold).first);
    showPerson(context, 'umar');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See connections'));
    await tapAndWait(tester, find.text('See connections'));
    expect(find.text('Person'), findsOne);
    await tapAndWait(tester, find.text('Who is this?'));
    expect(find.byType(PersonCard), findsWidgets);

    openBook(context, 'al-hidaya');
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('See connections'));
    expect(find.text('About this book'), findsOne);

    openWeb(context, WebKind.word, 'al-jabr-algebra');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('1 connection'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('1 connection'), findsOne);
  });

  testWidgets('connections: the name in the middle is never cut', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await loadRealFonts();
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final context = tester.element(find.byType(Scaffold).first);
    final web = WebIndex.of(ContentScope.of(context));
    // The longest names, on the narrowest screens that still get the picture.
    final long = web.items.values.where((i) => i.kind == WebKind.topic).toList()
      ..sort((a, b) => b.title.length.compareTo(a.title.length));
    for (final (width, text) in [(320.0, 1.0), (400.0, 1.25)]) {
      tester.view.physicalSize = Size(width, 900);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      for (final item in long.take(12)) {
        openWeb(context, item.kind, item.id);
        await tester.pumpAndSettle();
        final name = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.text(item.title).first,
                matching: find.byType(RichText),
              )
              .first,
        );
        expect(name.maxLines, WebLayout.middleLines);
        expect(name.didExceedMaxLines, isFalse, reason: item.title);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('connections: large text gets the list without the picture', (
    tester,
  ) async {
    await _openFromMap(tester, text: 1.5);
    expect(find.text('The shahada: the declaration of faith'), findsOne);
    expect(find.text('Builds on this topic'), findsWidgets);
  });
}
