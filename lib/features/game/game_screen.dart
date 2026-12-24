import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../widgets/whole_words.dart';
import '../leagues/league_panel.dart';
import '../practice/question.dart' show arabicSection;
import '../skills/skill_store.dart';
import '../skills/skills_screen.dart';
import '../tajweed/tajweed_xp.dart';
import '../progress/progress_screen.dart';
import 'emblem.dart';
import 'game_store.dart';
import 'game_widgets.dart';
import 'skill_tree.dart';
import 'profile_screen.dart';
import 'rewards.dart';

/// The learner's own page: level, week, and XP by subject.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = GameScope.maybeOf(context)!;
    final c = AppColors.of(context);
    // Also what is not made of lessons, such as memorizing.
    final subjects = [
      for (final t in TreesScope.maybeOf(context)?.all ?? const <TreeDef>[])
        if (game.xpIn(t.id) > 0) t,
    ]..sort((a, b) => game.xpIn(b.id).compareTo(game.xpIn(a.id)));
    return Scaffold(
      appBar: AppBar(title: const Text('Your progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Panel(
            children: [
              const _ProfileRow(),
              const SizedBox(height: 14),
              Text(
                'Level ${game.level}',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 8),
              LevelBar(game: game),
              const SizedBox(height: 6),
              Text(
                '${game.xp} XP · ${game.xpOfLevel - game.xpInLevel} XP to '
                'level ${game.level + 1}',
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
            ],
          ),
          const _WeekPanel(),
          const LeaguePanel(),
          if (subjects.isNotEmpty)
            _Panel(
              title: 'XP by subject',
              children: [
                for (final s in subjects)
                  _SubjectBar(
                    subject: s,
                    xp: game.xpIn(s.id),
                    most: game.xpIn(subjects.first.id),
                  ),
              ],
            ),
          const _ArabicPanel(),
          Card(
            elevation: 0,
            color: c.card,
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.grid_view_rounded),
              title: const Text('Your reading'),
              subtitle: const Text('Which lessons you read, by subject'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProgressScreen()),
              ),
            ),
          ),
          const _Panel(title: 'How you earn XP', children: [_XpTable()]),
        ],
      ),
    );
  }
}

/// The emblem, name and title. Opens the page where they are chosen.
class _ProfileRow extends StatelessWidget {
  const _ProfileRow();

  @override
  Widget build(BuildContext context) {
    final game = GameScope.maybeOf(context)!;
    final look = Look(game, ContentScope.of(context));
    final c = AppColors.of(context);
    final nameStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: c.ink,
    );
    return Semantics(
      button: true,
      container: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          ),
          child: Row(
            children: [
              Emblem.own(context, game, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A long name goes on to the next line, even inside a word: that is
                    // easier to read than tiny letters. A title keeps its words whole.
                    if (look.name case final name?)
                      Text(name, style: nameStyle)
                    else
                      WholeWords(look.title.name, style: nameStyle),
                    Text(
                      look.name == null
                          ? 'Choose a name, title and emblem'
                          : look.title.name,
                      style: TextStyle(fontSize: 14, color: c.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }
}

/// The weekly goal the learner chooses, and the plan that helps them keep it.
class _WeekPanel extends StatelessWidget {
  const _WeekPanel();

  static const _goals = [2, 3, 4, 5, 7];

  @override
  Widget build(BuildContext context) {
    final game = GameScope.maybeOf(context)!;
    final c = AppColors.of(context);
    final week = game.rhythm;
    final note = TextStyle(fontSize: 14, height: 1.45, color: c.muted);
    return _Panel(
      title: 'Your week',
      children: [
        Row(children: [WeekDots(rhythm: week, size: 24)]),
        const SizedBox(height: 10),
        Text(
          game.goalChosen
              ? '${weekText(game)}. Weeks kept so far: ${week.weeksKept}.'
                    '${game.goalStartsNextWeek ? ' Your new goal starts on Monday.' : ''}'
              : 'How many days a week suit you? A goal you can keep in a busy week '
                    'works better than a high one.',
          style: note,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final g in _goals)
              ChoiceChip(
                label: Text(g == 7 ? 'Every day' : '$g days'),
                selected: game.goalChosen && game.chosenGoal == g,
                onSelected: (_) => unawaited(game.setGoal(g)),
              ),
          ],
        ),
        if (game.goalChosen) ...[
          const SizedBox(height: 10),
          Text(
            '${switch (week.filledIn) {
              0 => '',
              1 => 'A spare day filled in last week, so the week counts as kept. ',
              _ => 'Two spare days filled in last week, so the week counts as kept. ',
            }}'
            'Spare days: ${week.spares}. A spare day fills in when a week falls '
            'short. You start with one, get one more for each week you reach your '
            'goal, and can hold two. The weeks you kept are never taken away.',
            style: note,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => unawaited(_editPlan(context, game)),
            icon: const Icon(Icons.schedule),
            label: Text(
              game.plan == null
                  ? 'Plan when you study'
                  : 'I study: ${game.plan}',
            ),
          ),
        ],
      ],
    );
  }
}

