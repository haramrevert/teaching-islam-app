import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/leagues/league.dart';
import 'package:teaching_islam/features/leagues/league_panel.dart';
import 'package:teaching_islam/features/leagues/league_store.dart';

import '../support/fake_league_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final wednesday = DateTime(2026, 12, 23, 12);

  /// A game with this many recall points [ago] weeks before [wednesday].
  Future<GameStore> gameWith(Map<int, int> pointsByWeeksAgo) async {
    var now = wednesday;
    final game = GameStore(clock: () => now);
    for (final MapEntry(key: ago, value: points) in pointsByWeeksAgo.entries) {
      now = DateTime(2026, 12, 23 - 7 * ago, 12);
      await game.awardOnce('root:test.$ago', xp: points);
    }
    now = wednesday;
    return game;
  }

  group('the league', () {
    test(
      'follows the best of the last four weeks, not one quiet week',
      () async {
        League of(GameStore g) => LeagueWeeks(g, wednesday).league;
        expect(of(await gameWith({})), League.bronze);
        expect(of(await gameWith({1: 0, 4: 120})), League.gold);
        expect(of(await gameWith({5: 400})), League.bronze);
        // This week counts from next week on.
        expect(of(await gameWith({0: 400})), League.bronze);
      },
    );

    test('says what is needed to move up', () async {
      final weeks = LeagueWeeks(await gameWith({0: 30, 1: 60}), wednesday);
      expect(weeks.league, League.silver);
      expect(weeks.nextWeek, League.silver);
      expect(weeks.toNext, 90);
      final top = LeagueWeeks(await gameWith({0: 900}), wednesday);
      expect(top.points(), weekCap);
      expect(top.nextWeek, League.diamond);
      expect(top.toNext, isNull);
    });

    test('says what is needed to stay after quiet weeks', () async {
      String text(LeagueWeeks w) => nextLeagueText(w, w.league);
      final quiet = LeagueWeeks(await gameWith({0: 20, 4: 130}), wednesday);
      expect(quiet.league, League.gold);
      expect(quiet.nextWeek, League.bronze);
      expect(
        text(quiet),
        '20 points this week. With 100 more you are in the Gold league next week too.',
      );
      // Enough for next week already: the way up is what is ahead.
      final safe = LeagueWeeks(await gameWith({0: 130, 4: 130}), wednesday);
      expect(safe.toStay, 0);
      expect(text(safe), contains('With 90 more you are in the Platinum'));
      // The server remembers a better week than this phone.
      expect(nextLeagueText(safe, League.diamond), '130 points this week.');
    });

    test('counts only what was remembered later, not reading', () async {
      final game = GameStore(clock: () => wednesday);
      await game.awardOnce('read:a.1', xp: Xp.read);
      await game.passTopic('a.1');
      expect(LeagueWeeks(game, wednesday).points(), 0);
      await game.rootTopic('a.1');
      expect(LeagueWeeks(game, wednesday).points(), Xp.rooted);
    });
  });

  test('the app and the server agree on the numbers', () {
    final server = File('server/leagues/src/index.js').readAsStringSync();
    expect(server, contains('WEEK_CAP = $weekCap;'));
    expect(
      server,
      contains(
        'LEAGUE_FROM = [${League.values.map((l) => l.from).join(', ')}];',
      ),
    );
    expect(server, contains('NAME_WORDS = ${Nickname.words};'));
  });

  test('every made-up name can be shown and is different', () {
    final names = {
      for (var a = 0; a < Nickname.words; a++)
        for (var b = 0; b < Nickname.words; b++) '${Nickname(a, b, 1)}',
    };
    expect(names.length, Nickname.words * Nickname.words);
    final random = Nickname.random(Random(1));
    expect('${Nickname.fromJson(random.toJson())}', '$random');
    expect(() => Nickname.fromJson([99, 0, 1]), throwsFormatException);
  });

  group('taking part', () {
    late FakeLeagueServer server;
    LeagueStore store() => LeagueStore(
      url: 'https://leagues.example',
      call: server.call,
      clock: () => wednesday,
    );
    setUp(() => server = FakeLeagueServer());

    test('nothing is sent before joining', () async {
      final leagues = store();
      await leagues.sync(await gameWith({0: 30}));
      expect(server.requests, isEmpty);
    });

    test('sends the name, points and league, and nothing else', () async {
      final leagues = store();
      expect(
        await leagues.joinLeague(await gameWith({0: 30, 1: 60})),
        LeagueResult.done,
      );
      final (method, path, body) = server.requests.single;
      expect((method, path), ('PUT', '/me'));
      expect(body, {
        'week': '2026-12-21',
        'points': 30,
        'league': 1,
        'name': leagues.name.toJson(),
        'open': true,
      });
      expect(server.secrets.single, matches(RegExp(r'^[0-9a-f]{32}$')));
    });

    test('is remembered after a restart, as the same learner', () async {
      final game = await gameWith({0: 30});
      final first = store();
      await first.joinLeague(game);
      final again = store();
      await again.sync(game);
      expect(again.open, isTrue);
      expect('${again.name}', '${first.name}');
      expect(server.secrets.length, 1);
    });

    test('joining without internet is sent later', () async {
      final game = await gameWith({0: 30});
      server.down = true;
      final leagues = store();
      expect(await leagues.joinLeague(game), LeagueResult.later);
      expect(leagues.offline, isTrue);
      server.down = false;
      await leagues.sync(game);
      expect(leagues.offline, isFalse);
      expect(leagues.standings!.board.single.you, isTrue);
    });

    test('a group is made, joined with a typed code, and left', () async {
      final game = await gameWith({0: 30});
      final leagues = store();
      expect(await leagues.createGroup(game), LeagueResult.done);
      expect(leagues.groups, ['BCDFGHJK']);
      expect(leagues.open, isFalse);
      expect(
        await leagues.joinGroup('mnpq-rstv', game),
        LeagueResult.unknownCode,
      );
      expect(await leagues.joinGroup('short', game), LeagueResult.unknownCode);
      server.groups.add('MNPQRSTV');
      expect(await leagues.joinGroup('mnpq rstv', game), LeagueResult.done);
      expect(leagues.groups, ['BCDFGHJK', 'MNPQRSTV']);
      expect(await leagues.leaveGroup('BCDFGHJK', game), LeagueResult.done);
      expect(leagues.groups, ['MNPQRSTV']);
      // Leaving the last one leaves nothing behind.
      expect(await leagues.leaveGroup('MNPQRSTV', game), LeagueResult.done);
      expect(leagues.joined, isFalse);
      expect(server.requests.last, ('DELETE', '/me', null));
    });

    test('leaving without internet deletes the data later', () async {
      final game = await gameWith({0: 30});
      final leagues = store();
      await leagues.joinLeague(game);
      final secret = server.secrets.single;
      server.down = true;
      expect(await leagues.leaveAll(), LeagueResult.later);
      expect(leagues.joined, isFalse);
      expect(leagues.standings, isNull);
      server
        ..down = false
        ..secrets.clear()
        ..requests.clear();
      final later = store();
      await later.sync(game);
      expect(server.requests, [('DELETE', '/me', null)]);
      expect(server.secrets, {secret});
      server.requests.clear();
      await later.sync(game);
      expect(server.requests, isEmpty);
    });

    test('a damaged save means not taking part', () async {
      SharedPreferences.setMockInitialValues({
        'leagues.v1': '{"open": true, "name": [99, 0, 0]}',
      });
      final leagues = store();
      await leagues.load();
      expect(leagues.joined, isFalse);
    });
  });
}
