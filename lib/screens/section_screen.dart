import 'package:material_ui/material_ui.dart';

import '../features/library/library.dart';
import '../features/library/timeline.dart';
import '../features/practice/question.dart';
import '../features/skills/skills_screen.dart';
import '../main.dart';
import '../models/content.dart';
import 'lesson_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/one_line.dart';
import '../widgets/whole_words.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    return Scaffold(
      backgroundColor: section.pageIn(context),
      appBar: AppBar(
        backgroundColor: section.barIn(context),
        foregroundColor: Colors.white,
        title: OneLine(section.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          WholeWords(
            section.description,
            style: const TextStyle(fontSize: 14, height: 1.5),
          ),
          if (section.id == arabicSection) SkillsCard(color: section.color),
          if (section.id == 'library') ...[
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: AppColors.of(context).card,
              child: ListTile(
                leading: Icon(
                  Icons.menu_book,
                  color: AppColors.of(context).readable(section.color),
                ),
                title: Text('All books (${content.books.length})'),
                subtitle: const Text(
                  'Every book the lessons quote, oldest first. Compare any two.',
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: AppColors.of(context).readable(section.color),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LibraryScreen(),
                  ),
                ),
              ),
            ),
            Card(
              elevation: 0,
              color: AppColors.of(context).card,
              child: ListTile(
                leading: Icon(
                  Icons.timeline,
                  color: AppColors.of(context).readable(section.color),
                ),
                title: const Text('Scholars through time'),
                subtitle: const Text(
                  'The authors the lessons quote, by year of death and field.',
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: AppColors.of(context).readable(section.color),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TimelineScreen(),
                  ),
                ),
              ),
            ),
          ],
          for (final module in section.modules) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: Text(
                module.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: section.inkIn(context),
                ),
              ),
            ),
            for (final id in module.lessonIds)
              FutureBuilder<Lesson>(
                future: content.lesson(id),
                builder: (context, snap) {
                  final lesson = snap.data;
                  if (lesson == null) return const SizedBox(height: 56);
                  return Card(
                    elevation: 0,
                    color: AppColors.of(context).card,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: WholeWords(lesson.title, style: const TextStyle()),
                      subtitle: lesson.isPlaceholder
                          ? const Text('Not written yet')
                          : null,
                      trailing: Icon(
                        Icons.chevron_right,
                        color: AppColors.of(context).readable(section.color),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LessonScreen(section: section, lesson: lesson),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}
