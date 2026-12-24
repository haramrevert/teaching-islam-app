import 'dart:math' as math;
import 'dart:ui';

import '../game/skill_tree.dart';
import '../game/skill_tree_view.dart';

/// One place on a map: a topic, or a chapter's test.
class MapNode {
  const MapNode({
    required this.id,
    required this.title,
    required this.state,
    required this.at,
    required this.radius,
    this.chapter = 0,
    this.isTest = false,
    this.labelWidth = 0,
    this.words,
  });

  /// A topic's id. For a chapter test, `test:` and the chapter's number.
  final String id;
  final String title;
  final TopicState state;
  final Offset at;
  final double radius;
  final int chapter;
  final bool isTest;

  /// How wide the name under it may be.
  final double labelWidth;

  /// A topic's state in words ([TopicLook.words]).
  final String? words;

  bool get isDone => state == TopicState.passed || state == TopicState.rooted;
  bool get isFaded => state == TopicState.planned || state == TopicState.locked;
}

/// A line made of straight pieces. It leads from [from] (null: the subject or the chapter
/// itself) to [to] (null: it only carries the map on to the next chapter). A line between two
/// topics always means that the second builds on the first, except when it is [plain].
class MapEdge {
  const MapEdge(this.points, {this.from, this.to, this.plain = false});

  /// Only holds a chapter's topics together, so it stays faint.
  final bool plain;

  final List<Offset> points;
  final MapNode? from;
  final MapNode? to;

  bool get isDone => !plain && (to?.isDone ?? false);

  /// Lit once the topic it leads to can be worked on.
  bool get isLit => !plain && (to == null || !to!.isFaded);
}

class ChapterLabel {
  const ChapterLabel(this.title, this.at);

  final String title;
  final Offset at;
}

String testId(int chapter) => 'test:$chapter';

TopicState _testState(BranchTestState s) => switch (s) {
  BranchTestState.locked => TopicState.locked,
  BranchTestState.ready => TopicState.open,
  BranchTestState.passed => TopicState.passed,
};

/// A chapter's topics in rows of three places: left (-1), middle (0) and right (1). A topic
/// stands below the ones it builds on, as straight below them as it can.
List<Map<int, String>> chapterGrid(BranchLook chapter) {
  final ids = [for (final t in chapter.topics) t.id];
  final parents = {
    for (final t in chapter.topics)
      t.id: {
        for (final p in t.buildsOn)
          if (p != t.id && ids.contains(p)) p,
      },
  };
  final place = <String, (int row, int column)>{};
  final rows = <Map<int, String>>[];
  final left = [...ids];
  while (left.isNotEmpty) {
    final ready = left.where((id) => parents[id]!.every(place.containsKey));
    final row = ready.where((id) => parents[id]!.isNotEmpty).take(3).toList();
    final free = ready.where((id) => parents[id]!.isEmpty).toList();
    // Four are nicer as two and two than as three and one.
    final room = row.isEmpty && free.length == 4 && left.length == 4
        ? 2
        : 3 - row.length;
    row.addAll(free.take(room));
    // Two lessons that build on each other are a mistake, but no reason to hang.
    if (row.isEmpty) row.add(left.first);
    left.removeWhere(row.contains);
    row.sort((a, b) => ids.indexOf(a).compareTo(ids.indexOf(b)));

    double cost(List<int> columns) {
      var sum = 0.0;
      if (columns.length == 1 && columns.single != 0) sum += 0.3;
      if (columns.length == 2 && columns.contains(0)) sum += 0.45;
      final lines = <(String, String, int, int)>[];
      for (final (i, id) in row.indexed) {
        for (final p in parents[id]!) {
          final from = place[p]?.$2;
          if (from == null) continue;
          sum += 0.4 * (from - columns[i]).abs();
          lines.add((p, id, from, columns[i]));
        }
        for (var k = 0; k < i; k++) {
          if (columns[k] > columns[i]) sum += 0.1;
        }
      }
      // Lines of different topics must not run into each other.
      for (final (i, a) in lines.indexed) {
        for (final b in lines.skip(i + 1)) {
          if (a.$1 == b.$1 || a.$2 == b.$2) continue;
          if (math.max(math.min(a.$3, a.$4), math.min(b.$3, b.$4)) <=
              math.min(math.max(a.$3, a.$4), math.max(b.$3, b.$4))) {
            sum += 10;
          }
        }
      }
      return sum;
    }

    final best = [
      for (final c in _columns)
        if (c.length == row.length) c,
    ].reduce((a, b) => cost(b) < cost(a) ? b : a);
    for (final (i, id) in row.indexed) {
      place[id] = (rows.length, best[i]);
    }
    rows.add({for (final (i, id) in row.indexed) best[i]: id});
  }
  return rows;
}

