import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'checks.dart';
import 'game_store.dart';
import 'game_sync.dart';
import 'skill_tree.dart';
import 'progress_ring.dart';

class TopicLook {
  const TopicLook({
    required this.id,
    required this.title,
    required this.state,
    this.buildsOn = const [],
    this.links = const [],
  });

  final String id;
  final String title;
  final TopicState state;

  /// The topics of this subject directly before this one.
  final List<String> buildsOn;

  /// Topics in other subjects this one builds on. They inform and never lock.
  final List<TopicLink> links;
}

class TopicLink {
  const TopicLink({
    required this.topicId,
    required this.treeId,
    required this.subject,
  });

  final String topicId;
  final String treeId;
  final String subject;
}

enum BranchTestState { locked, ready, passed }

class BranchLook {
  const BranchLook({
    required this.title,
    required this.topics,
    required this.test,
    required this.topicsLeft,
  });

  final String title;
  final List<TopicLook> topics;

  /// Null when the branch has no mixed test.
  final BranchTestState? test;

  /// Topics still to pass before the test opens.
  final int topicsLeft;
}

/// Draws one skill tree. It knows nothing about rules or saved progress: what it shows
/// comes in, and taps go out, so another look can take its place.
class SkillTreeView extends StatelessWidget {
  const SkillTreeView({
    super.key,
    required this.id,
    required this.color,
    required this.branches,
    required this.onTopic,
    required this.onBranchTest,
  });

  final String id;
  final Color color;
  final List<BranchLook> branches;
  final void Function(String topicId) onTopic;
  final void Function(int branchIndex) onBranchTest;

  @override
  Widget build(BuildContext context) {
    final states = [
      for (final b in branches)
        for (final t in b.topics)
          if (t.state != TopicState.planned) t.state,
    ];
    int count(Set<TopicState> of) => states.where(of.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Center(
          child: ProgressRing(
            color: color,
            passed: count({TopicState.passed, TopicState.rooted}),
            remembered: count({TopicState.rooted}),
            total: states.length,
            size: 112,
          ),
        ),
        for (final (i, b) in branches.indexed)
          _BranchCard(
            branch: b,
            color: color,
            onTopic: onTopic,
            onTest: () => onBranchTest(i),
          ),
      ],
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({
    required this.branch,
    required this.color,
    required this.onTopic,
    required this.onTest,
  });

  final BranchLook branch;
  final Color color;
  final void Function(String topicId) onTopic;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(top: 16),
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              branch.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.readable(color),
              ),
            ),
          ),
          for (final t in branch.topics)
            _TopicRow(topic: t, color: color, onTap: () => onTopic(t.id)),
          if (branch.test case final test?)
            _TestRow(
              state: test,
              left: branch.topicsLeft,
              color: color,
              onTap: onTest,
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Each state has its own icon and words, so colour is never the only cue.
const _stateLook = {
  TopicState.planned: (Icons.more_horiz, 'Not written yet'),
  TopicState.locked: (Icons.lock_outline, 'Opens later'),
  TopicState.open: (Icons.radio_button_unchecked, 'Open'),
  TopicState.passed: (Icons.check_circle, 'Passed'),
  TopicState.rooted: (
    Icons.verified,
    'Remembered: you still knew it days later',
  ),
};

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.topic,
    required this.color,
    required this.onTap,
  });

  final TopicLook topic;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (icon, label) = _stateLook[topic.state]!;
    // Nearly everything builds on Foundations, so saying it each time tells nothing.
    final subjects = {
      for (final l in topic.links)
        if (l.treeId != 'foundations') l.subject,
    };
    final quiet =
        topic.state == TopicState.planned || topic.state == TopicState.locked;
    return ListTile(
      leading: Icon(icon, color: quiet ? c.muted : c.readable(color)),
      title: Text(
        topic.title,
        style: TextStyle(fontSize: 15, color: quiet ? c.muted : c.ink),
      ),
      subtitle: Text(
        [
          label,
          if (subjects.isNotEmpty) 'Links to ${subjects.join(', ')}',
        ].join('\n'),
        style: TextStyle(fontSize: 13, color: c.muted),
      ),
      onTap: onTap,
    );
  }
}

class _TestRow extends StatelessWidget {
  const _TestRow({
    required this.state,
    required this.left,
    required this.color,
    required this.onTap,
  });

  final BranchTestState state;
  final int left;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ready = state != BranchTestState.locked;
    final shown = ready ? c.readable(color) : c.muted;
    return ListTile(
      leading: Icon(
        state == BranchTestState.passed
            ? Icons.workspace_premium
            : Icons.workspace_premium_outlined,
        color: shown,
      ),
      title: Text(
        'Chapter test',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: shown,
        ),
      ),
      subtitle: Text(switch (state) {
        BranchTestState.passed => 'Passed. Take it again any time.',
        BranchTestState.ready =>
          'Optional and harder: $branchTestLength questions from this chapter '
              'and older topics, ${neededToPass(branchTestLength)} right to '
              'pass. +${Xp.branchTest} XP',
        BranchTestState.locked =>
          'Optional. Opens when every topic here is passed: $left to go.',
      }, style: TextStyle(fontSize: 13, color: c.muted)),
      onTap: ready ? onTap : null,
    );
  }
}
