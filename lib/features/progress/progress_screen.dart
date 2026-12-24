import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/content.dart';
import '../../screens/lesson_screen.dart';
import '../../state/track.dart';
import '../review/review_store.dart';
import '../../theme/app_colors.dart';

/// The lesson id inside a question id (`q:<lesson>:<n>` or `p:<lesson>:<n>`).
String? lessonOfQuestion(String questionId) {
  final parts = questionId.split(':');
  return parts.length >= 3 ? parts[1] : null;
}

/// A map of everything the learner has read, section by section.
///
/// It counts what is done and what is remembered. It never counts days in a row:
/// a gap in study is not a failure the app should point at.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final review = ReviewScope.maybeOf(context);

    var written = 0;
    var read = 0;
    for (final s in content.sections) {
      for (final m in s.modules) {
        for (final id in m.lessonIds) {
          if (!content.lessonNow(id).isPlaceholder) written++;
          if (track.done.contains(id)) read++;
        }
      }
    }
    final known = review?.knownCount() ?? 0;
    final large = MediaQuery.textScalerOf(context).scale(10) > 12;

    return Scaffold(
      appBar: AppBar(title: const Text('Your reading')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Flex(
            // One above the other with large text, so that no word is split.
            direction: large ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, stat) in [
                _Stat(
                  value: '$read',
                  label: read == 1 ? 'lesson read' : 'lessons read',
                  of: 'of $written written',
                ),
                _Stat(
                  value: '$known',
                  label: 'questions you know',
                  of: 'answered right at least twice in review',
                ),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 12, height: 12),
                if (large)
                  SizedBox(width: double.infinity, child: stat)
                else
                  Expanded(child: stat),
              ],
            ],
          ),
          const SizedBox(height: 16),
          const _Legend(),
          const SizedBox(height: 8),
          for (final s in content.sections)
            _SectionMap(section: s, review: review),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.of});

  final String value;
  final String label;
  final String of;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.of(context).subtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.of(context).line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).ink,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: AppColors.of(context).ink),
          ),
          SizedBox(height: 2),
          Text(
            of,
            style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
          ),
        ],
      ),
    );
  }
}

/// The three kinds of square, each with a different shape as well as colour.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context).muted;
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        _Key(
          tile: _Tile(color: c, state: _State.read),
          text: 'Read',
        ),
        _Key(
          tile: _Tile(color: c, state: _State.open),
          text: 'Written, not read yet',
        ),
        _Key(
          tile: _Tile(color: c, state: _State.planned),
          text: 'Not written yet',
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.tile, required this.text});

  final Widget tile;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      tile,
      const SizedBox(width: 6),
      Text(
        text,
        style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
      ),
    ],
  );
}

enum _State { read, open, planned }

class _Tile extends StatelessWidget {
  const _Tile({required this.color, required this.state, this.size = 18});

  final Color color;
  final _State state;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: state == _State.read ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: state == _State.planned ? color.withValues(alpha: 0.4) : color,
          width: state == _State.planned ? 1 : 2,
        ),
      ),
      child: state == _State.read
          ? Icon(Icons.check, size: size * 0.7, color: Colors.white)
          : null,
    );
  }
}

class _SectionMap extends StatelessWidget {
  const _SectionMap({required this.section, required this.review});

  final Section section;
  final ReviewStore? review;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final ids = [for (final m in section.modules) ...m.lessonIds];
    final read = ids.where(track.done.contains).length;
    final idSet = ids.toSet();
    final known =
        review?.knownCount(where: (q) => idSet.contains(lessonOfQuestion(q))) ??
        0;

    final large = MediaQuery.textScalerOf(context).scale(10) > 12;
    final count = Text(
      '$read of ${ids.length} read',
      style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
    );

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: section.tintIn(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: section.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.of(context).ink,
                  ),
                ),
              ),
              if (!large) count,
            ],
          ),
          if (large) count,
          const SizedBox(height: 10),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final id in ids)
                _LessonTile(
                  section: section,
                  lesson: content.lessonNow(id),
                  read: track.done.contains(id),
                ),
            ],
          ),
          if (known > 0) ...[
            const SizedBox(height: 8),
            Text(
              '$known ${known == 1 ? 'question' : 'questions'} you know from here',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.of(context).muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.section,
    required this.lesson,
    required this.read,
  });

  final Section section;
  final Lesson lesson;
  final bool read;

  @override
  Widget build(BuildContext context) {
    final state = read
        ? _State.read
        : (lesson.isPlaceholder ? _State.planned : _State.open);
    final status = switch (state) {
      _State.read => 'read',
      _State.open => 'not read yet',
      _State.planned => 'not written yet',
    };
    return Semantics(
      button: true,
      label: '${lesson.title}, $status',
      excludeSemantics: true,
      child: Tooltip(
        message: lesson.title,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LessonScreen(section: section, lesson: lesson),
            ),
          ),
          // 32 dp targets: smaller than the 48 dp guideline so a whole section fits in a
          // few rows; every lesson is also reachable from Explore with full-size rows.
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: _Tile(
              color: AppColors.of(context).readable(section.color),
              state: state,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