const _columns = [
  [0],
  [-1],
  [1],
  [-1, 1],
  [1, -1],
  [-1, 0],
  [0, -1],
  [0, 1],
  [1, 0],
  [-1, 0, 1],
  [-1, 1, 0],
  [0, -1, 1],
  [0, 1, -1],
  [1, -1, 0],
  [1, 0, -1],
];

/// The way of one line in a chapter: down from its topic, along a track to [pass], down past
/// the rows in between, along a track to [drop], and down to the topic it leads to.
class _Way {
  _Way(this.from, this.to, this.firstRow, this.row);

  /// Null: from the chapter's heading.
  final String? from;
  final String to;

  /// The row right below the start, and the row of [to].
  final int firstRow;
  final int row;

  /// It ends beside [to] instead of above it.
  bool get isRail => from == null && row > 0;

  double pass = 0;
  double drop = 0;
  int firstTrack = 0;
  int lastTrack = 0;
}

/// Finds a way for every line of a chapter, so that lines of different topics cross at most
/// and never share a piece. Otherwise nobody could tell which topic builds on which.
class _Routes {
  _Routes(BranchLook chapter) : grid = chapterGrid(chapter) {
    final cell = <String, (int, int)>{
      for (final (r, row) in grid.indexed)
        for (final MapEntry(:key, :value) in row.entries) value: (r, key),
    };
    for (final t in chapter.topics) {
      final (row, _) = cell[t.id]!;
      final parents = {
        for (final p in t.buildsOn)
          if (cell[p] case (final r, _) when r < row) p,
      };
      if (parents.isEmpty) ways.add(_Way(null, t.id, 0, row));
      for (final p in parents) {
        ways.add(_Way(p, t.id, cell[p]!.$1 + 1, row));
      }
    }
    // Without lines that pass a row, the names may be wide.
    roomy =
        ways.every((w) => w.firstRow == w.row) &&
        grid.every((r) => r.containsKey(0) ? r.length == 1 : r.length == 2);
    side = roomy ? 94 : 124;
    double x(String id) => cell[id]!.$2 * side;

    // First where each line passes the rows in between.
    final lanes = <(String?, double, int, int)>[];
    for (final w in [
      ...ways,
    ]..sort((a, b) => (a.isRail ? 0 : 1).compareTo(b.isRail ? 0 : 1))) {
      final to = x(w.to), from = w.from == null ? 0.0 : x(w.from!);
      w.pass = to;
      if (w.firstRow == w.row) continue;
      final near = to != 0 ? to.sign : (from != 0 ? from.sign : -1.0);
      final places = [
        if (w.isRail)
          near * 62
        else ...[
          for (final c in {to, from, 0.0, side, -side})
            if (_isFree((c / side).round(), w.firstRow, w.row)) ...[
              // Straight down only where no line of another topic starts or ends.
              if ((c == from ||
                      !_isTaken((c / side).round(), w.firstRow - 1)) &&
                  (c == to || !_isTaken((c / side).round(), w.row)))
                c,
              c + 16,
              c - 16,
              c + 24,
              c - 24,
            ],
          for (final s in [near, -near]) ...[s * 62, s * 54, s * 70],
        ],
        // There is always room further out.
        for (var i = 0; i < ways.length; i++) ...[
          near * (182 + 8.0 * i),
          -near * (182 + 8.0 * i),
        ],
      ];
      w.pass = places.firstWhere(
        (p) => lanes.every(
          (l) =>
              l.$1 == w.from ||
              (l.$2 - p).abs() > 5 ||
              l.$3 > w.row ||
              l.$4 < w.firstRow,
        ),
      );
      lanes.add((w.from, w.pass, w.firstRow, w.row));
      half = math.max(half, w.pass.abs() + 6);
    }

    // Then where it comes down on its topic: beside the middle if a line of another topic
    // starts there.
    for (final w in ways) {
      final to = x(w.to);
      final above = w.row == 0 ? null : grid[w.row - 1][cell[w.to]!.$2];
      final other =
          above != null && above != w.from && ways.any((o) => o.from == above);
      final from = w.firstRow == w.row
          ? (w.from == null ? 0.0 : x(w.from!))
          : w.pass;
      w.drop = other && !w.isRail ? to + (from > to ? 9 : -9) : to;
      if (w.firstRow == w.row) w.pass = w.drop;
    }

    // Last the tracks between the rows: one for each topic that has to go sideways.
    _tracks = List.filled(grid.length, 1);
    for (var r = 0; r < grid.length; r++) {
      final spans = <String?, (double, double)>{};
      void span(String? id, double a, double b) {
        final (lo, hi) = spans[id] ?? (a, a);
        spans[id] = (
          math.min(lo, math.min(a, b)),
          math.max(hi, math.max(a, b)),
        );
      }

      for (final w in ways) {
        if (w.firstRow == r) {
          span(w.from, w.from == null ? 0 : x(w.from!), w.pass);
        }
        if (w.row == r && !w.isRail) span(w.from, w.pass, w.drop);
      }
      spans.removeWhere((_, s) => s.$2 - s.$1 < 0.1);
      final order = spans.keys.toList()
        ..sort(
          (a, b) => (spans[a]!.$2 - spans[a]!.$1).compareTo(
            spans[b]!.$2 - spans[b]!.$1,
          ),
        );
      final track = <String?, int>{};
      for (final id in order) {
        var t = 0;
        while (track.entries.any(
          (e) =>
              e.value == t &&
              spans[e.key]!.$1 < spans[id]!.$2 + 14 &&
              spans[id]!.$1 < spans[e.key]!.$2 + 14,
        )) {
          t++;
        }
        track[id] = t;
        _tracks[r] = math.max(_tracks[r], t + 1);
      }
      for (final w in ways) {
        if (w.firstRow == r) w.firstTrack = track[w.from] ?? 0;
        if (w.row == r) w.lastTrack = track[w.from] ?? 0;
      }
    }
  }

