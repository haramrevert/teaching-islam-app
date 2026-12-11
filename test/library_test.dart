import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/library/library.dart';
import 'package:teaching_islam/features/library/timeline.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hijri years show the CE years they fall in', () {
    expect(ceYears(1), '622–23');
    expect(ceYears(593), '1196–97'); // al-Marghinani
    expect(ceYears(808), '1405–06'); // Ibn Khaldun
    expect(ceYears(1188), '1774–75'); // al-Saffarini
    expect(ceYears(1400), '1979–80');
  });

  test('school filters match combined labels', () {
    Book b(String? school) =>
        Book(id: 'x', title: 'x', author: 'x', school: school);
    expect(matchesFilter(b("Shafi'i, Ash'ari"), "Shafi'i"), isTrue);
    expect(matchesFilter(b("Shafi'i, Ash'ari"), 'Creed'), isTrue);
    expect(matchesFilter(b('Twelver'), 'Shia'), isTrue);
    expect(matchesFilter(b('Ibadi'), 'Other'), isTrue);
    expect(matchesFilter(b('Hanafi'), 'Other'), isFalse);
  });

  test(
    'every book the lessons quote is in books.json, and al-Hidaya is found',
    () async {
      final content = ContentRepository();
      await content.load();
      final uses = bookUses(content);
      expect(
        uses['al-hidaya']!.map((u) => u.lessonId),
        contains('fiqh.purity.1'),
      );
      for (final id in uses.keys) {
        expect(
          content.books.containsKey(id),
          isTrue,
          reason: '$id is quoted but has no record',
        );
      }
    },
  );

  testWidgets('pick two books and see them side by side', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Tall enough to show every Hanafi book at once.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final content = ContentRepository();
    await tester.runAsync(content.load);
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: TrackScope(
          track: Track()..muslim = 'yes',
          child: const MaterialApp(home: LibraryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hanafi').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    final hidaya = content.books['al-hidaya']!.title;
    final mabsut = content.books.values
        .firstWhere((b) => b.author.contains('Sarakhsi'))
        .title;
    await tester.tap(find.text(hidaya));
    await tester.pump();
    await tester.tap(find.text(mabsut));
    await tester.pumpAndSettle();
    expect(find.text('Compare books'), findsOneWidget);
    expect(find.text('Lessons that quote both'), findsOneWidget);
  });

  test('century labels', () {
    expect(centuryLabel(1), '1st century AH');
    expect(centuryLabel(3), '3rd century AH');
    expect(centuryLabel(11), '11th century AH');
    expect(centuryLabel(12), '12th century AH');
    expect(centuryOf(300), 3);
    expect(centuryOf(301), 4);
  });

  test(
    'timeline: oldest first, one entry per author, fields from the lessons',
    () async {
      final content = ContentRepository();
      await content.load();
      final t = buildTimeline(content);
      for (var i = 1; i < t.length; i++) {
        expect(t[i].died, greaterThanOrEqualTo(t[i - 1].died));
      }
      final sarakhsi = t.where((e) => e.author == 'al-Sarakhsi').toList();
      expect(sarakhsi, hasLength(1));
      expect(sarakhsi.single.books.length, 2); // al-Mabsut and Usul al-Sarakhsi
      expect(sarakhsi.single.sectionQuotes.keys, contains('fiqh'));
    },
  );

  testWidgets('the timeline filters by field', (tester) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final content = ContentRepository();
    await tester.runAsync(content.load);
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: const MaterialApp(home: TimelineScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final all = buildTimeline(content).length;
    expect(find.textContaining('$all scholars'), findsOneWidget);
    await tester.tap(find.text(content.section('fiqh').short));
    await tester.pumpAndSettle();
    final fiqh = buildTimeline(content)
        .where((e) => e.sectionQuotes.containsKey('fiqh'))
        .length;
    expect(fiqh, lessThan(all));
    expect(find.textContaining('$fiqh scholars'), findsOneWidget);
  });
}
