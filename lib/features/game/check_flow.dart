import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../state/track.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import '../skills/skill_store.dart';
import 'checks.dart';
import 'game_store.dart';
import 'game_sync.dart';
import 'skill_tree.dart';

const _comesBack =
    'Its questions come back in your daily review over the next days and weeks. '
    'Once you still know them there, the topic counts as remembered.';

/// Opens the check of one lesson. Passing it also marks the lesson as read.
Future<void> openTopicCheck(BuildContext context, String lessonId) {
  final content = ContentScope.of(context);
  final builder = CheckBuilder(
    content,
    BankScope.of(context),
    skip: SkillScope.maybeOf(context)?.leavesOut,
  );
  final game = GameScope.maybeOf(context);
  final track = TrackScope.of(context);
  final tree = TreesScope.maybeOf(context)?.byId(lessonId.split('.').first);
  return _open(
    context,
    title: 'Check yourself',
    subtitle: content.lessonNow(lessonId).title,
    color: content.sectionOfLesson(lessonId).color,
    questions: () => builder.forTopic(lessonId),
    passedText: _comesBack,
    onPassed: () async {
      if (!track.done.contains(lessonId)) await track.toggleDone(lessonId);
      final before = tree != null && _finished(tree, game);
      await game?.passTopic(lessonId);
      _signalFinished(tree, game, before: before);
    },
  );
}

/// Opens the test that skips ahead: passing it passes every topic in [missing].
Future<void> openSkipTest(
  BuildContext context, {
  required TreeDef tree,
  required TreeTopic target,
  required List<String> missing,
}) {
  final builder = CheckBuilder(
    ContentScope.of(context),
    BankScope.of(context),
    skip: SkillScope.maybeOf(context)?.leavesOut,
  );
  final game = GameScope.maybeOf(context);
  return _open(
    context,
    title: 'Skip ahead',
    subtitle: 'To ${target.title}',
    color: tree.color,
    questions: () => builder.forSkip(missing),
    passedText: '"${target.title}" is open now. $_comesBack',
    onPassed: () async {
      final before = _finished(tree, game);
      for (final id in missing) {
        await game?.passTopic(id);
      }
      _signalFinished(tree, game, before: before);
    },
  );
}

/// Opens the optional mixed test at the end of a branch.
Future<void> openBranchTest(
  BuildContext context, {
  required TreeDef tree,
  required TreeBranch branch,
}) {
  final builder = CheckBuilder(
    ContentScope.of(context),
    BankScope.of(context),
    skip: SkillScope.maybeOf(context)?.leavesOut,
  );
  final game = GameScope.maybeOf(context);
  return _open(
    context,
    title: 'Chapter test',
    subtitle: branch.title,
    color: tree.color,
    questions: () =>
        builder.forBranch(branch, passed: game?.passed ?? const {}),
    passedText: 'You passed the mixed test of "${branch.title}".',
    onPassed: () async =>
        game?.passBranch(tree.branchKey(branch), section: tree.id),
  );
}

/// Whether every written topic of a tree has been passed.
bool _finished(TreeDef tree, GameStore? game) {
  final passed = game?.passed ?? const {};
  return tree.written.every((t) => passed.contains(t.id));
}

void _signalFinished(TreeDef? tree, GameStore? game, {required bool before}) {
  if (tree != null && !before && _finished(tree, game)) {
    game?.signal(GameMoment(MomentKind.treeFinished, tree: tree.id));
  }
}

Future<void> _open(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Color color,
  required List<Question> Function() questions,
  required String passedText,
  required Future<void> Function() onPassed,
}) {
  final first = questions();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PracticeScreen(
        title: title,
        subtitle: subtitle,
        color: color,
        questions: first,
        goal: CheckGoal(
          needed: neededToPass(first.length),
          onPassed: onPassed,
          retry: questions,
          passedText: passedText,
        ),
      ),
    ),
  );
}