  static const trackGap = 9.0;

  final List<Map<int, String>> grid;
  final List<_Way> ways = [];
  late final bool roomy;

  /// How far the left and right topics stand from the middle.
  late final double side;
  double half = 0;
  late final List<int> _tracks;

  int tracksAbove(int row) => _tracks[row];

  double nameWidth(int column) => roomy ? (column == 0 ? 220 : 168) : 100;

  bool _isTaken(int column, int row) =>
      grid.elementAtOrNull(row)?.containsKey(column) ?? false;

  bool _isFree(int column, int from, int to) =>
      [for (var r = from; r < to; r++) r].every((r) => !_isTaken(column, r));
}

/// The same way with its corners cut at 45 degrees.
List<Offset> _cut(List<Offset> way) {
  final p = [
    for (final (i, a) in way.indexed)
      if (i == 0 || (a - way[i - 1]).distance > 0.01) a,
  ];
  return [
    for (final (i, a) in p.indexed)
      if (i == 0 || i == p.length - 1)
        a
      else
        for (final b in [p[i - 1], p[i + 1]])
          a +
              (b - a) /
                  (b - a).distance *
                  math.min(
                    12,
                    math.min(
                      (p[i - 1] - a).distance / 2,
                      (p[i + 1] - a).distance / 2,
                    ),
                  ),
  ];
}

/// The map of one subject. It runs downwards from the subject's own circle at (0, 0), is
/// [width] wide, and every topic has room for its name.
class SubjectPlan {
  SubjectPlan._(
    this.nodes,
    this.edges,
    this.chapters,
    this.bottom,
    this.above,
    this.half,
  );

