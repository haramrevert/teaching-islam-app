import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../game/game_store.dart';
import '../game/skill_tree.dart';
import '../game/skill_tree_view.dart';
import '../game/trees_screen.dart';
import '../map/subject_map.dart';

/// A piece of the knowledge map around the learner's next lesson, for the start screen of a
/// look that begins with the map. It is only looked at: a tap opens the subject's own map.
class MapWindow extends StatelessWidget {
  const MapWindow({super.key, required this.lessonId});

  /// The next lesson on the learner's path.
  final String lessonId;

  /// The subject whose map has [lessonId], or null when there is no map to show. Without the
  /// game layer there is none in the app either.
  static TreeDef? treeOf(BuildContext context, String lessonId) {
    if (GameScope.shownOf(context) == null) return null;
    final section = ContentScope.of(context).sectionOfLesson(lessonId);
    return TreesScope.maybeOf(context)?.all
        .where((t) => t.id == section.id && t.topic(lessonId) != null)
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final tree = treeOf(context, lessonId);
    if (tree == null) return const SizedBox.shrink();
    final progress = TreeProgress(context, tree);
    final c = AppColors.of(context);
    // Low enough that the next lesson's button is on the first screen of a small phone.
    // Larger text needs more room below the topic for its name.
    // A phone held sideways is low, but draws the map larger.
    final screen = MediaQuery.sizeOf(context);
    final height =
        (screen.width > screen.height ? 210.0 : screen.height * 0.28).clamp(
          160.0,
          240.0,
        ) *
        (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1.0, 1.5);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label:
            'Map of ${tree.title}. ${progress.passed} of ${progress.total} '
            'topics passed. Open the map',
        excludeSemantics: true,
        onTap: () => _open(context, tree),
        child: Material(
          color: c.canvas,
          shape: RoundedRectangleBorder(
            borderRadius: AppLook.of(context).round(16),
            side: BorderSide(color: c.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _open(context, tree),
            child: SizedBox(
              height: height,
              child: IgnorePointer(
                child: SubjectMap(
                  // Begins anew at the next lesson. What was passed is celebrated where
                  // it was passed, not a second time here.
                  key: ValueKey((lessonId, progress.passed)),
                  color: tree.color,
                  branches: _withNextOpen(progress.branches),
                  nextId: lessonId,
                  onTopic: (_) {},
                  onBranchTest: (_) {},
                  buttons: false,
                  excerpt: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The path may lead to a lesson before the ones the map puts first are passed. A lock on
  /// the very lesson the button below opens would say the opposite of the button.
  List<BranchLook> _withNextOpen(List<BranchLook> branches) => [
    for (final b in branches)
      BranchLook(
        title: b.title,
        topics: [
          for (final t in b.topics)
            t.id == lessonId && t.state == TopicState.locked
                ? TopicLook(
                    id: t.id,
                    title: t.title,
                    state: TopicState.open,
                    read: t.read,
                    buildsOn: t.buildsOn,
                    links: t.links,
                  )
                : t,
        ],
        test: b.test,
        topicsLeft: b.topicsLeft,
      ),
  ];

  static void _open(BuildContext context, TreeDef tree) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TreeScreen(treeId: tree.id)),
    ),
  );
}
