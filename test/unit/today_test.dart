import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/today/today.dart';

void main() {
  List<String> refs(int sura, int n) => [
    for (var i = 1; i <= n; i++) '$sura:$i',
  ];

  test('all recent verses are in a sitting, but only some of the old ones', () {
    final work = TodayWork.from(
      questions: const [],
      cards: const [],
      recentVerses: refs(2, 40),
      oldVerses: refs(3, 200),
    );
    expect(work.verses.take(40), refs(2, 40));
    expect(work.verses, hasLength(40 + maxOldVerses));
    expect(work.moreWaits, isTrue);
    expect(work.contents, '60 verses');
    expect(work.minutes, 20);
  });

  test('without anything due there is nothing to start', () {
    final work = TodayWork.from(
      questions: const [],
      cards: const [],
      recentVerses: const [],
      oldVerses: const [],
    );
    expect(work.isEmpty, isTrue);
    expect(work.moreWaits, isFalse);
  });
}
