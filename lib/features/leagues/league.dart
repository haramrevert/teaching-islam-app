import 'dart:math';

import '../game/game_store.dart';
import '../game/rhythm.dart';

/// The leagues, lowest first. [from] is the best week that leads into it.
///
/// [weekCap], these numbers and the number of words in [Nickname] have twins in
/// server/leagues/src/index.js; a test compares them.
enum League {
  bronze('Bronze', 0),
  silver('Silver', 50),
  gold('Gold', 120),
  platinum('Platinum', 220),
  diamond('Diamond', 350);

  const League(this.title, this.from);

  final String title;
  final int from;

  static League of(int points) =>
      values.lastWhere((league) => points >= league.from);

  /// The next league up, or null in the highest.
  League? get next => this == values.last ? null : values[index + 1];
}

/// More points than this do not count in one week, so that leagues reward studying
/// regularly and not studying without end.
const weekCap = 500;

/// How many weeks before this one decide the league.
const weeksThatCount = 4;

/// The learner's weeks as the leagues see them. Only XP for remembering something on a
/// later day counts: reading fast through new lessons does not move anyone up.
class LeagueWeeks {
  const LeagueWeeks(this._game, this.now);

  final GameStore _game;
  final DateTime now;

  /// Points of this week (0) or of the week that many weeks [ago].
  int points([int ago = 0]) =>
      min(weekCap, _game.recallXpInWeekOf(addDays(now, -7 * ago)));

  int _best(int from) =>
      [for (var i = 0; i < weeksThatCount; i++) points(from + i)].reduce(max);

  /// The league of this week: that of the best of the last four weeks. One quiet week, or
  /// a holiday, changes nothing.
  League get league => League.of(_best(1));

  /// The league of next week if nothing more is earned this week.
  League get nextWeek => League.of(_best(0));

  /// Points still needed this week to be in [league] next week too; 0 if that is certain.
  int get toStay => nextWeek.index < league.index ? league.from - points() : 0;

  /// Points still needed this week to be in the league after [nextWeek]; null if there is
  /// none.
  int? get toNext {
    final next = nextWeek.next;
    return next == null ? null : next.from - points();
  }
}

/// A made-up name from two fixed word lists and a number, such as "Patient Lantern 27".
/// Nobody types a name, so nobody shows a real one and there is nothing to moderate.
class Nickname {
  const Nickname(this.first, this.second, this.number);

  factory Nickname.random([Random? random]) {
    final r = random ?? Random();
    return Nickname(
      r.nextInt(_first.length),
      r.nextInt(_second.length),
      1 + r.nextInt(99),
    );
  }

  /// Throws a [FormatException] on anything [toJson] could not have written.
  factory Nickname.fromJson(Object? json) {
    if (json case [final int a, final int b, final int n]
        when a >= 0 && a < _first.length && b >= 0 && b < _second.length) {
      return Nickname(a, b, n);
    }
    throw FormatException('Not a nickname: $json');
  }

  final int first;
  final int second;
  final int number;

  List<int> toJson() => [first, second, number];

  @override
  String toString() => '${_first[first]} ${_second[second]} $number';

  /// Words in each list.
  static int get words => _first.length;

  // Other phones look names up by position: never remove, change or reorder a word.
  static const _first = [
    'Patient', 'Curious', 'Steady', 'Quiet', 'Bright', 'Careful', //
    'Calm', 'Early', 'Gentle', 'Keen', 'Lively', 'Mellow',
    'Nimble', 'Open', 'Polished', 'Ready', 'Silver', 'Swift',
    'Thoughtful', 'Warm', 'Amber', 'Azure', 'Clear', 'Crisp',
    'Daring', 'Distant', 'Earnest', 'Golden', 'Hidden', 'Humble',
    'Indigo', 'Kind', 'Lasting', 'Merry', 'Northern', 'Pearl',
    'Sturdy', 'Sunny', 'Violet', 'Western',
  ];
  static const _second = [
    'Lantern', 'Compass', 'Harbour', 'Bridge', 'River', 'Lamp', //
    'Tile', 'Arch', 'Astrolabe', 'Book', 'Candle', 'Canyon',
    'Caravan', 'Cloud', 'Comet', 'Courtyard', 'Dune', 'Fountain',
    'Garden', 'Gate', 'Horizon', 'Inkwell', 'Island', 'Kite',
    'Ladder', 'Library', 'Map', 'Meadow', 'Mosaic', 'Mountain',
    'Page', 'Path', 'Pen', 'Sail', 'Spring', 'Star',
    'Stone', 'Tower', 'Valley', 'Window',
  ];
}

/// One line of a list: who, which place and how many points.
class Standing {
  const Standing({
    required this.place,
    required this.name,
    required this.points,
    this.league,
    this.you = false,
  });

  factory Standing.fromJson(Map<String, dynamic> j) => Standing(
    place: j['place'] as int,
    name: Nickname.fromJson(j['name']),
    points: j['points'] as int,
    league: j['league'] == null ? null : League.values[j['league'] as int],
    you: j['you'] == true,
  );

  final int place;
  final Nickname name;
  final int points;

  /// Given in the league's own list, not in a private group.
  final League? league;
  final bool you;
}

/// The lists the server sent back.
class Standings {
  const Standings({
    this.league,
    this.wide = false,
    this.board = const [],
    this.groups = const {},
  });

  factory Standings.fromJson(Map<String, dynamic> j) {
    List<Standing> board(Object? rows) => [
      for (final row in (rows as List?) ?? const [])
        Standing.fromJson(row as Map<String, dynamic>),
    ];
    return Standings(
      league: j['league'] == null ? null : League.values[j['league'] as int],
      wide: j['wide'] == true,
      board: board(j['board']),
      groups: {
        for (final g in ((j['groups'] as List?) ?? const []).cast<Map>())
          g['code'] as String: board(g['board']),
      },
    );
  }

  /// The league the learner is ranked in this week; null when only in groups.
  final League? league;

  /// Whether [board] also holds people from other leagues, because this one has few.
  final bool wide;
  final List<Standing> board;

  /// Private groups by their code.
  final Map<String, List<Standing>> groups;
}
