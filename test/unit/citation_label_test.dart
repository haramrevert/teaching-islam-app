import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/widgets/blocks.dart';

void main() {
  test('a web source is named by its website, not by its long address', () {
    final label = citationLabel({
      'kind': 'web',
      'url': 'https://www.example.org/ar/%D8%A7%D9%84%D8%A7%D8%B9%D8%AA/',
    }, ContentRepository());
    expect(label, 'Website example.org');
  });
}
