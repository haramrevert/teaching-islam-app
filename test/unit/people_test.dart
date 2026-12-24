import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/people/people.dart';
import 'package:teaching_islam/features/people/people_screen.dart';
import 'package:teaching_islam/features/people/people_store.dart';

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('assets/content/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final index = PeopleIndex.fromJson(
    _read('people.json'),
    _read('lesson_people.json'),
  );

  List<String> marked(String text) => [
    for (final r in index.split(text, {})) ?r.personId,
  ];

  test('names are found in lesson text, in any spelling a card lists', () {
    expect(marked("Al-Shafi'i's Risala and al-Shafi'i"), ['al-shafii']);
    expect(marked('Ibn al-Qayyim, then Ibn Qayyim al-Jawziyya'), [
      'ibn-qayyim-al-jawziyya',
    ]);
    expect(marked("al-Muhaqqiq al-Hilli and al-'Allama al-Hilli"), [
      'al-muhaqqiq-al-hilli',
      'al-allama-al-hilli',
    ]);
    expect(marked("Ja'far al-Sadiq (d. 148 AH)."), ['jafar-al-sadiq']);
  });

  test('a different person with a similar name is not marked', () {
    for (final text in [
      'Umar ibn Abd al-Aziz',
      'Ibn Kathir of Mecca, one of the seven readers',
      'Abu Bakr al-Jassas',
      "Abu Musa al-Ash'ari",
      'Nasir al-Din al-Tusi',
      'Ali al-Sistani',
      'Ibn Malik',
      'a Muslim community',
      'al-Tabarani',
      'Malikis',
    ]) {
      expect(marked(text), isEmpty, reason: text);
    }
  });

  test('the Umar and Ali of the lessons are found with an apostrophe too', () {
    expect(marked("Then 'Umar urged Abu Bakr; 'Ali agreed."), [
      'umar',
      'abu-bakr',
      'ali',
    ]);
  });

  test('a later Abu Bakr in a lesson is not taken for the first caliph', () {
    expect(marked('Al-Suyuti quotes al-Qadi Abu Bakr (al-Baqillani).'), [
      'al-suyuti',
      'al-baqillani',
    ]);
    expect(marked("while Abu Bakr, al-Khallal and al-Qadi Abu Ya'la"), isEmpty);
  });

  test('splitting never changes the words, and marks each person once', () {
    const text = 'Malik taught al-Shafi\'i. Malik lived in Medina.';
    final runs = index.split(text, {});
    expect(runs.map((r) => r.text).join(), text);
    expect(runs.where((r) => r.personId == 'malik'), hasLength(1));
  });

  test('a circle only ties people to those already introduced', () {
    final schools = index.circles.firstWhere((c) => c.id == 'four-schools');
    List<String> ties(String id) => [
      for (final l in CircleScreen.earlierTies(index, schools, id))
        l.textFor(id),
    ];
    expect(ties('malik'), isEmpty);
    expect(ties('al-shafii'), [
      'Learned from Malik',
      'Learned from al-Shaybani',
    ]);
  });

  test('a role never gives away the whole name asked for in the check', () {
    for (final p in index.byId.values) {
      for (final name in [p.name, ...p.also]) {
        if (name == 'Malik') continue; // "Maliki" names his school.
        expect(p.role.contains(name), isFalse, reason: '${p.id}: ${p.role}');
      }
    }
  });

  test('ticks are kept on the device', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PeopleStore();
    await store.setKnown('malik', true);
    await store.setKnown('ali', true);
    await store.setKnown('ali', false);
    final again = PeopleStore();
    await again.load();
    expect(again.known, {'malik'});
    await again.reset();
    final cleared = PeopleStore();
    await cleared.load();
    expect(cleared.known, isEmpty);
  });
}
