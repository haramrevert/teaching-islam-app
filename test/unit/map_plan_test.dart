import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/game/skill_tree_view.dart';
import 'package:teaching_islam/features/map/map_moment.dart';
import 'package:teaching_islam/features/map/map_plan.dart';
import 'package:teaching_islam/features/memorize/memorize_progress.dart';

/// The real subjects, with nothing passed yet.
Future<List<(TreeDef, List<BranchLook>)>> _subjects() async {
  final content = ContentRepository();
  await content.load();
  return [
    for (final tree in (await SkillTrees.load(content)).all)
      (
        tree,
        [
          for (final b in tree.branches)
            BranchLook(
              title: b.title,
              topics: [
                for (final t in b.topics)
                  TopicLook(
                    id: t.id,
                    title: t.title,
                    state: t.written ? TopicState.open : TopicState.planned,
                    buildsOn: tree.before(t.id).toList(),
                    links: [
                      for (final id in t.links)
                        TopicLink(
                          topicId: id,
                          treeId: content.sectionOfLesson(id).id,
                          subject: '',
                        ),
                    ],
                  ),
              ],
              test: b.written.length < 2 ? null : BranchTestState.locked,
              topicsLeft: b.written.length,
            ),
        ],
      ),
  ];
}

List<MapSubject> _mapSubjects(List<(TreeDef, List<BranchLook>)> all) => [
  for (final (tree, branches) in all)
    MapSubject(
      id: tree.id,
      title: tree.title,
      short: tree.title,
      color: tree.color,
      branches: branches,
      progress: 0,
    ),
];

