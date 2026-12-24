import 'package:material_ui/material_ui.dart';

import '../features/glossary/glossary_screen.dart';
import '../features/memorize/memorize_screen.dart';
import '../features/people/people_screen.dart';
import '../features/tajweed/trainer_screen.dart';
import '../main.dart';
import '../models/content.dart';
import 'section_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_look.dart';

/// Every section, grouped by colour family. Open to everyone, whatever their path.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Text(
          'Every lesson for every group, outside your path.',
          style: TextStyle(fontSize: 14, color: AppColors.of(context).muted),
        ),
        const SizedBox(height: 12),
        Material(
          color: AppColors.of(context).card,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text(
              'Glossary',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Every word the lessons explain, A to Z (${content.terms.length})',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const GlossaryScreen()),
            ),
          ),
        ),
        const MemorizeEntryCard(),
        if (content.people.circles.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _PeopleTile(),
        ],
        const TajweedEntryCard(),
        for (final family in content.families) ...[
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(
              family.name.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.of(context).muted,
              ),
            ),
          ),
          for (final s in content.sections.where((s) => s.family == family.id))
            _SectionTile(section: s),
        ],
      ],
    );
  }
}

/// Opens the groups of people the lessons name most.
class _PeopleTile extends StatelessWidget {
  const _PeopleTile();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(Icons.people_outline, color: colors.muted),
        title: const Text(
          "Who's who",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Lost in the names? Meet the people behind the lessons, a few at a time.',
          style: TextStyle(fontSize: 13, color: colors.muted),
        ),
        trailing: Icon(Icons.chevron_right, color: colors.muted),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const PeopleScreen())),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final lessons = section.modules.fold<int>(
      0,
      (n, m) => n + m.lessonIds.length,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.of(context).card,
        borderRadius: AppLook.of(context).round(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SectionScreen(section: section),
            ),
          ),
          // The colour bar stretches to the card's height, whatever the text size.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 8, color: section.color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The label moves below a long name instead of squeezing it.
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                section.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SubjectChip(section: section),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          section.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.of(context).muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${section.modules.length} ${section.modules.length == 1 ? 'module' : 'modules'} · '
                          '$lessons ${lessons == 1 ? 'lesson' : 'lessons'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.of(context).muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded label in the subject's colour. Always carries the name, so colour is never the only cue.
class SubjectChip extends StatelessWidget {
  const SubjectChip({super.key, required this.section, this.onDark = false});

  final Section section;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    // A white label on the bar would glare in dark mode.
    final white = onDark && !AppColors.of(context).isDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: white ? Colors.white : section.tintIn(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        section.short,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: white ? section.ink : section.inkIn(context),
        ),
      ),
    );
  }
}
