import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/saved/saved_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('saving, removing and saving again keeps the newest first', () async {
    SharedPreferences.setMockInitialValues({});
    var t = DateTime(2026, 12, 24, 9);
    final store = SavedStore(
      clock: () => t = t.add(const Duration(minutes: 1)),
    );
    expect(await store.toggle(SavedKind.lesson, 'fiqh.purity.1'), isTrue);
    expect(await store.toggle(SavedKind.word, 'wudu'), isTrue);
    expect(store.isSaved(SavedKind.lesson, 'fiqh.purity.1'), isTrue);
    expect(
      store.isSaved(SavedKind.word, 'fiqh.purity.1'),
      isFalse,
      reason: 'a lesson and a word with the same id are different',
    );
    expect(store.items.map((i) => i.id), ['wudu', 'fiqh.purity.1']);

    expect(await store.toggle(SavedKind.lesson, 'fiqh.purity.1'), isFalse);
    expect(store.of(SavedKind.lesson), isEmpty);
    await store.toggle(SavedKind.lesson, 'fiqh.purity.1');
    expect(store.items.first.id, 'fiqh.purity.1');
  });

  test('saved items survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SavedStore();
    await store.toggle(SavedKind.word, 'salat');
    await store.toggle(SavedKind.lesson, 'fiqh.purity.1');
    final again = SavedStore();
    await again.load();
    expect(again.items.map((i) => (i.kind, i.id)), [
      (SavedKind.lesson, 'fiqh.purity.1'),
      (SavedKind.word, 'salat'),
    ]);
  });

  test('odd or damaged entries are skipped, never the whole list', () async {
    SharedPreferences.setMockInitialValues({
      'saved.items': jsonEncode([
        {'kind': 'word', 'id': 'salat', 'at': 2},
        {'kind': 'video', 'id': 'x', 'at': 3},
        {'kind': 'lesson', 'id': '', 'at': 4},
        'nonsense',
        {'kind': 'word', 'id': 'salat', 'at': 1},
      ]),
    });
    final store = SavedStore();
    await store.load();
    expect(store.items.map((i) => i.id), ['salat']);

    SharedPreferences.setMockInitialValues({'saved.items': '{not json'});
    final broken = SavedStore();
    await broken.load();
    expect(broken.items, isEmpty);
  });
}