  /// [labelHeight] measures a name that may be as wide as the second argument.
  factory SubjectPlan(
    List<BranchLook> branches, {
    required double Function(String text, double width) labelHeight,
    required double Function(String text) chapterHeight,
    double above = 0,
  }) {
    final nodes = <MapNode>[];
    final edges = <MapEdge>[];
    final chapters = <ChapterLabel>[];
    var y = 0.0;
    var clear = hubRadius + 14; // what has to stay free below y

    MapNode topic(int chapter, TopicLook t, double x, double at, double w) {
      final n = MapNode(
        id: t.id,
        title: t.title,
        state: t.state,
        at: Offset(x, at),
        radius: topicRadius,
        chapter: chapter,
        labelWidth: w,
        words: t.words,
      );
      nodes.add(n);
      return n;
    }

    double below(Iterable<MapNode> row) => row
        .map(
          (n) =>
              (n.isTest ? n.radius * 0.8 : n.radius) +
              labelGap +
              labelHeight(n.title, n.labelWidth),
        )
        .fold(0, math.max);

    // Where a topic's name ends. Its lines go on from there, so none crosses it.
    Offset foot(MapNode n) => n.at + Offset(0, below([n]) + 5);

    // Where the line in the middle may go on.
    var trunk = hubRadius;
    var half = width / 2;

    void addChapter(int index, BranchLook b) {
      final box = chapterHeight(b.title);
      final from = trunk;
      y += clear + 16 + box / 2;
      edges.add(MapEdge([Offset(0, from), Offset(0, y)], plain: true));
      chapters.add(ChapterLabel(b.title, Offset(0, y)));
      final head = Offset(0, y + box / 2);
      clear = box / 2;

      final routes = _Routes(b);
      final byId = {for (final t in b.topics) t.id: t};
      final placed = <String, MapNode>{};
      final levels =
          <List<double>>[]; // the heights of the lines above each row
      var last = <MapNode>[];
      for (final (r, row) in routes.grid.indexed) {
        final first = y + clear + 14;
        final tracks = routes.tracksAbove(r);
        levels.add([
          for (var i = 0; i < tracks; i++) first + i * _Routes.trackGap,
        ]);
        y = levels.last.last + 16 + topicRadius;
        last = [
          for (final MapEntry(key: column, value: id) in row.entries)
            placed[id] = topic(
              index,
              byId[id]!,
              column * routes.side,
              y,
              routes.nameWidth(column),
            ),
        ];
        clear = below(last) + 5;
      }
      for (final way in routes.ways) {
        final to = placed[way.to]!;
        final a = way.from == null ? null : placed[way.from];
        final start = a == null ? head : foot(a);
        final firstLevel = levels[way.firstRow][way.firstTrack];
        final lastLevel = levels[way.row][way.lastTrack];
        edges.add(
          MapEdge(
            _cut([
              start,
              Offset(start.dx, firstLevel),
              Offset(way.pass, firstLevel),
              if (way.isRail) ...[
                // Beside the topic, and then straight to it.
                Offset(way.pass, to.at.dy),
                Offset(
                  to.at.dx + (way.pass > to.at.dx ? 1 : -1) * topicRadius,
                  to.at.dy,
                ),
              ] else ...[
                Offset(way.pass, lastLevel),
                Offset(way.drop, lastLevel),
                Offset(
                  way.drop,
                  to.at.dy - (way.drop == to.at.dx ? topicRadius : 24),
                ),
              ],
            ]),
            from: a,
            to: to,
          ),
        );
      }
      half = math.max(half, routes.half);
      if (b.test case final test?) {
        final level = y + clear + 14;
        y = level + 14 + 18;
        final n = MapNode(
          id: testId(index),
          title: 'Chapter test',
          state: _testState(test),
          at: Offset(0, y),
          radius: 22,
          chapter: index,
          isTest: true,
          labelWidth: 220,
        );
        nodes.add(n);
        for (final p in last) {
          edges.add(
            MapEdge(
              _cut([
                foot(p),
                Offset(p.at.dx, level),
                Offset(0, level),
                n.at - const Offset(0, 18),
              ]),
              from: p,
              to: n,
            ),
          );
        }
        clear = below([n]) + 5;
        last = [n];
      }
      trunk = y + clear;
      // A row that ends beside the middle comes back to it before the map goes on.
      if (last.any((n) => n.at.dx != 0) && index < branches.length - 1) {
        final join = y + clear + 16;
        for (final p in last) {
          edges.add(
            MapEdge(
              _cut([
                foot(p),
                Offset(p.at.dx, join),
                Offset(0, join),
                Offset(0, join + 10),
              ]),
              from: p,
              plain: true,
            ),
          );
        }
        y = join + 10;
        trunk = y;
        clear = 0;
      }
    }

    /// Chapters of a single topic stand to the left and right of the line.
    void addSingles(List<(int, BranchLook)> singles) {
      for (var i = 0; i < singles.length; i += 2) {
        final pair = singles.sublist(i, math.min(i + 2, singles.length));
        const x = 96.0;
        final fork = y + clear + (y == 0 ? 6 : 14);
        edges.add(MapEdge([Offset(0, trunk), Offset(0, fork)], plain: true));
        y = fork + x;
        final now = [
          for (final (k, (index, b)) in pair.indexed)
            topic(index, b.topics.single, k == 0 ? -x : x, y, 172),
        ];
        for (final n in now) {
          edges.add(MapEdge([Offset(0, fork), n.at], to: n));
        }
        clear = below(now);
        final more = now.last.chapter < branches.length - 1;
        if (more) {
          edges.add(MapEdge([Offset(0, fork), Offset(0, y)], plain: true));
        }
        trunk = y;
      }
    }

    var singles = <(int, BranchLook)>[];
    for (final (i, b) in branches.indexed) {
      if (b.topics.length == 1 && b.test == null) {
        singles.add((i, b));
        continue;
      }
      addSingles(singles);
      singles = [];
      addChapter(i, b);
    }
    addSingles(singles);
    return SubjectPlan._(nodes, edges, chapters, y + clear + 44, above, half);
  }

