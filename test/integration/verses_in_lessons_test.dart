import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/memorize/verse_view.dart';
import 'package:teaching_islam/features/quran/verse_text.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/widgets/blocks.dart';

import '../support/app_driver.dart';

void main() {
  setUpAll(loadRealFonts);

  late Mushaf mushaf;

  /// Opens the running app on a page that holds only these verses, or [page], with
  /// [below] empty lines under them.
  Future<void> show(
    WidgetTester tester,
    int surah,
    String ayah, {
    int below = 0,
    Widget Function(ContentRepository)? page,
  }) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    mushaf = MushafScope.of(navigator.context);
    final content = tester
        .widget<TeachingIslamApp>(find.byType(TeachingIslamApp))
        .content;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: ListView(
            children: [
              page?.call(content) ?? VerseText(surah: surah, ayah: ayah),
              for (var i = 0; i < below; i++) const SizedBox(height: 300),
            ],
          ),
        ),
      ),
    );
    await tester.runAsync(mushaf.load);
    await tester.pumpAndSettle();
  }

  testWidgets('a verse is shown in Arabic, by sound and in English', (
    tester,
  ) async {
    await show(tester, 2, '30');
    final verse = mushaf.verse('2:30');
    for (final text in [
      verse.arabic,
      verse.transliteration,
      verse.english,
      quranTranslationName,
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.byType(QuranText), findsOneWidget);
    expect(find.textContaining('Show all'), findsNothing);
  });

  testWidgets('a long passage shows its first verses, and the rest on a tap', (
    tester,
  ) async {
    await show(tester, 2, '30-39');
    expect(find.byType(QuranText), findsNWidgets(VerseText.atFirst));
    await tapAndWait(tester, find.text('Show all 10 verses'));
    expect(find.byType(QuranText), findsNWidgets(10));
    expect(find.text(mushaf.verse('2:39').english), findsOneWidget);
    expect(find.text(mushaf.verse('2:40').english), findsNothing);
    expect(find.text('Verse 39'), findsOneWidget);
  });

  testWidgets('an opened passage stays open after scrolling away', (
    tester,
  ) async {
    await show(tester, 2, '30-39', below: 40);
    await tapAndWait(tester, find.text('Show all 10 verses'));
    final list = tester.state<ScrollableState>(find.byType(Scrollable).last);
    list.position.jumpTo(9000);
    await tester.pumpAndSettle();
    expect(find.byType(VerseText), findsNothing);
    list.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.byType(VerseText), findsOneWidget);
    expect(find.text('Show all 10 verses'), findsNothing);
  });

  testWidgets('a verse listed as a source is shown too', (tester) async {
    await show(
      tester,
      15,
      '87',
      page: (content) => CitationView(
        citation: const {'kind': 'quran', 'surah': 15, 'ayah': '87'},
        content: content,
      ),
    );
    final verse = mushaf.verse('15:87');
    expect(find.text('Quran 15:87'), findsOneWidget);
    expect(find.text(verse.arabic), findsOneWidget);
    expect(find.text(verse.transliteration), findsOneWidget);
    expect(find.text(verse.english), findsOneWidget);
  });

  testWidgets('every verse that a lesson points to exists', (tester) async {
    await show(tester, 1, '1');
    final app = tester.widget<TeachingIslamApp>(find.byType(TeachingIslamApp));
    var seen = 0;
    for (final section in app.content.sections) {
      for (final id in section.modules.expand((m) => m.lessonIds)) {
        final blocks = app.content.lessonNow(id).blocks;
        for (final b in blocks.where((b) => b['type'] == 'quran')) {
          final ends = '${b['ayah']}'.split('-').map(int.parse).toList();
          final last = mushaf.sura(b['surah'] as int).last.number;
          final where = '$id: ${b['surah']}:${b['ayah']}';
          expect(ends.first, inInclusiveRange(1, ends.last), reason: where);
          expect(ends.last, lessThanOrEqualTo(last), reason: where);
          seen++;
        }
      }
    }
    expect(seen, greaterThan(200));
  });
}
