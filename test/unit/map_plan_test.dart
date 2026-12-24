import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/game/skill_tree_view.dart';
import 'package:teaching_islam/features/map/map_moment.dart';
import 'package:teaching_islam/features/map/map_plan.dart';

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
    'the main map shows every subject and topic, and none on another',
    () async {
      final plan = MainPlan([
        for (final (tree, branches) in await _subjects())
          MapSubject(
            id: tree.id,
            title: tree.title,
            short: tree.title,
            color: tree.color,
            branches: branches,
            progress: 0,
          ),
      ]);
      expect(plan.core?.id, MainPlan.coreId);
      expect(plan.subjects, hasLength(15));
      final all = [for (final l in plan.nodes.values) ...l];
      expect(all.where((n) => !n.isTest).length, greaterThan(100));
      for (final n in all) {
        expect(n.at.distance, lessThan(MainPlan.outer + 1), reason: n.id);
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
      expect(plan.links, isNotEmpty);
      expect(plan.links.any((l) => l.from == l.to), isFalse);
    },
  );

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
