import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mushaf = Mushaf();
  setUpAll(mushaf.load);

  test('every sura is complete and in order', () {
    for (var s = 1; s <= 114; s++) {
      final verses = mushaf.sura(s);
      expect(verses.length, suraLengths[s], reason: 'sura $s');
      expect(
        [for (final v in verses) v.number],
        [for (var i = 1; i <= verses.length; i++) i],
      );
    }
  });

  test('every Arabic word has its own transliteration', () {
    for (var s = 1; s <= 114; s++) {
      for (final v in mushaf.sura(s)) {
        expect(v.spoken.length, v.words.length, reason: v.ref);
        expect(v.words.join(' '), v.arabic, reason: v.ref);
        expect(v.english, isNotEmpty, reason: v.ref);
      }
    }
  });

  test('the transliteration joins and stops as a reciter does', () {
    String spoken(String ref) => mushaf.verse(ref).transliteration;
    expect(spoken('1:1'), 'bismi llāhi r-raḥmāni r-raḥīm');
    expect(spoken('112:1'), 'qul huwa llāhu aḥad');
    expect(spoken('112:4'), 'walam yakun lahū kufuwan aḥad');
    // The letters that open a sura are read by name, as one word.
    expect(mushaf.verse('2:1').spoken, ['alif\u00a0lām\u00a0mīm']);
    // The mark that opens a quarter stays with the word it stands before.
    expect(mushaf.verse('2:26').words.first, startsWith('\u06de '));
    expect(
      mushaf.verse('2:26').words.length,
      mushaf.verse('2:26').spoken.length,
    );
  });
}