  static const width = 372.0;
  static const hubRadius = 34.0;
  static const topicRadius = 27.0;
  static const labelGap = 9.0;
  static const top = -hubRadius - 20;

  final List<MapNode> nodes;
  final List<MapEdge> edges;
  final List<ChapterLabel> chapters;
  final double bottom;

  /// Room kept over the subject's circle for its Arabic name.
  final double above;

  /// Half its width: more than usual only if many lines have to pass at the sides.
  final double half;

  Rect get bounds => Rect.fromLTRB(-half, top - above, half, bottom);
}

typedef SubjectTerm = ({String arabic, String transliteration});

/// What the main map needs to know about a subject.
class MapSubject {
  const MapSubject({
    required this.id,
    required this.title,
    required this.short,
    required this.color,
    required this.branches,
    required this.progress,
    this.term,
    this.about = '',
  });

  final String id;
  final String title;

  /// What the subject is, in a sentence.
  final String about;

  /// The subject's Arabic name and its transliteration.
  final SubjectTerm? term;

  /// A name short enough to stand on the map.
  final String short;
  final Color color;
  final List<BranchLook> branches;

  /// From 0 to 1: how much of what is written has been passed.
  final double progress;
}

/// A subject's place on the main map.
class MapHub {
  const MapHub(this.subject, this.at, this.angle);

  final MapSubject subject;
  final Offset at;
  final double angle;
}

/// [to] builds on [from], in [count] topics.
class SubjectLink {
  const SubjectLink(this.from, this.to, this.count);

  final String from;
  final String to;
  final int count;
}

/// The whole map: the basics in the middle, the other subjects on a circle around them, and
/// their topics in straight lanes that fan out from the middle.
class MainPlan {
  MainPlan._(
    this.hubs,
    this.core,
    this.nodes,
    this.edges,
    this.links,
    this.outer,
  );

