import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/lesson_screen.dart';
import '../../state/track.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../practice/practice_screen.dart';
import '../skills/skill_store.dart';
import 'check_flow.dart';
import 'checks.dart';
import 'game_store.dart';
import 'skill_tree.dart';
import 'skill_tree_view.dart';
import 'progress_ring.dart';

/// Where the learner stands in one tree.
class TreeProgress {
  TreeProgress(BuildContext context, this.tree)
    : _game = GameScope.maybeOf(context)!,
      _track = TrackScope.of(context),
      _checks = CheckBuilder(
        ContentScope.of(context),
        BankScope.of(context),
        skip: SkillScope.maybeOf(context)?.leavesOut,
      );

  final TreeDef tree;
  final GameStore _game;
  final Track _track;
  final CheckBuilder _checks;

  /// A lesson without any question is met by reading it.
  bool met(String id) =>
      _game.passed.contains(id) ||
      _track.done.contains(id) && !_checks.hasQuestions(id);

  bool rooted(String id) => _game.rooted.contains(id);

  TopicState stateOf(TreeTopic t) => rooted(t.id)
      ? TopicState.rooted
      : met(t.id)
      ? TopicState.passed
      : !t.written
      ? TopicState.planned
      : tree.before(t.id).every(met)
      ? TopicState.open
      : TopicState.locked;

  int get total => tree.written.length;
  late final int passed = tree.written.where((t) => met(t.id)).length;
  late final int rootedCount = tree.written.where((t) => rooted(t.id)).length;

  /// The first topic that can be worked on now.
  TreeTopic? get next =>
      tree.written.where((t) => stateOf(t) == TopicState.open).firstOrNull;

  int leftIn(TreeBranch b) => b.written.where((t) => !met(t.id)).length;

  /// Null for a branch that has no mixed test: one with a single topic, or one that is
  /// not made of lessons and so has no questions to mix.
  BranchTestState? testOf(TreeBranch b) =>
      b.written.length < 2 || b.written.any((t) => t.open != null)
      ? null
      : _game.passedBranch(tree.branchKey(b))
      ? BranchTestState.passed
      : leftIn(b) == 0
      ? BranchTestState.ready
      : BranchTestState.locked;
}

/// The Knowledge map tab: every subject and how far the learner is in it.
class TreesScreen extends StatelessWidget {
  const TreesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trees = TreesScope.maybeOf(context)?.all ?? const [];
    final c = AppColors.of(context);
    final all = [for (final t in trees) TreeProgress(context, t)];
    final started = [
      for (final p in all)
        if (p.total > 0) p,
    ];
    final planned = [
      for (final p in all)
        if (p.total == 0) p.tree.title,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Text(
          'The outer ring fills as you pass checks, the inner ring as you still remember '
          'days later. Start anywhere.',
          style: TextStyle(fontSize: 14, height: 1.4, color: c.muted),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            // One column when the text is large, so that names are not squeezed.
            final large = MediaQuery.textScalerOf(context).scale(1) > 1.25;
            final columns = large || box.maxWidth < 300
                ? 1
                : (box.maxWidth / 220).floor().clamp(2, 5);
            final width = (box.maxWidth - 12 * (columns - 1)) / columns;
            final rows = <Widget>[];
            for (var i = 0; i < started.length; i += columns) {
              rows.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        for (final p in started.skip(i).take(columns))
                          SizedBox(
                            width: width,
                            child: _TreeCard(progress: p),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return Column(children: rows);
          },
        ),
        if (planned.isNotEmpty)
          Text(
            'Lessons still being written: '
            '${planned.join(', ')}.',
            style: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
          ),
      ],
    );
  }
}

class _TreeCard extends StatelessWidget {
  const _TreeCard({required this.progress});

  final TreeProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tree = progress.tree;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => TreeScreen(treeId: tree.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              ProgressRing(
                color: tree.color,
                passed: progress.passed,
                remembered: progress.rootedCount,
                total: progress.total,
              ),
              const SizedBox(height: 6),
              Text(
                tree.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: c.readable(tree.color),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${progress.passed} of ${progress.total} passed',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
              if (progress.rootedCount > 0)
                Text(
                  '${progress.rootedCount} remembered',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: c.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tree: its branches from the bottom of the subject to the top, and what each topic
/// needs.
class TreeScreen extends StatelessWidget {
  const TreeScreen({super.key, required this.treeId});

  final String treeId;

  @override
  Widget build(BuildContext context) {
    final tree = TreesScope.maybeOf(context)!.byId(treeId)!;
    final p = TreeProgress(context, tree);
    final c = AppColors.of(context);
    final next = p.next;
    final content = ContentScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: tree.color,
        foregroundColor: Colors.white,
        title: OneLine(tree.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            '${p.passed} of ${p.total} topics passed · ${p.rootedCount} remembered',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
          if (next != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tree.color,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => _openTopic(context, next),
              child: Text('Next: ${next.title}', textAlign: TextAlign.center),
            ),
          ],
          SkillTreeView(
            id: tree.id,
            color: tree.color,
            branches: [
              for (final b in tree.branches)
                BranchLook(
                  title: b.title,
                  topics: [
                    for (final t in b.topics)
                      TopicLook(
                        id: t.id,
                        title: t.title,
                        state: p.stateOf(t),
                        buildsOn: tree.before(t.id).toList(),
                        links: [
                          for (final id in t.links)
                            TopicLink(
                              topicId: id,
                              treeId: content.sectionOfLesson(id).id,
                              subject: content.sectionOfLesson(id).title,
                            ),
                        ],
                      ),
                  ],
                  test: p.testOf(b),
                  topicsLeft: p.leftIn(b),
                ),
            ],
            onTopic: (id) {
              final topic = tree.topic(id)!;
              if (p.stateOf(topic) == TopicState.locked) {
                unawaited(_showLocked(context, p, topic));
              } else {
                _openTopic(context, topic);
              }
            },
            onBranchTest: (i) => unawaited(
              openBranchTest(context, tree: tree, branch: tree.branches[i]),
            ),
          ),
        ],
      ),
    );
  }
}

void _openTopic(BuildContext context, TreeTopic topic) {
  if (topic.open != null) return topic.open!(context);
  final content = ContentScope.of(context);
  unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          section: content.sectionOfLesson(topic.id),
          lesson: content.lessonNow(topic.id),
        ),
      ),
    ),
  );
}

/// Says what opens a locked topic, and offers to test out of it or to read it anyway.
Future<void> _showLocked(
  BuildContext context,
  TreeProgress progress,
  TreeTopic topic,
) {
  final tree = progress.tree;
  final missing = tree.missingFor(topic.id, progress.met);
  final canTest = missing.every((id) => tree.topic(id)?.open == null);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) {
      final c = AppColors.of(sheet);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                topic.title,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Opens after you pass:',
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
              const SizedBox(height: 4),
              for (final id in missing)
                Text(
                  '• ${tree.topic(id)!.title}',
                  style: TextStyle(fontSize: 15, height: 1.5, color: c.ink),
                ),
              const SizedBox(height: 16),
              if (canTest) ...[
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: tree.color,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      openSkipTest(
                        context,
                        tree: tree,
                        target: topic,
                        missing: missing,
                      ),
                    );
                  },
                  child: Text(
                    missing.length == 1
                        ? 'I know this: take a test'
                        : 'I know these: take a test',
                  ),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  Navigator.of(sheet).pop();
                  _openTopic(context, topic);
                },
                child: const Text('Just read it'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
