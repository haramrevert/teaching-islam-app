import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/library/library.dart';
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
    Book b(String? school) => Book(id: 'x', title: 'x', author: 'x', school: school);
    expect(matchesFilter(b("Shafi'i, Ash'ari"), "Shafi'i"), isTrue);
    expect(matchesFilter(b("Shafi'i, Ash'ari"), 'Creed'), isTrue);
    expect(matchesFilter(b('Twelver'), 'Shia'), isTrue);
    expect(matchesFilter(b('Ibadi'), 'Other'), isTrue);
    expect(matchesFilter(b('Hanafi'), 'Other'), isFalse);
  });

  test('every book the lessons quote is in books.json, and al-Hidaya is found', () async {
    final content = ContentRepository();
    await content.load();
    final uses = bookUses(content);
    expect(uses['al-hidaya']!.map((u) => u.lessonId), contains('fiqh.purity.1'));
    for (final id in uses.keys) {
      expect(content.books.containsKey(id), isTrue, reason: '$id is quoted but has no record');
    }
  });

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
    final mabsut = content.books.values.firstWhere((b) => b.author.contains('Sarakhsi')).title;
    await tester.tap(find.text(hidaya));
    await tester.pump();
    await tester.tap(find.text(mabsut));
    await tester.pumpAndSettle();
    expect(find.text('Compare books'), findsOneWidget);
    expect(find.text('Lessons that quote both'), findsOneWidget);
  });
}
