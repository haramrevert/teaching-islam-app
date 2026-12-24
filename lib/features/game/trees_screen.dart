import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../models/content.dart';
import '../../screens/lesson_screen.dart';
import '../../state/roadmap_logic.dart';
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
import '../web/web_index.dart';
import '../web/web_screen.dart';
import '../map/main_map.dart';
import '../map/map_or_list.dart';
import '../map/map_plan.dart';
import '../map/subject_map.dart';

/// Where the learner stands in one tree.
class TreeProgress {
  TreeProgress(BuildContext context, this.tree, {this.onPath})
    : _game = GameScope.maybeOf(context)!,
      _track = TrackScope.of(context),
      _content = ContentScope.of(context),
      _checks = CheckBuilder(
        ContentScope.of(context),
        BankScope.of(context),
        skip: SkillScope.maybeOf(context)?.leavesOut,
      );

  final TreeDef tree;

  /// The next lesson on My path, for a map opened from there. The path may lead to a lesson
  /// before the ones that the tree puts first are passed. My path opens it, so the map does
  /// not lock it.
  final String? onPath;
  final GameStore _game;
  final Track _track;
  final ContentRepository _content;
  final CheckBuilder _checks;

  /// A lesson without any question is met by reading it.
  bool met(String id) =>
      _game.passed.contains(id) ||
      _track.done.contains(id) && !_checks.hasQuestions(id);

  bool read(String id) => _track.done.contains(id);

  bool rooted(String id) => _game.rooted.contains(id);

  TopicState stateOf(TreeTopic t) => rooted(t.id)
      ? TopicState.rooted
      : met(t.id)
      ? TopicState.passed
      : !t.written
      ? TopicState.planned
      : t.id == onPath || tree.before(t.id).every(met)
      ? TopicState.open
      : TopicState.locked;

  int get total => tree.written.length;
  late final int passed = tree.written.where((t) => met(t.id)).length;
  late final int rootedCount = tree.written.where((t) => rooted(t.id)).length;

  /// The chapters as the list and the map show them.
  late final List<BranchLook> branches = [
    for (final b in tree.branches)
      BranchLook(
        title: b.title,
        topics: [
          for (final t in b.topics)
            TopicLook(
              id: t.id,
              title: t.title,
              state: stateOf(t),
              read: read(t.id),
              buildsOn: tree.before(t.id).toList(),
              links: [
                for (final id in t.links)
                  TopicLink(
                    topicId: id,
                    treeId: _content.sectionOfLesson(id).id,
                    subject: _content.sectionOfLesson(id).short,
                  ),
              ],
            ),
        ],
        test: testOf(b),
        topicsLeft: leftIn(b),
      ),
  ];

  /// The topic to work on now: the one that comes first on the learner's own path, so that
  /// their school comes first here too, or else the first that is open.
  late final TreeTopic? next = () {
    final open = [
      for (final t in tree.written)
        if (stateOf(t) == TopicState.open) t,
    ];
    for (final t in open) {
      if (t.id == onPath) return t;
    }
    for (final stage in buildRoadmap(_content.roadmap, _track)) {
      for (final step in stage.steps) {
        final t = open.where((t) => t.id == step.lessonId).firstOrNull;
        if (t != null) return t;
      }
    }
    return open.firstOrNull;
  }();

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

/// The Knowledge map tab: every subject and how far the learner is in it, drawn as a map or
/// as a list.
class TreesScreen extends StatelessWidget {
  const TreesScreen({super.key});

  @override
  Widget build(BuildContext context) => MapOrList(
    builder: (context, asList, choose) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MapBar(asList: asList, onChoose: choose),
        Expanded(child: asList ? const _SubjectList() : const _SubjectsMap()),
      ],
    ),
  );
}

/// The map of every subject as a page of its own, for a learner who came from My path.
class _WholeMapPage extends StatelessWidget {
  const _WholeMapPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OneLine('Map')),
    body: const TreesScreen(),
  );
}

/// The lesson that My path offers now, or null at a choice and at the end of the path.
String? _nextOnPath(BuildContext context) {
  final content = ContentScope.of(context);
  final track = TrackScope.of(context);
  final views = buildRoadmap(content.roadmap, track);
  bool ready(String id) => !content.lessonNow(id).isPlaceholder;
  return (nextStep(views, track, ready: ready) ??
          optionalStep(views, track, ready: ready))
      ?.lessonId;
}

void _openTree(BuildContext context, String id) => unawaited(
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => TreeScreen(treeId: id))),
);

/// The web around the topic done last, or around the first one of the app.
void _openLastTopic(BuildContext context) {
  final web = WebIndex.of(ContentScope.of(context));
  final id = [
    'foundations.core-beliefs.1',
    ...TrackScope.of(context).done,
  ].lastWhere((id) => web[(WebKind.topic, id)] != null);
  openWeb(context, WebKind.topic, id);
}

/// The row above a map: jump straight to a subject, and change between map and list.
class MapBar extends StatelessWidget {
  const MapBar({
    super.key,
    required this.asList,
    required this.onChoose,
    this.current,
    this.fromPath = false,
  });

  final bool asList;
  final void Function(bool asList) onChoose;

  /// The subject on show. Null on the main map.
  final String? current;

  /// Whether My path lies under this map, and not the map of all subjects.
  final bool fromPath;

