import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/tajweed/drill.dart';
import 'package:teaching_islam/features/tajweed/rule_screen.dart';
import 'package:teaching_islam/features/tajweed/rules.dart';
import 'package:teaching_islam/features/tajweed/tajweed_data.dart';
import 'package:teaching_islam/features/tajweed/tajweed_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = TajweedData();
  setUpAll(data.load);

  /// The marks of a verse as "word:rule", for reading a verse at a glance.
  List<String> marked(String ref, [bool Function(TajweedMark m)? keep]) {
    final verse = data.verse(ref);
    return [
      for (final m in verse.marks)
        if (keep?.call(m) ?? true) '${verse.wordOf(m) + 1}:${m.rule.name}',
    ];
  }

  bool noR(TajweedMark m) => m.rule.group != RuleGroup.weight;

  test('every mark covers a letter inside one word, with its vowels', () {
    final marks = RegExp('^[\u0621-\u064a\u0671\u06e5\u06e6]');
    var count = 0;
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; a <= suraLengths[s]; a++) {
        final verse = data.verse('$s:$a');
        for (final m in verse.marks) {
          final letter = verse.verse.arabic.substring(m.start, m.end);
          expect(letter, matches(marks), reason: '$s:$a ${m.rule.name}');
          expect(letter.contains(' '), isFalse, reason: '$s:$a $letter');
          expect(verse.wordOf(m), isNonNegative, reason: '$s:$a');
          count++;
        }
      }
    }
    expect(count, greaterThan(50000));
  });

  test('short suras are marked as a reciter reads them', () {
    expect(marked('112:1', noR), ['4:qalqala']);
    expect(marked('112:3'), [
      '1:mimIzhar',
      '2:qalqala',
      '3:mimIzhar',
      '4:qalqala',
    ]);
    expect(marked('112:4'), ['1:mimIzhar', '2:idgham', '4:izhar', '5:qalqala']);
    expect(marked('104:4'), ['2:iqlab', '2:ghunna']);
    expect(marked('105:4', noR), [
      '1:mimIkhfa',
      '2:idghamGhunna',
      '3:ikhfa',
      '4:maddArid',
    ]);
    expect(marked('106:1'), contains('2:maddLin'));
    expect(marked('1:7'), containsAll(['9:maddLazim', '9:maddArid']));
    expect(marked('110:1'), ['2:maddMuttasil', '3:raHeavy', '4:lamHeavy']);
  });

  test(
    'places where reciters differ, or that look like a rule, are left out',
    () {
      // Both ways of reading the r are passed down here.
      expect(marked('26:63').where((m) => m.contains(':ra')), [
        '5:raLight',
        '7:raHeavy',
      ]);
      expect(data.verse('26:63').words[10].text, contains('ر'));
      // A short silence keeps the n from merging into the r.
      expect(marked('75:27', noR), isNot(contains('2:idgham')));
      // Inside one word n stays clear before y: dunya.
      final verse = data.verse('2:85');
      final dunya = verse
          .words[verse.verse.spoken.indexWhere((w) => w.contains('dunyā'))];
      expect(dunya.marks.map((m) => m.rule), [TajweedRule.izhar]);
    },
  );

  test('the name Allah is light after i, with or without a word before it', () {
    // al-hamdu lillah, wa-lillah, fa-lillah, Allahumma after "quli".
    for (final (ref, mark) in [
      ('1:2', '2:lamLight'),
      ('2:115', '1:lamLight'),
      ('45:36', '1:lamLight'),
      ('3:26', '2:lamLight'),
      ('112:1', '3:lamHeavy'),
      ('112:2', '1:lamHeavy'),
    ]) {
      expect(marked(ref), contains(mark), reason: ref);
    }
  });

  test('places an audit found wrong stay right', () {
    // The ha of ha-ula'i is a word of its own, so its long vowel is separate.
    expect(marked('2:31'), contains('12:maddMunfasil'));
    expect(marked('2:31').where((m) => m == '12:maddMuttasil'), hasLength(1));
    // Two like letters that merge inside one word.
    expect(marked('4:78'), contains('3:idghamLetters'));
    expect(marked('16:76'), contains('16:idghamLetters'));
    // A plain heavy r at a stop, unlike wa-nudhur in the same sura.
    expect(marked('54:23'), contains('3:raHeavy'));
    expect(marked('54:16').where((m) => m.startsWith('4:ra')), isEmpty);
  });

  test('the examples of the rule pages hold their rule', () {
    for (final rule in TajweedRule.values) {
      final verse = data.verse(exampleOf[rule]!);
      expect(verse.marks.any((m) => m.rule == rule), isTrue, reason: rule.name);
    }
  });

  test('the letter after a mark is the one that is heard', () {
    final v = data.verse('112:4');
    final n = v.marks.firstWhere((m) => m.rule == TajweedRule.idgham);
    expect(v.letterAfter(n), 'ل');
    // kufuwan ahad: the alif after the ending -an is not said.
    final an = v.marks.firstWhere((m) => m.rule == TajweedRule.izhar);
    expect(v.letterAfter(an), 'ء');
  });

  test(
    'what the rule pages say about the next letter holds in every verse',
    () {
      const next = {
        TajweedRule.izhar: 'ءهعحغخوي',
        TajweedRule.idghamGhunna: 'ينمو',
        TajweedRule.idgham: 'لر',
        TajweedRule.iqlab: 'ب',
        TajweedRule.ikhfa: 'تثجدذزسشصضطظفقك',
        TajweedRule.mimIkhfa: 'ب',
        TajweedRule.mimIdgham: 'م',
      };
      for (final MapEntry(key: rule, value: letters) in next.entries) {
        for (final ref in data.versesWith[rule]!) {
          final verse = data.verse(ref);
          for (final m in verse.marks.where((m) => m.rule == rule)) {
            final heard = verse.letterAfter(m)?.replaceAll('ى', 'ي');
            expect(
              letters.contains(heard ?? '?'),
              isTrue,
              reason: '$ref ${rule.name} before $heard',
            );
          }
        }
      }
    },
  );

  test('exercises have one clear answer', () {
    final maker = DrillMaker(data, random: Random(7));
    for (var round = 0; round < 40; round++) {
      final drills = maker.make(TajweedRule.values, 20);
      expect({for (final d in drills) d.verse.verse.ref}.length, 20);
      for (final d in drills) {
        final word = d.verse.wordOf(d.mark);
        expect(word >= d.from && word < d.to, isTrue);
        if (word + 1 < d.verse.words.length) {
          expect(word + 1 < d.to, isTrue, reason: 'the next word is in sight');
        }
        if (d.kind == DrillKind.find) {
          expect(d.isRightWord(word), isTrue);
          final right = [
            for (var i = d.from; i < d.to; i++)
              if (d.isRightWord(i)) i,
          ];
          expect(right.length * 3, lessThanOrEqualTo(d.to - d.from));
        } else {
          expect(d.options, contains(d.rule));
          expect(d.options.toSet().length, d.options.length);
          expect(
            d.options.length,
            d.rule.group == RuleGroup.weight ? 2 : greaterThanOrEqualTo(4),
          );
          final here = d.verse.marks.where((m) => m.start == d.mark.start);
          expect(here.length, 1, reason: 'one rule on the marked letter');
        }
      }
    }
  });

  test('a group with one rule asks to find it, not to name it', () {
    final maker = DrillMaker(data, random: Random(3));
    for (final group in RuleGroup.values.where((g) => g.rules.length == 1)) {
      final drills = maker.make(group.rules, 10);
      expect({for (final d in drills) d.kind}, {DrillKind.find});
      for (final d in drills) {
        // Words that depend on a hidden next word are not asked about.
        if (d.to < d.verse.words.length) {
          expect(d.isRightWord(d.to - 1), isFalse);
        }
      }
    }
  });

  test('answers are kept, and only the last ten count', () async {
    SharedPreferences.setMockInitialValues({});
    final store = TajweedStore();
    await store.load();
    expect(store.need(TajweedRule.ikhfa), 5);
    for (var i = 0; i < 4; i++) {
      await store.answer(TajweedRule.ikhfa, right: false);
    }
    expect(store.need(TajweedRule.ikhfa), 5);
    for (var i = 0; i < 8; i++) {
      await store.answer(TajweedRule.ikhfa, right: true);
    }
    expect(store.knows(TajweedRule.ikhfa), isTrue);
    final again = TajweedStore();
    await again.load();
    expect(again.right(TajweedRule.ikhfa), 8);
    expect(again.asked(TajweedRule.ikhfa), 10);
    await again.reset();
    final afterReset = TajweedStore();
    await afterReset.load();
    expect(afterReset.asked(TajweedRule.ikhfa), 0);
  });
}
