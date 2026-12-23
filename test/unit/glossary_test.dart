import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/glossary/glossary_screen.dart';
import 'package:teaching_islam/models/content.dart';

Term t(String id, String translit) =>
    Term(id: id, arabic: 'x', transliteration: translit, translation: '');

void main() {
  test('words are filed by their first real letter', () {
    expect(glossaryLetter(t('aql', 'ʿaql')), 'A');
    expect(glossaryLetter(t('fatiha', 'al-fātiḥa')), 'F');
    expect(glossaryLetter(t('ulama', 'ʿulamāʾ')), 'U');
    expect(glossaryLetter(t('x', 'Ṣalāt')), 'S');
    expect(glossaryLetter(t('y', '–')), '#');
  });

  test('groups come A to Z, each sorted, ignoring accents and "al-"', () {
    final groups = glossaryGroups([
      t('salat', 'ṣalāt'),
      t('fatiha', 'al-fātiḥa'),
      t('aql', 'ʿaql'),
      t('sawm', 'ṣawm'),
      t('amin', 'āmīn'),
      t('fiqh', 'fiqh'),
    ]);
    expect([for (final g in groups) g.$1], ['A', 'F', 'S']);
    expect(
      [for (final g in groups) g.$2.map((x) => x.id).toList()],
      [
        ['amin', 'aql'],
        ['fatiha', 'fiqh'],
        ['salat', 'sawm'],
      ],
    );
  });
}