  @override
  Widget build(BuildContext context) {
    final trees = TreesScope.maybeOf(context)?.all ?? const [];
    final c = AppColors.of(context);
    return SizedBox(
      height: 40 + MediaQuery.textScalerOf(context).scale(14),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        children: [
          Center(
            child: IconButton.outlined(
              tooltip: asList ? 'Show as a map' : 'Show as a list',
              onPressed: () => onChoose(!asList),
              icon: Icon(asList ? Icons.map_outlined : Icons.list),
            ),
          ),
          if (current == null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: IconButton.outlined(
                  tooltip: 'Connections',
                  onPressed: () => _openLastTopic(context),
                  icon: const Icon(Icons.device_hub),
                ),
              ),
            ),
          if (!asList) ...[
            if (current != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Center(
                  child: ActionChip(
                    label: const Text('Whole map'),
                    onPressed: () => fromPath
                        ? unawaited(
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => const _WholeMapPage(),
                              ),
                            ),
                          )
                        : Navigator.of(context).pop(),
                  ),
                ),
              ),
            for (final t in trees)
              if (t.id != current)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Center(
                    child: ActionChip(
                      avatar: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.readable(t.color),
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 10),
                      ),
                      label: Text(shortName(context, t)),
                      onPressed: () => current == null
                          ? _openTree(context, t.id)
                          : unawaited(
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => TreeScreen(
                                    treeId: t.id,
                                    fromPath: fromPath,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

Section? _section(BuildContext context, TreeDef tree) =>
    ContentScope.of(context).sections.where((s) => s.id == tree.id).firstOrNull;

/// A subject's short name. Trees that are not a section have only their title.
String shortName(BuildContext context, TreeDef tree) =>
    _section(context, tree)?.short ?? tree.title;

SubjectTerm? _term(BuildContext context, TreeDef tree) =>
    switch (_section(context, tree)) {
      Section(:final arabic?, :final transliteration?) => (
        arabic: arabic,
        transliteration: transliteration,
      ),
      _ => null,
    };

class _SubjectsMap extends StatelessWidget {
  const _SubjectsMap();

  @override
  Widget build(BuildContext context) {
    final trees = TreesScope.maybeOf(context)?.all ?? const [];
    final all = [for (final t in trees) TreeProgress(context, t)];
    // Go on where something has been started; else with what the rest builds on.
    final open = all.where((p) => p.next != null);
    final next =
        open.where((p) => p.passed > 0).firstOrNull ??
        open.where((p) => p.tree.id == MainPlan.coreId).firstOrNull ??
        open.firstOrNull;
    return MainMap(
      subjects: [
        for (final p in all)
          MapSubject(
            id: p.tree.id,
            title: shortName(context, p.tree),
            short: shortName(context, p.tree),
            term: _term(context, p.tree),
            about: _section(context, p.tree)?.description ?? '',
            color: p.tree.color,
            branches: p.branches,
            progress: p.total == 0 ? 0 : p.passed / p.total,
          ),
      ],
      next: next?.next?.id,
      onNext: next == null ? null : () => _openTree(context, next.tree.id),
      onOpen: (id) => _openTree(context, id),
    );
  }
}

class _SubjectList extends StatelessWidget {
  const _SubjectList();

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
        if (p.total == 0) shortName(context, p.tree),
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
                shortName(context, tree),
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
  const TreeScreen({super.key, required this.treeId, this.fromPath = false});

  final String treeId;

  /// Whether My path opened the map. Then both name the same next lesson, also after the
  /// learner has done one from here.
  final bool fromPath;

  @override
  Widget build(BuildContext context) {
    final tree = TreesScope.maybeOf(context)!.byId(treeId)!;
    final p = TreeProgress(
      context,
      tree,
      onPath: fromPath ? _nextOnPath(context) : null,
    );
    final c = AppColors.of(context);
    final next = p.next;
    void onTopic(String id) {
      final topic = tree.topic(id)!;
      if (p.stateOf(topic) == TopicState.locked) {
        unawaited(_showLocked(context, p, topic));
      } else {
        _openTopic(context, topic);
      }
    }

    void onTest(int i) {
      final branch = tree.branches[i];
      if (p.testOf(branch) == BranchTestState.locked) {
        final left = p.leftIn(branch);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'This optional test opens when every topic of the chapter is '
                'passed: $left to go.',
              ),
            ),
          );
        return;
      }
      unawaited(openBranchTest(context, tree: tree, branch: branch));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: tree.color,
        foregroundColor: Colors.white,
        title: OneLine(shortName(context, tree)),
      ),
      body: MapOrList(
        builder: (context, asList, choose) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MapBar(
              asList: asList,
              onChoose: choose,
              current: tree.id,
              fromPath: fromPath,
            ),
            Expanded(
              child: asList
                  ? ListView(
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
                            child: Text(
                              'Next: ${next.title}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        SkillTreeView(
                          id: tree.id,
                          color: tree.color,
                          branches: p.branches,
                          onTopic: onTopic,
                          onBranchTest: onTest,
                        ),
                      ],
                    )
                  : SubjectMap(
                      color: tree.color,
                      branches: p.branches,
                      term: _term(context, tree),
                      nextId: next?.id,
                      onTopic: onTopic,
                      onBranchTest: onTest,
                      bottomLeft: next == null
                          ? null
                          : FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: tree.color,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _openTopic(context, next),
                              child: Text('Next: ${next.title}'),
                            ),
                    ),
            ),
          ],
        ),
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
