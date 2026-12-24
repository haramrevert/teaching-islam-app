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

/// A line made of straight pieces. It leads from [from] (null: the subject itself) to [to]
/// (null: it only carries the map on to the next chapter).
class MapEdge {
  const MapEdge(this.points, {this.from, this.to});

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

/// A chapter's topics in rows: a topic stands below the ones it builds on, at most three
/// side by side, and the chapter test comes last.
List<List<String>> chapterRows(BranchLook chapter) {
  final byId = {for (final t in chapter.topics) t.id: t};
  final rank = <String, int>{};
  int rankOf(String id, Set<String> seen) {
    if (rank[id] case final known?) return known;
    if (!seen.add(id)) return 0;
    var r = 0;
    for (final p in byId[id]!.buildsOn) {
      if (byId.containsKey(p)) r = math.max(r, 1 + rankOf(p, seen));
    }
    return rank[id] = r;
  }

  final rows = <int, List<String>>{};
  for (final t in chapter.topics) {
    (rows[rankOf(t.id, {})] ??= []).add(t.id);
  }
  return [
    for (final r in rows.keys.toList()..sort())
      // Four are nicer as two and two than as three and one.
      for (final n in [rows[r]!.length == 4 ? 2 : 3])
        for (var i = 0; i < rows[r]!.length; i += n)
          rows[r]!.sublist(i, math.min(i + n, rows[r]!.length)),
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

    /// Down, then at 45 degrees to the side, or the other way round.
    List<Offset> bend(Offset a, Offset b) {
      final side = (b.dx - a.dx).abs();
      return side == 0
          ? [a, b]
          : a.dx == 0
          ? [a, Offset(0, b.dy - side), b]
          : [a, Offset(a.dx, b.dy - side), b];
    }

    void addChapter(int index, BranchLook b) {
      final box = chapterHeight(b.title);
      final top = y;
      y += clear + 12 + box / 2;
      edges.add(MapEdge([Offset(0, top), Offset(0, y)]));
      chapters.add(ChapterLabel(b.title, Offset(0, y)));
      clear = box / 2 + 8;
      final byId = {for (final t in b.topics) t.id: t};
      var last = <MapNode>[];
      for (final row in chapterRows(b)) {
        final xs = switch (row.length) {
          1 => const [0.0],
          2 => const [-92.0, 92.0],
          _ => const [-122.0, 0.0, 122.0],
        };
        final w = switch (row.length) {
          1 => 220.0,
          2 => 168.0,
          _ => 114.0,
        };
        final from = last.isEmpty
            ? [Offset(0, y)]
            : [for (final n in last) n.at];
        // Room for the names above, and for lines at 45 degrees.
        final slant =
            last.length > 1 && row.length > 1 && last.length == row.length
            ? 0.0
            : math.max(xs.last, last.isEmpty ? 0 : last.last.at.dx);
        y += math.max(clear + topicRadius + 14, slant + topicRadius);
        final now = [
          for (final (i, id) in row.indexed)
            topic(index, byId[id]!, xs[i], y, w),
        ];
        for (final n in now) {
          if (last.isEmpty) {
            edges.add(MapEdge(bend(from.single, n.at), to: n));
          } else if (now.length > 1 && last.length > 1) {
            final p = last.reduce(
              (a, c) => (a.at.dx - n.at.dx).abs() <= (c.at.dx - n.at.dx).abs()
                  ? a
                  : c,
            );
            edges.add(MapEdge(bend(p.at, n.at), from: p, to: n));
          } else {
            for (final p in last) {
              edges.add(MapEdge(bend(p.at, n.at), from: p, to: n));
            }
          }
        }
        clear = below(now);
        last = now;
      }
      if (b.test case final test?) {
        y += math.max(clear + 32, last.last.at.dx + 22);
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
          edges.add(MapEdge(bend(p.at, n.at), from: p, to: n));
        }
        clear = below([n]);
        last = [n];
      }
      // Rows of two or three come together again before the map goes on.
      if (last.length > 1 && index < branches.length - 1) {
        final join = y + math.max(clear + 10, last.last.at.dx);
        for (final p in last) {
          edges.add(MapEdge(bend(p.at, Offset(0, join)), from: p));
        }
        y = join;
        clear = 0;
      }
    }

    /// Chapters of a single topic stand to the left and right of the line.
    void addSingles(List<(int, BranchLook)> singles) {
      for (var i = 0; i < singles.length; i += 2) {
        final pair = singles.sublist(i, math.min(i + 2, singles.length));
        const x = 96.0;
        final fork = y + clear + (y == 0 ? 6 : 14);
        edges.add(MapEdge([Offset(0, y), Offset(0, fork)]));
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
  });

  final String id;
  final String title;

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
          for (final r in chapterRows(b)) [for (final id in r) byId[id]],
          if (b.test != null) [null],
        ];
        final step = math.min(
          52.0,
          (ring - 46 - 78) / math.max(1, rows.length - 1),
        );
        var last = <(MapNode, double, double)>[];
        for (final (k, r) in rows.indexed) {
          final u = 78 + k * step;
          final now = [
            for (final (j, t) in r.indexed)
              () {
                final v = (j - (r.length - 1) / 2) * 46;
                return (node(i, t, b.test, place(u, v)), u, v);
              }(),
          ];
          for (final (n, u2, v2) in now) {
            out.add(n);
            if (last.isEmpty) {
              lines.add(
                MapEdge([
                  Offset.zero,
                  place(math.max(24, u2 - v2.abs()), 0),
                  n.at,
                ], to: n),
              );
            }
            for (final (p, u1, v1) in last) {
              if (now.length > 1 && last.length > 1 && v1 != v2) continue;
              final half = math.max(0, (u2 - u1 - (v2 - v1).abs()) / 2);
              lines.add(
                MapEdge(
                  [p.at, place(u1 + half, v1), place(u2 - half, v2), n.at],
                  from: p,
                  to: n,
                ),
              );
            }
          }
          last = now;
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
