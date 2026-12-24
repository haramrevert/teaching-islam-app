import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/memorize/verse_view.dart';
import 'package:teaching_islam/features/quran/verse_text.dart';
import 'package:teaching_islam/main.dart';

import '../support/app_driver.dart';

void main() {
  setUpAll(loadRealFonts);

  late Mushaf mushaf;

  /// Opens the running app on a page that holds only these verses.
  Future<void> show(WidgetTester tester, int surah, String ayah) async {
    await startApp(tester, profile: (t) => t.muslim = 'no');
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    mushaf = MushafScope.of(navigator.context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SingleChildScrollView(
            child: VerseText(surah: surah, ayah: ayah),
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
