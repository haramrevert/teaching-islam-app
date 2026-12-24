import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  test('a web source is named by its website, not by its long address', () {
    final label = citationLabel({
      'kind': 'web',
      'url': 'https://www.example.org/ar/%D8%A7%D9%84%D8%A7%D8%B9%D8%AA/',
    }, ContentRepository());
    expect(label, 'Website example.org');
  });

  test('each year of death stands after the name it belongs to', () {
    String dated(String author, int? died) => datedAuthor(
      Book.fromJson({'id': 'x', 'title': 'T', 'author': author, 'died': died}),
    );
    expect(dated('al-Nawawi', 676), 'al-Nawawi (d. 676 AH)');
    expect(dated('scholars of Najd', null), 'scholars of Najd');
    expect(
      dated('Ibn Hisham, from Ibn Ishaq (d. 151 AH)', 218),
      'Ibn Hisham (d. 218 AH), from Ibn Ishaq (d. 151 AH)',
    );
    // The year in the record is the second man's, so nothing is added.
    expect(
      dated('al-Kashshi, abridged by al-Shaykh al-Tusi (d. 460 AH)', 460),
      'al-Kashshi, abridged by al-Shaykh al-Tusi (d. 460 AH)',
    );
  });
}
