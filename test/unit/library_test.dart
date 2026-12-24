import 'package:flutter_test/flutter_test.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/library/library.dart';
import 'package:teaching_islam/features/library/timeline.dart';
import 'package:teaching_islam/models/content.dart';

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
      // Named, not counted, so that a new book of his does not break the test.
      expect(
        sarakhsi.single.books.map((b) => b.id),
        containsAll([
          'al-mabsut',
          'usul-al-sarakhsi',
          'sharh-al-siyar-al-kabir',
        ]),
      );
      expect(sarakhsi.single.sectionQuotes.keys, contains('fiqh'));
    },
  );
}
