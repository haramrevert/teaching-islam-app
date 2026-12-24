import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../state/track.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../../widgets/one_line.dart';
import '../game/game_store.dart';
import '../game/rhythm.dart';
import '../grid/rulings_grid.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import 'source_skills.dart';

/// The exercises for what this learner finished, or null outside the app.
SourceSkills? _skillsOf(BuildContext context) {
  final grids = GridScope.maybeOf(context);
  if (grids == null) return null;
  return SourceSkills(
    content: ContentScope.of(context),
    grids: grids,
    finished: TrackScope.of(context).done,
  );
}

/// The way in on My path. Hidden until there is something to practise.
class SourceSkillsEntry extends StatelessWidget {
  const SourceSkillsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final skills = _skillsOf(context);
    if (skills == null ||
        SourceSkill.values.every((s) => skills.round(s).isEmpty)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _Tile(
        icon: Icons.travel_explore,
        title: 'Work with sources',
        subtitle: 'Compare schools, find the right book, check the dates',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SourceSkillsScreen()),
        ),
      ),
    );
  }
}

/// The skills to choose from.
class SourceSkillsScreen extends StatelessWidget {
  const SourceSkillsScreen({super.key});

  Future<void> _start(BuildContext context, SourceSkill skill) async {
    final skills = _skillsOf(context)!;
    final game = GameScope.maybeOf(context);
    List<Question> another() => skills.round(skill);
    final questions = another();
    final colors = AppColors.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticeScreen(
          title: skill.title,
          subtitle: 'Work with sources',
          color: colors.solid(colors.accent),
          questions: questions,
          goal: CheckGoal(
            needed: neededIn(questions.length),
            retry: another,
            passedText: 'Every round is put together anew from the lessons you finished.',
            // Once a day for each skill, so that going round and round earns nothing.
            onPassed: () async {
              await game?.awardOnce(
                'skill:${skill.name}:${dayKey(DateTime.now())}',
                xp: Xp.recalled(1),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final skills = _skillsOf(context);
    return Scaffold(
      backgroundColor: c.page(c.accent, c.accentPanel),
      appBar: AppBar(
        backgroundColor: c.bar(c.solid(c.accent)),
        foregroundColor: Colors.white,
        title: const OneLine('Work with sources'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'A lesson tells you what a source says. Here you practise handling the '
            'sources yourself. The questions come from the lessons you finished.',
            style: TextStyle(fontSize: 15, height: 1.5, color: c.ink),
          ),
          for (final skill in SourceSkill.values)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: skills == null || skills.round(skill).isEmpty
                  ? _Tile(
                      icon: Icons.lock_clock_outlined,
                      title: skill.title,
                      subtitle: 'Opens ${skill.opens}',
                    )
                  : _Tile(
                      icon: switch (skill) {
                        SourceSkill.compareSchools => Icons.compare_arrows,
                        SourceSkill.readReference => Icons.menu_book_outlined,
                        SourceSkill.followDates => Icons.timeline,
                      },
                      title: skill.title,
                      subtitle: skill.description,
                      onTap: () => _start(context, skill),
                    ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ink = onTap == null ? c.muted : c.accentInk;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppLook.of(context).round(16),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: AppLook.of(context).round(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: onTap == null ? c.muted : c.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.arrow_forward, color: ink),
            ],
          ),
        ),
      ),
    );
  }
}