  factory MainPlan(List<MapSubject> subjects) {
    final core = subjects.where((s) => s.id == coreId).firstOrNull;
    final around = [
      for (final id in _around) ...subjects.where((s) => s.id == id),
      // Subjects added later still get a place.
      ...subjects.where((s) => s.id != coreId && !_around.contains(s.id)),
    ];
    final nodes = <String, List<MapNode>>{};
    final edges = <String, List<MapEdge>>{};

    MapNode node(int chapter, TopicLook? t, BranchTestState? test, Offset at) =>
        MapNode(
          id: t?.id ?? testId(chapter),
          title: t?.title ?? 'Chapter test',
          state: t?.state ?? _testState(test!),
          at: at,
          radius: t == null ? 9 : 12.5,
          chapter: chapter,
          isTest: t == null,
          words: t?.words,
        );

    if (core != null) {
      final out = nodes[core.id] = <MapNode>[];
      final lines = edges[core.id] = <MapEdge>[];
      final arms = core.branches;
      for (final (i, b) in arms.indexed) {
        final turn = -math.pi / 2 + i * 2 * math.pi / arms.length;
        Offset place(double u, double v) => Offset(
          u * math.cos(turn) - v * math.sin(turn),
          u * math.sin(turn) + v * math.cos(turn),
        );
        final byId = {for (final t in b.topics) t.id: t};
        final rows = [
          for (final r in chapterGrid(b))
            [for (final e in r.entries) (e.key, byId[e.value])],
          if (b.test != null) [(0, null)],
        ];
        final step = math.min(
          52.0,
          (ring - 46 - 78) / math.max(1, rows.length - 1),
        );
        final placed = <String, (MapNode, int, int)>{};
        for (final (k, row) in rows.indexed) {
          final u = 78 + k * step;
          for (final (column, t) in row) {
            final n = node(i, t, b.test, place(u, column * 46));
            out.add(n);
            // The test comes after the last row; a topic after what it builds on.
            final before = [
              if (t == null)
                ...placed.values.where((p) => p.$2 == k - 1)
              else
                for (final p in t.buildsOn) ?placed[p],
            ];
            for (final (p, k1, c1) in before) {
              // Through the gap beside a topic that stands in between.
              final u1 = 78 + k1 * step;
              final gap = column != 0
                  ? column * 23.0
                  : c1 < 0
                  ? -23.0
                  : 23.0;
              lines.add(
                MapEdge(
                  [
                    p.at,
                    if (k1 < k - 1) ...[
                      place(u1 + step / 2, gap),
                      place(u - step / 2, gap),
                    ],
                    n.at,
                  ],
                  from: p,
                  to: n,
                ),
              );
            }
            if (before.isEmpty) {
              final gap = column > 0 ? 23.0 : -23.0;
              lines.add(
                MapEdge(
                  [
                    Offset.zero,
                    if (k > 0) ...[place(52, gap), place(u - 23, gap)],
                    n.at,
                  ],
                  to: n,
                  plain: k > 0,
                ),
              );
            }
            if (t != null) placed[t.id] = (n, k, column);
          }
        }
      }
    }

    // Each subject gets a slice as wide as the number of its lanes.
    final lanes = <String, List<List<MapNode Function(Offset)>>>{};
    for (final s in around) {
      final mine = lanes[s.id] = [];
      final chapters = [
        for (final (i, b) in s.branches.indexed)
          <MapNode Function(Offset)>[
            for (final t in b.topics) (at) => node(i, t, null, at),
            if (b.test != null) (at) => node(i, null, b.test, at),
          ],
      ]..sort((a, b) => b.length.compareTo(a.length));
      for (final c in chapters) {
        for (var i = 0; i < c.length; i += _laneLength) {
          final piece = c.sublist(i, math.min(i + _laneLength, c.length));
          final free = mine
              .where((l) => l.length + piece.length <= _laneLength)
              .firstOrNull;
          free == null ? mine.add([...piece]) : free.addAll(piece);
        }
      }
    }
    double need(MapSubject s) => lanes[s.id]!.length * 50.0 + 74;
    final all = around.fold(0.0, (sum, s) => sum + need(s));
    // The angle between two lanes. The more lanes there are, the closer they stand. Only
    // where they would come nearer than 32 to each other do they start further out, so that
    // the map stays as large as it can on a phone however many lessons are added.
    final between = math.min(50 / 452, 50 / math.max(1, all) * 2 * math.pi);
    final further = math.max(0.0, 32 / between - 452);
    final hubs = <MapHub>[];
    if (around.isNotEmpty) {
      var angle = -math.pi / 2 - need(around.first) / all * math.pi;
      for (final s in around) {
        final slice = need(s) / all * 2 * math.pi;
        final turn = angle + slice / 2;
        angle += slice;
        Offset place(double far, [double aside = 0]) =>
            Offset.fromDirection(turn + aside, far);
        final out = nodes[s.id] = <MapNode>[];
        final lines = edges[s.id] = [
          MapEdge([place(ring), place(335)]),
        ];
        hubs.add(MapHub(s, place(362), turn));
        final mine = lanes[s.id]!;
        for (final (i, lane) in mine.indexed) {
          final aside = (i - (mine.length - 1) / 2) * between;
          MapNode? before;
          final buildsOn = {
            for (final b in s.branches)
              for (final t in b.topics) t.id: t.buildsOn,
          };
          for (final (j, make) in lane.indexed) {
            final n = make(place(452 + further + j * 38, aside));
            out.add(n);
            lines.add(
              MapEdge(
                before != null
                    ? [before.at, n.at]
                    : [
                        // Spread out before the first topics, so that no line
                        // touches those of another lane.
                        place(389),
                        place(398 + further),
                        place(434 + further, aside),
                        n.at,
                      ],
                from: before,
                to: n,
                // A chapter's topics stand in one line. Only where one builds on the other
                // is it a line of the map.
                plain:
                    before != null &&
                    !(n.isTest
                        ? before.chapter == n.chapter
                        : buildsOn[n.id]!.contains(before.id)),
              ),
            );
            before = n;
          }
        }
      }
    }

    final counts = <(String, String), int>{};
    for (final s in around) {
      for (final b in s.branches) {
        for (final t in b.topics) {
          for (final l in t.links) {
            if (l.treeId == coreId || l.treeId == s.id) continue;
            final key = (l.treeId, s.id);
            counts[key] = (counts[key] ?? 0) + 1;
          }
        }
      }
    }
    return MainPlan._(
      hubs,
      core,
      nodes,
      edges,
      [
        for (final MapEntry(:key, :value) in counts.entries)
          if (hubs.any((h) => h.subject.id == key.$1))
            SubjectLink(key.$1, key.$2, value),
      ],
      [
        for (final l in nodes.values)
          for (final n in l) n.at.distance + n.radius,
      ].fold(715.0, math.max),
    );
  }

  /// The subject everything else builds on. It stands in the middle.
  static const coreId = 'foundations';
  static const ring = 290.0;
  static const _laneLength = 7;
  static const _around = [
    'aqeedah',
    'sects',
    'tasawwuf',
    'history',
    'sira',
    'hadith-collections',
    'hadith-sciences',
    'fiqh',
    'usul-al-fiqh',
    'tafsir',
    'quranic-sciences',
    'quran',
    'arabic',
    'library',
  ];

  final List<MapHub> hubs;
  final MapSubject? core;

  /// By subject.
  final Map<String, List<MapNode>> nodes;
  final Map<String, List<MapEdge>> edges;
  final List<SubjectLink> links;

  /// How far out the topics reach. It grows with the number of lessons.
  final double outer;

  List<MapSubject> get subjects => [?core, for (final h in hubs) h.subject];

  /// The circle, and what stands out of it: a subject with many lanes, such as the suras to
  /// memorize, is wider than a round edge allows.
  late final Rect bounds = [for (final list in nodes.values) ...list].fold(
    Rect.fromCircle(center: Offset.zero, radius: outer + 35),
    (all, n) => all.expandToInclude(
      Rect.fromCircle(center: n.at, radius: n.radius + 20),
    ),
  );
}
