import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import '../typing/phone_keyboard.dart';
import 'skill_store.dart';

/// Every written question of the Arabic section, by skill.
Map<Skill, int> _questionsPerSkill(BuildContext context) {
  final bank = BankScope.maybeOf(context);
  final counts = <Skill, int>{};
  if (bank == null) return counts;
  for (final s in ContentScope.of(context).sections) {
    if (s.id != arabicSection) continue;
    for (final m in s.modules) {
      for (final id in m.lessonIds) {
        for (final q in bank.questionsIfAny(id)) {
          counts[q.skill] = (counts[q.skill] ?? 0) + 1;
        }
      }
    }
  }
  return counts;
}

/// Tests put off for later that still exist and are not switched off.
List<Question> _waiting(BuildContext context, SkillStore skills) {
  final bank = BankScope.maybeOf(context);
  if (bank == null) return const [];
  return [for (final id in skills.postponed) ?bank.byId(id)]
      .where((q) => !skills.leavesOut(q))
      .toList();
}

/// At the top of the Arabic section: the learner's levels, and the way to the rest.
class SkillsCard extends StatelessWidget {
  const SkillsCard({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final skills = SkillScope.maybeOf(context);
    if (skills == null) return const SizedBox.shrink();
    final shown = _questionsPerSkill(context);
    final waiting = _waiting(context, skills).length;
    return Card(
      elevation: 0,
      color: AppColors.of(context).card,
      margin: const EdgeInsets.only(top: 16),
      child: ListTile(
        leading: Icon(
          Icons.signal_cellular_alt,
          color: AppColors.of(context).readable(color),
        ),
        title: const Text('Your Arabic'),
        subtitle: Text(
          [
            for (final s in Skill.values)
              if (shown.containsKey(s))
                skills.levelOf(s).started
                    ? '${s.label}: level ${skills.levelOf(s).level}'
                    : '${s.label}: not started yet',
            if (waiting > 0)
              '$waiting test${waiting == 1 ? '' : 's'} saved for later',
          ].join('\n'),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: AppColors.of(context).readable(color),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => SkillsScreen(color: color)),
        ),
      ),
    );
  }
}

/// The level of each skill, the tests saved for later, and what can be switched off.
class SkillsScreen extends StatelessWidget {
  const SkillsScreen({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final skills = SkillScope.maybeOf(context)!;
    final waiting = _waiting(context, skills);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(color),
        foregroundColor: Colors.white,
        title: const Text('Your Arabic'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'Each skill grows with the different questions you answer right. '
            'Answering the same question again does not count twice. '
            'Each letter you trace in all its shapes counts for writing.',
            style: TextStyle(fontSize: 14, height: 1.5, color: c.body),
          ),
          SkillLevels(color: color),
          if (waiting.isNotEmpty) ...[
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PracticeScreen(
                    title: 'Saved for later',
                    subtitle: 'Your Arabic',
                    color: color,
                    questions: waiting,
                  ),
                ),
              ),
              child: Text(
                waiting.length == 1
                    ? 'Do the test you saved for later'
                    : 'Do the ${waiting.length} tests you saved for later',
              ),
            ),
          ],
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Typing tests'),
            subtitle: const Text(
              'Switch this off if you cannot type or do not want to. '
              'Nothing else is closed to you.',
            ),
            value: !skills.isOff(QuestionKind.type),
            onChanged: (on) => skills.setOff(QuestionKind.type, off: !on),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Speaking tests'),
            subtitle: const Text(
              'Switch this off if you cannot speak aloud or do not want to. '
              'Recordings never leave your phone.',
            ),
            value: !skills.isOff(QuestionKind.say),
            onChanged: (on) => skills.setOff(QuestionKind.say, off: !on),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text("Arabic on your phone's keyboard"),
            subtitle: const Text('Switch it on step by step, and try it'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openPhoneKeyboardGuide(context),
          ),
        ],
      ),
    );
  }
}

/// The level of each skill that the lessons have questions for.
class SkillLevels extends StatelessWidget {
  const SkillLevels({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final skills = SkillScope.maybeOf(context);
    if (skills == null) return const SizedBox.shrink();
    final counts = _questionsPerSkill(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in Skill.values)
          if (counts.containsKey(s))
            _SkillRow(skill: s, level: skills.levelOf(s), color: color),
      ],
    );
  }
}

class _SkillRow extends StatelessWidget {
  const _SkillRow({
    required this.skill,
    required this.level,
    required this.color,
  });

  final Skill skill;
  final SkillLevel level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              level.started
                  ? '${skill.label}: level ${level.level}'
                  : '${skill.label}: not started yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: level.progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: c.readable(color),
                backgroundColor: c.line,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${level.toNext} more right answer${level.toNext == 1 ? '' : 's'} '
              'to level ${level.level + 1}',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