SubjectPlan _plan(List<BranchLook> branches, {double lines = 3}) => SubjectPlan(
  branches,
  labelHeight: (_, _) => lines * 17,
  chapterHeight: (_) => 34,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every topic has its own place on its subject\'s map', () async {
    for (final (tree, branches) in await _subjects()) {
      // Three lines a name, and the five that large text can need.
      for (final lines in [3.0, 5.0]) {
        final plan = _plan(branches, lines: lines);
        expect(
          {
            for (final n in plan.nodes)
              if (!n.isTest) n.id,
          },
          {
            for (final b in tree.branches)
              for (final t in b.topics) t.id,
          },
          reason: tree.id,
        );
        final boxes = [
          for (final n in plan.nodes)
            Rect.fromLTRB(
              n.at.dx - n.labelWidth / 2,
              n.at.dy - n.radius,
              n.at.dx + n.labelWidth / 2,
              n.at.dy + n.radius + (n.isTest ? 1 : lines) * 17,
            ),
        ];
        for (var i = 0; i < boxes.length; i++) {
          expect(plan.bounds.left, lessThanOrEqualTo(boxes[i].left));
          expect(plan.bounds.right, greaterThanOrEqualTo(boxes[i].right));
          expect(plan.bounds.bottom, greaterThan(boxes[i].bottom));
          for (var j = i + 1; j < boxes.length; j++) {
            expect(
              boxes[i].overlaps(boxes[j]),
              isFalse,
              reason: '${plan.nodes[i].id} covers ${plan.nodes[j].id}',
            );
          }
        }
      }
    }
  });

  test(
    'a topic stands below the ones of its chapter that it builds on',
    () async {
      for (final (_, branches) in await _subjects()) {
        final plan = _plan(branches);
        final at = {for (final n in plan.nodes) n.id: n};
        for (final b in branches) {
          for (final t in b.topics) {
            for (final p in t.buildsOn) {
              if (at[p]!.chapter != at[t.id]!.chapter) continue;
              expect(at[p]!.at.dy, lessThan(at[t.id]!.at.dy), reason: t.id);
            }
          }
        }
      }
    },
  );

  test(
    'a line between two topics means that one builds on the other',
    () async {
      final subjects = await _subjects();
      final main = MainPlan(_mapSubjects(subjects));
      for (final (tree, branches) in subjects) {
        final buildsOn = {
          for (final b in branches)
            for (final t in b.topics) t.id: t.buildsOn,
        };
        final plan = _plan(branches);
        for (final e in [...plan.edges, ...main.edges[tree.id]!]) {
          if (e.plain || e.from == null || e.to == null || e.to!.isTest) {
            continue;
          }
          expect(
            buildsOn[e.to!.id],
            contains(e.from!.id),
            reason: '${e.from!.id} - ${e.to!.id}',
          );
        }
        // And none is missing within a chapter.
        for (final b in branches) {
          final here = {for (final t in b.topics) t.id};
          for (final t in b.topics) {
            for (final p in t.buildsOn.where(here.contains)) {
              expect(
                plan.edges.where((e) => e.from?.id == p && e.to?.id == t.id),
                hasLength(1),
                reason: '$p - ${t.id}',
              );
            }
            expect(plan.edges.where((e) => e.to?.id == t.id), isNotEmpty);
          }
        }
      }
    },
  );

  test('no line runs through a name or a topic it has no part in', () async {
    // The real subjects, and chapters as tangled as they can get.
    final random = math.Random(7);
    final made = [
      for (var i = 0; i < 60; i++)
        [
          BranchLook(
            title: 'Made up $i',
            topics: [
              for (var t = 0; t < 4 + i % 9; t++)
                TopicLook(
                  id: '$t',
                  title: '$t',
                  state: TopicState.open,
                  buildsOn: [
                    for (var p = 0; p < t; p++)
                      if (random.nextInt(4) == 0) '$p',
                  ],
                ),
            ],
            test: BranchTestState.locked,
            topicsLeft: 1,
          ),
        ],
    ];
    for (final branches in [
      for (final (_, b) in await _subjects()) b,
      ...made,
    ]) {
      final plan = _plan(branches);
      for (final n in plan.nodes) {
        final name = Rect.fromLTRB(
          n.at.dx - n.labelWidth / 2,
          n.at.dy + n.radius,
          n.at.dx + n.labelWidth / 2,
          n.at.dy + n.radius + (n.isTest ? 1 : 3) * 17,
        ).deflate(1);
        final self = Rect.fromCircle(center: n.at, radius: n.radius - 3);
        for (final e in plan.edges) {
          for (var i = 1; i < e.points.length; i++) {
            final a = e.points[i - 1], b = e.points[i];
            for (var k = 0; k <= 40; k++) {
              final at = Offset.lerp(a, b, k / 40)!;
              final reason =
                  '${branches.first.title}: ${e.from?.id} - ${e.to?.id} at ${n.id}';
              expect(name.contains(at), isFalse, reason: reason);
              if (e.to != n) {
                expect(self.contains(at), isFalse, reason: reason);
              }
            }
          }
        }
      }
      // A heading stands clear of the names too.
      for (final c in plan.chapters) {
        final heading = Rect.fromCenter(center: c.at, width: 270, height: 34);
        for (final n in plan.nodes) {
          final whole = Rect.fromLTRB(
            n.at.dx - n.labelWidth / 2,
            n.at.dy - n.radius,
            n.at.dx + n.labelWidth / 2,
            n.at.dy + n.radius + (n.isTest ? 1 : 3) * 17,
          );
          expect(
            heading.overlaps(whole),
            isFalse,
            reason: '${c.title} covers ${n.id}',
          );
        }
      }
      // Two lines may share a piece only if they start or end at the same topic, or nobody
      // could tell which leads where.
      Iterable<(Offset, Offset)> pieces(MapEdge e) => [
        for (var i = 1; i < e.points.length; i++)
          (e.points[i - 1], e.points[i]),
      ];
      final lines = plan.edges.where((e) => !e.plain && e.to != null).toList();
      for (final (i, e) in lines.indexed) {
        for (final f in lines.skip(i + 1)) {
          if (e.from == f.from || e.to == f.to) continue;
          for (final (a, b) in pieces(e)) {
            for (final (c, d) in pieces(f)) {
              for (final level in [true, false]) {
                double along(Offset o) => level ? o.dx : o.dy;
                double across(Offset o) => level ? o.dy : o.dx;
                if ((across(a) - across(b)).abs() > 0.1) continue;
                if ((across(c) - across(d)).abs() > 0.1) continue;
                if ((across(a) - across(c)).abs() > 4) continue;
                final shared =
                    math.min(
                      math.max(along(a), along(b)),
                      math.max(along(c), along(d)),
                    ) -
                    math.max(
                      math.min(along(a), along(b)),
                      math.min(along(c), along(d)),
                    );
                expect(
                  shared,
                  lessThan(1),
                  reason:
                      '${branches.first.title}: ${e.from?.id} - ${e.to?.id} and '
                      '${f.from?.id} - ${f.to?.id}',
                );
              }
            }
          }
        }
      }
    }
  });

  /// No topic lies outside the map or on another, and no line touches a topic that it does
  /// not lead to or come from.
  void expectClear(MainPlan plan) {
    final all = [for (final l in plan.nodes.values) ...l];
    for (final n in all) {
      expect(n.at.distance, lessThan(plan.outer), reason: n.id);
    }
    for (var i = 0; i < all.length; i++) {
      for (var j = i + 1; j < all.length; j++) {
        expect(
          (all[i].at - all[j].at).distance,
          greaterThan(all[i].radius + all[j].radius),
          reason: '${all[i].id} touches ${all[j].id}',
        );
      }
    }
    // No line touches a topic that it does not lead to or come from.
    for (final e in [for (final l in plan.edges.values) ...l]) {
      for (final n in all) {
        if (n == e.from || n == e.to) continue;
        for (var i = 1; i < e.points.length; i++) {
          for (var k = 0; k <= 60; k++) {
            expect(
              (Offset.lerp(e.points[i - 1], e.points[i], k / 60)! - n.at)
                  .distance,
              greaterThan(n.radius),
              reason: '${e.from?.id} - ${e.to?.id} runs through ${n.id}',
            );
          }
        }
      }
    }
  }

  test(
    'the main map shows every subject and topic, and none on another',
    () async {
      final plan = MainPlan(_mapSubjects(await _subjects()));
      expect(plan.core?.id, MainPlan.coreId);
      expect(plan.subjects, hasLength(15));
      expect(plan.nodes.values.expand((l) => l).length, greaterThan(100));
      expectClear(plan);
      expect(plan.links, isNotEmpty);
      expect(plan.links.any((l) => l.from == l.to), isFalse);
    },
  );

  test('the main map has room for many more lessons', () async {
    final now = _mapSubjects(await _subjects());
    for (final times in [2, 3]) {
      for (final grown in [null, 'fiqh']) {
        expectClear(
          MainPlan([
            for (final s in now)
              if (s.id == MainPlan.coreId || grown != null && s.id != grown)
                s
              else
                MapSubject(
                  id: s.id,
                  title: s.title,
                  short: s.short,
                  color: s.color,
                  progress: s.progress,
                  branches: [
                    for (var i = 0; i < times; i++)
                      for (final b in s.branches)
                        BranchLook(
                          title: b.title,
                          test: b.test,
                          topicsLeft: b.topicsLeft,
                          topics: [
                            for (final t in b.topics)
                              TopicLook(
                                id: '${t.id}-$i',
                                title: t.title,
                                state: t.state,
                              ),
                          ],
                        ),
                  ],
                ),
          ]),
        );
      }
    }
  });

  test('the whole map holds every topic, also of a wide subject', () {
    final suras = memorizeTree();
    final plan = MainPlan([
      MapSubject(
        id: suras.id,
        title: suras.title,
        short: suras.title,
        color: suras.color,
        progress: 0,
        branches: [
          for (final b in suras.branches)
            BranchLook(
              title: b.title,
              topics: [
                for (final t in b.topics)
                  TopicLook(id: t.id, title: t.title, state: TopicState.open),
              ],
              test: null,
              topicsLeft: b.topics.length,
            ),
        ],
      ),
    ]);
    final all = [for (final l in plan.nodes.values) ...l];
    expect(all, hasLength(114));
    expect(all.any((n) => n.at.distance > 750), isTrue);
    for (final n in all) {
      final room = Rect.fromCircle(center: n.at, radius: n.radius + 10);
      expect(plan.bounds.expandToInclude(room), plan.bounds, reason: n.id);
    }
  });

  test('a subject the map does not know yet still gets a place', () {
    final plan = MainPlan([
      const MapSubject(
        id: 'something-new',
        title: 'New',
        short: 'New',
        color: Color(0xFF1D4ED8),
        branches: [],
        progress: 0,
      ),
    ]);
    expect(plan.hubs.single.subject.id, 'something-new');
  });

  test('a moment starts from still and ends in the finished picture', () async {
    final branches = (await _subjects()).first.$2;
    for (final kind in MomentKind.values) {
      final m = MapMoment(
        _plan(branches),
        branches.first.topics.first.id,
        kind,
      );
      expect(m.fill(0), 0);
      expect(m.open(0), 0);
      expect(m.fill(MapMoment.seconds), 1);
      expect(m.open(MapMoment.seconds), 1);
    }
  });
}
