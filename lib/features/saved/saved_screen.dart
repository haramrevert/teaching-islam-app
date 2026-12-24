import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/explore_screen.dart';
import '../../screens/lesson_screen.dart';
import '../../screens/word_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import 'saved_store.dart';
import '../../widgets/one_line.dart';

const _accent = Color(0xFF475569);

/// A bookmark button for an app bar: saves or removes a lesson or word.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.kind, required this.id});

  final SavedKind kind;
  final String id;

  @override
  Widget build(BuildContext context) {
    final store = SavedScope.maybeOf(context);
    if (store == null) return const SizedBox.shrink();
    final saved = store.isSaved(kind, id);
    final what = kind == SavedKind.lesson ? 'lesson' : 'word';
    return IconButton(
      tooltip: saved ? 'Remove from Saved' : 'Save this $what',
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final now = await store.toggle(kind, id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              // An Undo button would otherwise keep the bar up for good.
              persist: false,
              showCloseIcon: true,
              content: Text(
                now
                    ? 'Saved. You find it under Saved, at the top of My path and Explore.'
                    : 'Removed from Saved.',
              ),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => store.toggle(kind, id),
              ),
            ),
          );
      },
    );
  }
}

/// The learner's saved lessons and words, newest first.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = SavedScope.maybeOf(context);
    final content = ContentScope.of(context);
    final colors = AppColors.of(context);
    // Anything no longer in the app (a lesson or word removed in an update) is left out.
    final lessons = [
      for (final i in store?.of(SavedKind.lesson) ?? const <SavedItem>[])
        if (content.hasLesson(i.id)) i,
    ];
    final words = [
      for (final i in store?.of(SavedKind.word) ?? const <SavedItem>[])
        if (content.terms.containsKey(i.id)) i,
    ];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: colors.muted,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: AppBar(
        backgroundColor: colors.bar(_accent),
        foregroundColor: Colors.white,
        title: const OneLine('Saved'),
      ),
      body: lessons.isEmpty && words.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.bookmark_border, size: 40, color: colors.muted),
                  const SizedBox(height: 12),
                  const Text(
                    'Nothing saved yet',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'To keep a lesson or a word to come back to, tap the bookmark at the '
                    'top of its page. It then shows here. Saved items stay on this phone.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: colors.body,
                    ),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                if (lessons.isNotEmpty) heading('Lessons (${lessons.length})'),
                for (final i in lessons) _LessonTile(id: i.id),
                if (words.isNotEmpty) heading('Words (${words.length})'),
                for (final i in words) _WordTile(id: i.id),
              ],
            ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final lesson = content.lessonNow(id);
    final section = content.sectionOfLesson(id);
    final colors = AppColors.of(context);
    return Card(
      elevation: 0,
      color: colors.card,
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonScreen(section: section, lesson: lesson),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SubjectChip(section: section),
                    const SizedBox(height: 6),
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _RemoveButton(kind: SavedKind.lesson, id: id, name: lesson.title),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final term = ContentScope.of(context).terms[id]!;
    final colors = AppColors.of(context);
    return Card(
      elevation: 0,
      color: colors.card,
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => WordScreen(termId: id))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ArabicText(term.arabic, fontSize: 22, height: 1.7),
                    Text(
                      term.transliteration,
                      style: const TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      term.translation,
                      style: TextStyle(fontSize: 14, color: colors.body),
                    ),
                  ],
                ),
              ),
              _RemoveButton(
                kind: SavedKind.word,
                id: id,
                name: term.transliteration,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    required this.kind,
    required this.id,
    required this.name,
  });

  final SavedKind kind;
  final String id;
  final String name;

  @override
  Widget build(BuildContext context) {
    final store = SavedScope.maybeOf(context)!;
    return IconButton(
      tooltip: 'Remove $name from Saved',
      icon: const Icon(Icons.bookmark_remove_outlined),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        await store.remove(kind, id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              // An Undo button would otherwise keep the bar up for good.
              persist: false,
              showCloseIcon: true,
              content: Text('Removed $name.'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => store.toggle(kind, id),
              ),
            ),
          );
      },
    );
  }
}