Future<void> _editPlan(BuildContext context, GameStore game) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _PlanDialog(plan: game.plan ?? ''),
  );
  if (text != null) await game.setPlan(text);
}

class _PlanDialog extends StatefulWidget {
  const _PlanDialog({required this.plan});

  final String plan;

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  late final _text = TextEditingController(text: widget.plan);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('When do you study?'),
    scrollable: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tie it to something you already do. The app does not send reminders; '
          'this note is for you.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Your plan',
            hintText: 'After breakfast, at the table',
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: const Text('Save'),
      ),
    ],
  );
}

class _SubjectBar extends StatelessWidget {
  const _SubjectBar({
    required this.subject,
    required this.xp,
    required this.most,
  });

  final TreeDef subject;
  final int xp;
  final int most;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  subject.title,
                  style: TextStyle(fontSize: 14, color: c.ink),
                ),
              ),
              Text('$xp XP', style: TextStyle(fontSize: 13, color: c.muted)),
            ],
          ),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: xp / most,
                minHeight: 6,
                color: c.readable(subject.color),
                backgroundColor: c.subtle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The learner's level in reading, writing, listening and speaking Arabic, once they have
/// begun with one of them.
class _ArabicPanel extends StatelessWidget {
  const _ArabicPanel();

  @override
  Widget build(BuildContext context) {
    final skills = SkillScope.maybeOf(context);
    if (skills == null || !Skill.values.any((s) => skills.levelOf(s).started)) {
      return const SizedBox.shrink();
    }
    final color = ContentScope.of(context).section(arabicSection).color;
    return _Panel(
      title: 'Your Arabic',
      children: [
        SkillLevels(color: color),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SkillsScreen(color: color),
              ),
            ),
            child: const Text('How these levels grow'),
          ),
        ),
      ],
    );
  }
}

class _XpTable extends StatelessWidget {
  const _XpTable();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final rows = [
      ('Read a lesson', '${Xp.read}'),
      ('Pass a check', '${Xp.passed}'),
      ('Remember a question after 1 to 6 days', '${Xp.recalled(1)}'),
      ('After 7 to 29 days', '${Xp.recalled(7)}'),
      ('After 30 days or more', '${Xp.recalled(30)}'),
      ('Remember a topic on a later day', '${Xp.rooted}'),
      ('Pass a chapter test', '${Xp.branchTest}'),
      ('Learn a Quran verse by heart', '${Xp.verse}'),
      ('Know every verse of a sura by heart', '${Xp.passed}'),
      (
        'Recite a passage on a later day',
        '${Xp.recalled(1)} to ${Xp.recalled(30)}',
      ),
      ('Try a due question and miss it', '${Xp.tried}'),
      ('Tajweed: the first round of a day', '$roundXp'),
      ('Tajweed: know a rule for the first time', '${Xp.passed}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (what, xp) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    what,
                    style: TextStyle(fontSize: 14, color: c.ink),
                  ),
                ),
                Text(
                  xp,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Text(
          'Most XP comes from remembering things days later, in your daily review. '
          'Answering the same question twice on one day earns nothing extra. Flash cards '
          'and quizzes about people count as a study day, without XP. The school or '
          'tradition you choose makes no difference.',
          style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
        ),
      ],
    );
  }
}
