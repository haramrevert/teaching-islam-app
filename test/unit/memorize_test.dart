import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/memorize/memorize_plan.dart';
import 'package:teaching_islam/features/memorize/memorize_progress.dart';
import 'package:teaching_islam/features/memorize/memorize_store.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mushaf = Mushaf();
  setUpAll(mushaf.load);

  var now = DateTime.utc(2027, 1, 1, 9);
  late MemorizeStore store;
  void days(int n) => now = now.add(Duration(days: n));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2027, 1, 1, 9);
    store = MemorizeStore(clock: () => now);
  });

  group('the three parts of a day', () {
    test('a new verse is recited daily for a week, then becomes old', () async {
      await store.learned(['112:1']);
      expect(store.recentDue(), isEmpty, reason: 'learned today');
      expect(store.learnedToday, isTrue);
      for (var d = 1; d <= MemorizeStore.recentDays; d++) {
        days(1);
        expect(store.learnedToday, isFalse);
        expect(store.recentDue(), ['112:1'], reason: 'day $d');
        await store.recited({'112:1': true});
        expect(store.recentDue(), isEmpty, reason: 'once a day');
      }
      days(1);
      expect(store.recentDue(), isEmpty);
    });

    test('an old verse always returns within the longest gap', () async {
      await store.learned(['112:1']);
      var waited = 0, longest = 0;
      for (var d = 0; d < 400; d++) {
        days(1);
        waited++;
        final due = [...store.recentDue(), ...store.oldDue()];
        if (due.isEmpty) continue;
        if (waited > longest) longest = waited;
        waited = 0;
        await store.recited({'112:1': true});
      }
      expect(longest, MemorizeStore.longestGap);
    });

    test('a slip brings an old verse back every day for a few days', () async {
      await store.alreadyKnown(['112:1']);
      days(1);
      expect(store.oldDue(), ['112:1']);
      await store.recited({'112:1': false});
      for (var d = 1; d <= MemorizeStore.relearnDays; d++) {
        days(1);
        expect(store.recentDue(), ['112:1'], reason: 'day $d');
        await store.recited({'112:1': true});
      }
      days(1);
      expect(store.recentDue(), isEmpty);
    });

    test('a missed week leaves the verses waiting, none lost', () async {
      await store.learned(['112:1', '112:2']);
      days(20);
      expect(store.recentDue(), ['112:1', '112:2']);
      expect(store.total, 2);
    });

    test('known verses are spread over the next days', () async {
      await store.alreadyKnown([for (var a = 1; a <= 25; a++) '2:$a']);
      expect(store.oldDue(), isEmpty);
      days(1);
      expect(store.oldDue().length, 10);
      expect(store.oldDue().last, '2:10', reason: 'in the order of the Quran');
      days(2);
      expect(store.oldDue().length, 25);
    });

    test(
      'a verse recited late in the evening is due the next morning',
      () async {
        now = DateTime.utc(2027, 1, 1, 23, 30);
        await store.learned(['112:1']);
        now = DateTime.utc(2027, 1, 2, 6);
        expect(store.recentDue(), ['112:1']);
      },
    );
  });

  test('everything is saved and loaded again', () async {
    await store.choose(
      sura: 112,
      newPerDay: 5,
      shortFirst: false,
      showEnglish: false,
    );
    await store.learned(['112:1', '112:2']);
    days(1);
    await store.recited({'112:1': true, '112:2': false});
    final again = MemorizeStore(clock: () => now);
    await again.load();
    expect(again.total, 2);
    expect(again.sura, 112);
    expect(again.newPerDay, 5);
    expect(again.shortFirst, isFalse);
    expect(again.showEnglish, isFalse);
    expect(again.showTransliteration, isTrue);
    days(1);
    expect(again.recentDue(), store.recentDue());
    await again.learned(['112:3']);
    expect(again.total, 3);
  });

  test('a damaged save is set aside, not thrown away', () async {
    SharedPreferences.setMockInitialValues({'memorize.v1': '{broken'});
    await store.load();
    expect(store.total, 0);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('memorize.v1.damaged'), '{broken');
  });

  group('new portions', () {
    List<String> next() => [for (final v in nextPortion(store, mushaf)) v.ref];

    test('start with al-Fatiha, then follow the chosen order', () async {
      expect(next(), ['1:1', '1:2', '1:3']);
      await store.alreadyKnown([for (var a = 1; a <= 7; a++) '1:$a']);
      expect(next().first, '114:1');
      await store.choose(shortFirst: false);
      expect(next().first, '2:1');
    });

    test('go on where the last one ended, and finish the sura', () async {
      await store.choose(sura: 112);
      await store.learned(next());
      expect(next(), ['112:4']);
      await store.learned(next());
      expect(next().first, '111:1');
      expect(store.wholeSuras, 1);
    });

    test('get shorter when verses are long', () async {
      await store.choose(sura: 2, newPerDay: 10);
      await store.alreadyKnown([for (var a = 1; a <= 281; a++) '2:$a']);
      expect(next(), ['2:282'], reason: 'the longest verse stands alone');
    });

    test('end when every verse is known', () async {
      await store.alreadyKnown([
        for (var s = 1; s <= 114; s++)
          for (var a = 1; a <= suraLengths[s]; a++) '$s:$a',
      ]);
      expect(store.nextSura(), isNull);
      expect(next(), isEmpty);
      expect(store.wholeSuras, 114);
    });
  });

  group('learning steps', () {
    test('parts of a long verse cover it once, in order', () {
      for (var s = 1; s <= 114; s++) {
        for (final v in mushaf.sura(s)) {
          final parts = partsOf(v);
          expect(parts.first.from, 0);
          expect(parts.last.to, v.words.length);
          for (var i = 0; i < parts.length; i++) {
            if (i > 0) expect(parts[i].from, parts[i - 1].to, reason: v.ref);
            final n = parts[i].to - parts[i].from;
            expect(n, inInclusiveRange(1, longestPart + 3), reason: v.ref);
          }
        }
      }
    });

    test('each verse ends from memory and is joined to those before', () {
      final steps = stepsFor(mushaf.sura(112));
      expect(steps.first.kind, StepKind.read);
      final joins = steps.where((s) => s.kind == StepKind.join).toList();
      expect(joins.map((s) => s.passages.length), [2, 3, 4]);
      expect(steps.last, joins.last);
    });
  });

  group('the knowledge map', () {
    const kawthar = ['108:1', '108:2', '108:3'];
    late GameStore game;
    setUp(() => game = GameStore(clock: () => now));

    test('has every sura once, each opening its own page', () {
      final tree = memorizeTree();
      expect(tree.written, hasLength(114));
      expect({for (final t in tree.written) t.id}, hasLength(114));
      expect(tree.written.first.title, 'al-Fatiha');
      expect(tree.written.every((t) => t.open != null), isTrue);
    });

    test('a sura is passed when learned and remembered after a week', () async {
      await store.learned(kawthar.take(2));
      await syncSuras(game, store);
      expect(game.passed, isEmpty);
      await store.learned(kawthar.skip(2));
      await syncSuras(game, store);
      expect(game.passed, {'hafiz:108'});
      for (var d = 1; d <= MemorizeStore.recentDays; d++) {
        expect(game.rooted, isEmpty, reason: 'day $d');
        days(1);
        await store.recited({for (final v in kawthar) v: true});
        await syncSuras(game, store);
      }
      expect(game.rooted, {'hafiz:108'});
      final xp = game.xp;
      await syncSuras(game, store);
      expect(game.xp, xp, reason: 'counted once');
    });

    test('starting over keeps the suras on the map, without XP', () async {
      await store.learned(kawthar);
      await syncSuras(game, store);
      await game.passTopic('fiqh.purity.1');
      await game.reset(keep: '$memorizeTreeId:');
      expect(game.passed, {'hafiz:108'});
      await syncSuras(game, store);
      expect(game.xp, 0, reason: 'not earned twice');
      final reloaded = GameStore(clock: () => now);
      await reloaded.load();
      expect(reloaded.passed, {'hafiz:108'});
    });

    test('a sura only marked as known counts once it is recited', () async {
      await store.alreadyKnown(kawthar);
      await syncSuras(game, store);
      expect(game.passed, isEmpty);
      days(1);
      await store.recited({for (final v in kawthar) v: true});
      await syncSuras(game, store);
      expect(game.passed, {'hafiz:108'});
      expect(game.rooted, isEmpty, reason: 'recited only once');
    });
  });

  test('due verses are recited in stretches of neighbours', () {
    final s = stretchesOf([
      '112:1',
      '112:2',
      '112:4',
      '113:1',
      '113:2',
    ], mushaf);
    expect(s.map((v) => v.map((x) => x.ref).join(' ')), [
      '112:1 112:2',
      '112:4',
      '113:1 113:2',
    ]);
  });
}
