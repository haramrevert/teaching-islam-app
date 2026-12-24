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

  bool get isDone => to?.isDone ?? false;

  /// Lit once the topic it leads to can be worked on.
  bool get isLit => to == null || !to!.isFaded;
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
/// always [width] wide, and every topic has room for its name.
class SubjectPlan {
  SubjectPlan._(this.nodes, this.edges, this.chapters, this.bottom, this.above);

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

    void addChapter(int index, BranchLook b) {
      final box = chapterHeight(b.title);
      final from = trunk;
      y += clear + 16 + box / 2;
      edges.add(MapEdge([Offset(0, from), Offset(0, y)]));
      chapters.add(ChapterLabel(b.title, Offset(0, y)));
      final head = Offset(0, y + box / 2);
      clear = box / 2;

      final byId = {for (final t in b.topics) t.id: t};
      final grid = chapterGrid(b);
      final rowOf = {
        for (final (r, row) in grid.indexed)
          for (final id in row.values) id: r,
      };
      Iterable<String> parentsOf(String id) =>
          byId[id]!.buildsOn.where((p) => p != id && rowOf.containsKey(p));
      // Without lines that pass a row, the names may be wide.
      final roomy =
          grid.every(
            (r) => r.length == 1
                ? r.containsKey(0)
                : r.length == 2 && !r.containsKey(0),
          ) &&
          grid.indexed.every(
            (r) => r.$2.values.every(
              (id) => parentsOf(id).isEmpty
                  ? r.$1 == 0
                  : parentsOf(id).every((p) => rowOf[p] == r.$1 - 1),
            ),
          );
      final side = roomy ? 94.0 : 124.0;
      final placed = <String, MapNode>{};
      final levels = <double>[]; // the free height above each row
      var last = <MapNode>[];
      for (final (r, row) in grid.indexed) {
        final level = y + clear + (r == 0 ? 14 : 22);
        levels.add(level);
        y = level + 16 + topicRadius;
        final now = [
          for (final MapEntry(key: column, value: id) in row.entries)
            placed[id] = topic(
              index,
              byId[id]!,
              column * side,
              y,
              roomy ? (column == 0 ? 220 : 168) : 110,
            ),
        ];
        for (final n in now) {
          final parents = parentsOf(n.id).where((p) => rowOf[p]! < r).toList();
          final x = n.at.dx;
          for (final p in parents) {
            final a = placed[p]!,
                first = levels.length > rowOf[p]! + 1
                    ? levels[rowOf[p]! + 1]
                    : level;
            // A free column past the rows in between, or else the gap beside one.
            var pass = x;
            if (rowOf[p]! < r - 1) {
              final free = [x, a.at.dx, 0.0, -side, side].where(
                (c) => grid
                    .sublist(rowOf[p]! + 1, r)
                    .every((row) => !row.containsKey((c / side).round())),
              );
              pass = free.isNotEmpty
                  ? free.first
                  : (x != 0 ? x : a.at.dx) < 0
                  ? -_lane
                  : _lane;
            }
            edges.add(
              MapEdge(
                _cut([
                  foot(a),
                  Offset(a.at.dx, first),
                  Offset(pass, first),
                  Offset(pass, level),
                  Offset(x, level),
                  n.at - const Offset(0, topicRadius),
                ]),
                from: a,
                to: n,
              ),
            );
          }
          if (parents.isNotEmpty) continue;
          // It builds on nothing in this chapter, so it hangs from the chapter itself.
          final rail = x > 0 ? _rail : -_rail;
          edges.add(
            MapEdge(
              _cut(
                r == 0
                    ? [
                        head,
                        Offset(0, level),
                        Offset(x, level),
                        n.at - const Offset(0, topicRadius),
                      ]
                    : [
                        head,
                        Offset(0, levels.first),
                        Offset(rail, levels.first),
                        Offset(rail, y),
                        Offset(x + (rail > x ? 1 : -1) * topicRadius, y),
                      ],
              ),
              to: n,
            ),
          );
        }
        clear = below(now) + 5;
        last = now;
      }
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
        edges.add(MapEdge([Offset(0, trunk), Offset(0, fork)]));
        y = fork + x;
        final now = [
          for (final (k, (index, b)) in pair.indexed)
            topic(index, b.topics.single, k == 0 ? -x : x, y, 172),
        ];
        for (final n in now) {
          edges.add(MapEdge([Offset(0, fork), n.at], to: n));
        }
        clear = math.max(0, below(now) - 30);
        final more = now.last.chapter < branches.length - 1;
        if (more) edges.add(MapEdge([Offset(0, fork), Offset(0, y)]));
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
    return SubjectPlan._(nodes, edges, chapters, y + clear + 44, above);
  }

  static const width = 372.0;
  static const hubRadius = 34.0;
  static const topicRadius = 27.0;
  static const labelGap = 9.0;
  static const top = -hubRadius - 20;

  // The gaps between the names, for lines that pass a row.
  static const _rail = 59.0;
  static const _lane = 65.0;

  final List<MapNode> nodes;
  final List<MapEdge> edges;
  final List<ChapterLabel> chapters;
  final double bottom;

  /// Room kept over the subject's circle for its Arabic name.
  final double above;

  Rect get bounds => Rect.fromLTRB(-width / 2, top - above, width / 2, bottom);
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
/// their topics in straight lanes that run outwards.
class MainPlan {
  MainPlan._(this.hubs, this.core, this.nodes, this.edges, this.links);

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
    final hubs = <MapHub>[];
    if (around.isNotEmpty) {
      var angle = -math.pi / 2 - need(around.first) / all * math.pi;
      for (final s in around) {
        final slice = need(s) / all * 2 * math.pi;
        final turn = angle + slice / 2;
        angle += slice;
        Offset place(double u, double v) => Offset(
          u * math.cos(turn) - v * math.sin(turn),
          u * math.sin(turn) + v * math.cos(turn),
        );
        final out = nodes[s.id] = <MapNode>[];
        final lines = edges[s.id] = [
          MapEdge([place(ring, 0), place(335, 0)]),
        ];
        hubs.add(MapHub(s, place(362, 0), turn));
        final mine = lanes[s.id]!;
        for (final (i, lane) in mine.indexed) {
          final v = (i - (mine.length - 1) / 2) * 50;
          MapNode? before;
          final buildsOn = {
            for (final b in s.branches)
              for (final t in b.topics) t.id: t.buildsOn,
          };
          for (final (j, make) in lane.indexed) {
            final u = 452.0 + j * 38;
            final n = make(place(u, v));
            out.add(n);
            lines.add(
              MapEdge(
                before != null
                    ? [before.at, n.at]
                    : [
                        place(389, 0),
                        place(math.max(389, 436 - v.abs()), 0),
                        place(math.max(436, 389 + v.abs()), v),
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
    return MainPlan._(hubs, core, nodes, edges, [
      for (final MapEntry(:key, :value) in counts.entries)
        if (hubs.any((h) => h.subject.id == key.$1))
          SubjectLink(key.$1, key.$2, value),
    ]);
  }

  /// The subject everything else builds on. It stands in the middle.
  static const coreId = 'foundations';
  static const ring = 290.0;
  static const outer = 715.0;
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

  List<MapSubject> get subjects => [?core, for (final h in hubs) h.subject];

  Rect get bounds => Rect.fromCircle(center: Offset.zero, radius: outer + 35);
}
