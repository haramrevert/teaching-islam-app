import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/rhythm.dart';
import 'package:teaching_islam/features/review/review_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('levels', () {
    test('start at the XP they should, and each needs more than the last', () {
      expect(GameStore.levelFor(0), 1);
      expect(GameStore.levelFor(49), 1);
      expect(GameStore.levelFor(50), 2);
      expect(GameStore.levelFor(149), 2);
      expect(GameStore.levelFor(150), 3);
      for (var l = 1; l < 60; l++) {
        final start = GameStore.xpForLevel(l);
        expect(GameStore.levelFor(start), l);
        expect(
          GameStore.xpForLevel(l + 1) - start,
          greaterThan(l == 1 ? 0 : start - GameStore.xpForLevel(l - 1)),
        );
      }
    });
  });

  group('XP', () {
    ReviewAnswer answer({
      bool right = true,
      bool due = true,
      bool waited = true,
      int? days = 3,
    }) => ReviewAnswer(
      id: 'q:fiqh.purity.1:a',
      remembered: right,
      wasDue: due,
      waited: waited,
      daysSinceLast: days,
    );

    test('a key is worth XP once', () async {
      final g = GameStore();
      expect(await g.awardOnce('read:a', xp: 10, section: 'fiqh'), isTrue);
      expect(await g.awardOnce('read:a', xp: 10, section: 'fiqh'), isFalse);
      expect(g.xp, 10);
      expect(g.xpIn('fiqh'), 10);
    });

    test('recalling later earns more, the longer ago it was', () async {
      final earned = <int>[];
      for (final d in [1, 6, 7, 29, 30, 400]) {
        final g = GameStore();
        await g.answered(answer(days: d));
        earned.add(g.xp);
      }
      expect(earned, [4, 4, 8, 8, 12, 12]);
    });

    test('a first answer in the review counts as one day later', () async {
      final g = GameStore();
      await g.answered(answer(days: null));
      expect(g.xp, Xp.recalled(1));
    });

    test('first answers in a check and answers not due earn nothing', () async {
      final g = GameStore();
      await g.answered(answer(waited: false, days: null));
      await g.answered(answer(due: false, days: 0));
      expect(g.xp, 0);
      expect(g.isRecalledLater('q:fiqh.purity.1:a'), isFalse);
      expect(g.rhythm.daysThisWeek, 1, reason: 'it was still studying');
    });

    test('a due question that was missed earns one point', () async {
      final g = GameStore();
      await g.answered(answer(right: false));
      expect(g.xp, Xp.tried);
      expect(g.isRecalledLater('q:fiqh.purity.1:a'), isFalse);
    });

    test('the review store reports the time since the last answer', () async {
      var now = DateTime.utc(2026, 1, 1, 12);
      final store = ReviewStore(clock: () => now);
      final seen = <ReviewAnswer>[];
      store.onAnswer = (a) async => seen.add(a);
      await store.enroll(['q:x:1']);
      await store.record('q:x:1', remembered: true);
      await store.record('q:x:1', remembered: true);
      await store.record('q:x:1', remembered: true);
      expect(store.intervalDays('q:x:1'), lessThan(7), reason: 'same day');
      now = store.nextDue('q:x:1')!;
      await store.record('q:x:1', remembered: true);
      expect(store.intervalDays('q:x:1'), greaterThanOrEqualTo(7));
      expect(seen.map((a) => a.wasDue), [true, false, false, true]);
      expect(seen[0].daysSinceLast, isNull);
      expect(seen[1].daysSinceLast, 0);
      expect(seen[3].daysSinceLast, greaterThanOrEqualTo(1));
    });
  });

  group('saving', () {
    test('everything is there again after a restart', () async {
      final g = GameStore(clock: () => DateTime(2026, 12, 24, 9));
      await g.migrate(recalls: {'q:fiqh.purity.1:a': 2}, knownTopics: {});
      await g.awardOnce('read:fiqh.purity.1', xp: 10, section: 'fiqh');
      await g.passTopic('fiqh.purity.1');
      await g.rootTopic('fiqh.purity.1');
      await g.setGoal(4);
      await g.setPlan('  After breakfast ');
      await g.setOn(false);

      final h = GameStore(clock: () => DateTime(2026, 12, 24, 9));
      await h.load();
      expect(h.xp, 4 + 10 + 20 + 25);
      expect(h.xpIn('fiqh'), h.xp);
      expect(h.passed, {'fiqh.purity.1'});
      expect(h.rooted, {'fiqh.purity.1'});
      expect(h.isRecalledLater('q:fiqh.purity.1:a'), isTrue);
      expect(h.rhythm.goal, 4);
      expect(h.rhythm.daysThisWeek, 1);
      expect(h.plan, 'After breakfast');
      expect(h.goalChosen, isTrue);
      expect(h.on, isFalse);
      // This week: read, passed and still known. Not the credit for earlier work.
      expect(h.xpInWeekOf(DateTime(2026, 12, 27)), 10 + 20 + 25);
      expect(h.recallXpInWeekOf(DateTime(2026, 12, 21)), 25);
      expect(h.xpInWeekOf(DateTime(2026, 12, 28)), 0);
      expect(h.migrated, isTrue);
      expect(await h.awardOnce('read:fiqh.purity.1', xp: 10), isFalse);
    });

    test('a damaged store is dropped instead of stopping the app', () async {
      for (final bad in [
        '{',
        '[]',
        '{"xp":"a lot"}',
        '{"xp":1,"days":["x"]}',
      ]) {
        SharedPreferences.setMockInitialValues({'flutter.game.v1': bad});
        final g = GameStore();
        await g.load();
        expect(g.xp, 0, reason: bad);
        expect(g.migrated, isFalse, reason: 'credit can be given again');
      }
    });

    test('starting over clears progress but keeps the switch', () async {
      final g = GameStore();
      await g.awardOnce('read:a.b.1', xp: 10);
      await g.setOn(false);
      await g.reset();
      expect(g.xp, 0);
      expect(g.on, isFalse);
      expect(await g.awardOnce('read:a.b.1', xp: 10), isTrue);
    });
  });

  test('of several moments only the biggest is shown, once', () async {
    final g = GameStore();
    await g.setGoal(1);
    await g.passTopic('fiqh.a.1');
    expect(g.takeMoment()!.kind, MomentKind.topicPassed);
    expect(g.takeMoment(), isNull);
    await g.passTopic('fiqh.a.1');
    expect(g.takeMoment(), isNull, reason: 'passed before');
    await g.rootTopic('fiqh.a.1');
    await g.passBranch('fiqh/x', section: 'fiqh');
    final moment = g.takeMoment()!;
    expect(moment.kind, MomentKind.levelGained);
    expect(moment.tree, 'fiqh');
    final old = GameStore();
    await old.migrate(recalls: {}, knownTopics: {'a', 'b', 'c', 'd'});
    expect(old.takeMoment(), isNull, reason: 'credit for old work is quiet');
  });

  test('credit for earlier recalls is given once', () async {
    final g = GameStore();
    const recalls = {'q:fiqh.a.1:x': 1, 'q:fiqh.a.1:y': 3, 'q:fiqh.a.1:z': 0};
    await g.migrate(recalls: recalls, knownTopics: {'fiqh.a.1'});
    expect(g.xp, 8 + Xp.passed);
    expect(g.isRecalledLater('q:fiqh.a.1:x'), isFalse);
    expect(g.isRecalledLater('q:fiqh.a.1:y'), isTrue);
    expect(g.rhythm.daysThisWeek, 0, reason: 'old work is not study today');
    await g.migrate(recalls: recalls, knownTopics: {'fiqh.a.1'});
    expect(g.xp, 8 + Xp.passed);
  });

  group('weeks', () {
    // 2026-12-21 is a Monday.
    final today = DateTime(2026, 12, 23);
    Rhythm rhythm(List<String> studied, {Map<String, int> goals = const {}}) =>
        Rhythm.from(studied: studied.toSet(), goals: goals, today: today);

    test('a week is Monday to Sunday', () {
      expect(dayKey(mondayOf(DateTime(2026, 12, 27))), '2026-12-21');
      final r = rhythm(['2026-12-20', '2026-12-21', '2026-12-23']);
      expect(r.weekDays, [true, false, true, false, false, false, false]);
    });

    test('nothing studied yet', () {
      final r = rhythm([]);
      expect(r.weeksKept, 0);
      expect(r.daysThisWeek, 0);
      expect(r.keptThisWeek, isFalse);
    });

    test('this week counts as soon as the goal is reached', () {
      final r = rhythm(['2026-12-21', '2026-12-22', '2026-12-23']);
      expect(r.keptThisWeek, isTrue);
      expect(r.weeksKept, 1);
    });

    test('a spare day fills in for one missing day', () {
      final r = rhythm(['2026-12-14', '2026-12-16']);
      expect(r.weeksKept, 1);
      expect(r.spares, 0);
      expect(r.filledIn, 1);
    });

    test('only what filled in last week is told, not older weeks', () {
      expect(rhythm(['2026-12-07', '2026-12-08']).filledIn, 0);
      expect(
        rhythm(['2026-12-14', '2026-12-15', '2026-12-16']).filledIn,
        0,
        reason: 'the goal was reached without a spare day',
      );
      expect(rhythm(['2026-12-14']).filledIn, 0, reason: 'two days short');
    });

    test('empty weeks take nothing away', () {
      final r = rhythm([
        '2026-11-02', '2026-11-03', '2026-11-04', // kept, months before
        '2026-12-22',
      ]);
      expect(r.weeksKept, 1);
      expect(r.spares, 2);
    });

    test('a new goal does not change earlier weeks', () {
      final studied = ['2026-12-14', '2026-12-15', '2026-12-16'];
      final r = rhythm(studied, goals: {'2026-12-21': 7});
      expect(r.goal, 7);
      expect(r.weeksKept, 1);
      expect(r.keptThisWeek, isFalse);
    });

    test('raising the goal never takes a kept week away', () async {
      var now = DateTime(2026, 12, 21, 9);
      final g = GameStore(clock: () => now);
      await g.setGoal(2);
      await g.awardOnce('a', xp: 1);
      now = DateTime(2026, 12, 22, 9);
      await g.awardOnce('b', xp: 1);
      expect(g.rhythm.weeksKept, 1);
      expect(g.rhythm.spares, 2);
      await g.setGoal(7);
      expect(g.rhythm.weeksKept, 1);
      expect(g.rhythm.spares, 2);
      expect(g.chosenGoal, 7);
      expect(g.goalStartsNextWeek, isTrue);
      now = DateTime(2026, 12, 29, 9);
      expect(g.rhythm.weeksKept, 1);
      expect(g.rhythm.goal, 7);
      expect(g.goalStartsNextWeek, isFalse);
      // Changing one's mind in the same week leaves nothing behind.
      now = DateTime(2026, 12, 22, 9);
      await g.setGoal(2);
      expect(g.chosenGoal, 2);
      now = DateTime(2026, 12, 29, 9);
      expect(g.rhythm.goal, 2);
    });

    test('a goal chosen before ever studying still counts later', () async {
      var now = DateTime(2026, 12, 21, 9);
      final g = GameStore(clock: () => now);
      await g.setGoal(5);
      now = DateTime(2026, 12, 30, 9);
      await g.awardOnce('a', xp: 1);
      expect(g.rhythm.goal, 5);
      expect(g.chosenGoal, 5);
    });

    test('clock changes do not skip or repeat a day', () {
      for (var d = DateTime(2026); d.year == 2026; d = addDays(d, 1)) {
        expect(addDays(d, 7).weekday, d.weekday);
        expect(dayKey(parseDay(dayKey(d))), dayKey(d));
      }
    });
  });
}
