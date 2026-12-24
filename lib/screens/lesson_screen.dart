import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../features/cards/deck_screen.dart';
import '../features/game/game_store.dart';
import '../features/game/game_widgets.dart';
import '../features/notes/lesson_note.dart';
import '../features/grid/rulings_grid.dart';
import '../features/reading/lesson_steps.dart';
import '../features/report/report_screen.dart';
import '../features/report/report_service.dart';
import '../features/people/people_to_know.dart';
import '../features/review/review_widgets.dart';
import '../features/saved/saved_screen.dart';
import '../features/saved/saved_store.dart';
import '../main.dart';
import '../models/content.dart';
import '../state/track.dart';
import '../widgets/blocks.dart';
import 'explore_screen.dart';
import 'word_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_look.dart';

class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.section, required this.lesson});

  final Section section;
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    final content = ContentScope.of(context);
    final module = section.modules.firstWhere((m) => m.id == lesson.module);
    final visible = lesson.blocks.where((b) {
      final showFor = ((b['showFor'] as List?) ?? const [])
          .map((g) => Group.fromJson(g as Map<String, dynamic>))
          .toList();
      return track.canSee(showFor);
    }).toList();

    // The bar is as high as the title needs at this width and text size, so the
    // title is never cut off and never runs into the labels above it.
    var titleStyle = AppLook.of(context).title(
      const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
    const titleStart = 56.0;
    const edge = 16.0;
    // Room for the bookmark button at the end of the bar.
    const titleEnd = 56.0;
    final scaler = MediaQuery.textScalerOf(context);
    final titleWidth = MediaQuery.sizeOf(context).width - titleStart - titleEnd;
    final label = '${module.title} · Lesson ${lesson.order}';
    final theme = Theme.of(context);
    double heightOf(String text, TextStyle? style, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    // The styles these texts are drawn in: the bar's own, then what is set here.
    var drawnTitle = theme.textTheme.titleLarge?.merge(titleStyle);
    final drawnLabel = theme.textTheme.bodyMedium?.copyWith(fontSize: 12);
    // Large text is already large: it does not grow further in the open bar.
    final titleGrowth = scaler.scale(1) > 1.15 ? 1.0 : 1.5;
    // A word too long for the bar makes the title smaller instead of splitting.
    double longestWord(TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: lesson.title, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final width = painter.minIntrinsicWidth;
      painter.dispose();
      return width;
    }

    while (drawnTitle != null &&
        titleStyle.fontSize! > 10 &&
        longestWord(drawnTitle) > titleWidth / titleGrowth) {
      titleStyle = titleStyle.copyWith(fontSize: titleStyle.fontSize! - 1);
      drawnTitle = drawnTitle.merge(titleStyle);
    }
    final labelsHeight =
        heightOf(section.short, drawnLabel, titleWidth) +
        heightOf(label, drawnLabel, titleWidth - 22) +
        18;
    final openHeight = math.max(
      196.0,
      kToolbarHeight +
          labelsHeight +
          heightOf(lesson.title, drawnTitle, titleWidth / titleGrowth) *
              titleGrowth +
          28,
    );
    // While the bar closes, the title shrinks and can need a line more than at the end.
    // The closed bar is high enough that the title fits at every step on the way.
    var closedHeight = math.max(
      kToolbarHeight,
      heightOf(lesson.title, drawnTitle, titleWidth) + 20,
    );
    const steps = 20;
    for (var i = 0; i < steps && titleGrowth > 1; i++) {
      final open = i / steps;
      final scale = 1 + (titleGrowth - 1) * (i + 1) / steps;
      final needed =
          heightOf(lesson.title, drawnTitle, titleWidth / scale) * scale + 12;
      closedHeight = math.max(
        closedHeight,
        (needed - open * openHeight) / (1 - open),
      );
    }

    return Scaffold(
      backgroundColor: section.pageIn(context),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            collapsedHeight: closedHeight,
            expandedHeight: openHeight,
            backgroundColor: section.barIn(context),
            foregroundColor: Colors.white,
            actions: [SaveButton(kind: SavedKind.lesson, id: lesson.id)],
            flexibleSpace: FlexibleSpaceBar(
              expandedTitleScale: titleGrowth,
              titlePadding: const EdgeInsetsDirectional.only(
                start: titleStart,
                bottom: 10,
                end: titleEnd,
              ),
              title: Text(lesson.title, style: titleStyle),
              background: Padding(
                padding: const EdgeInsets.fromLTRB(
                  titleStart,
                  kToolbarHeight,
                  edge,
                  0,
                ),
                child: _FadesOnScroll(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      SubjectChip(section: section, onDark: true),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            sliver: LessonBody(
              lessonId: lesson.id,
              color: section.color,
              blockData: visible,
              head: [
                if (lesson.status != 'reviewed')
                  _StatusBanner(status: lesson.status),
                Text(
                  lesson.summary,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 16),
                LearnWithCardsButton(section: section, lesson: lesson),
                if (content.prerequisitesOf(lesson.id) case final before
                    when before.isNotEmpty) ...[
                  LessonLinks(
                    title: 'Builds on',
                    icon: Icons.foundation,
                    lessonIds: before,
                    color: section.color,
                  ),
                  const SizedBox(height: 16),
                ],
                if (content.people.toKnowIn(lesson.id) case final people
                    when people.isNotEmpty && !lesson.isPlaceholder) ...[
                  PeopleToKnow(people: people, color: section.color),
                  const SizedBox(height: 16),
                ],
              ],
              blocks: [
                for (final block in visible)
                  [
                    if (GridScope.maybeOf(context)
                            ?.before(lesson.id, lesson.blocks.indexOf(block))
                        case final grid?) ...[
                      RulingsGridView(
                        grid: grid,
                        lesson: lesson,
                        section: section,
                        track: track,
                        content: content,
                      ),
                      const SizedBox(height: 16),
                    ],
                    LessonBlock(
                      block: block,
                      section: section,
                      track: track,
                      content: content,
                    ),
                    const SizedBox(height: 16),
                  ],
              ],
              tail: [
                if (lesson.terms.isNotEmpty) ...[
                  Text(
                    'Words in this lesson',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.of(context).muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in lesson.terms)
                        ActionChip(
                          label: _TermLabel(term: content.terms[t], id: t),
                          backgroundColor: AppColors.of(context).tint(
                            const Color(0xFF3730A3),
                            const Color(0xFFE8EDFF),
                          ),
                          labelStyle: TextStyle(
                            color: AppColors.of(context).readable(
                              const Color(0xFF3730A3),
                              const Color(0xFFE8EDFF),
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide.none,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => WordScreen(termId: t),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (lesson.openIssues.isNotEmpty && !lesson.isPlaceholder) ...[
                  const SizedBox(height: 8),
                  _OpenIssues(issues: lesson.openIssues),
                ],
                if (content.leadsTo(lesson.id) case final after
                    when after.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  LessonLinks(
                    title: 'Leads to',
                    icon: Icons.trending_up,
                    lessonIds: after,
                    color: section.color,
                  ),
                ],
                const SizedBox(height: 24),
                if (!lesson.isPlaceholder)
                  LessonNoteCard(lessonId: lesson.id, color: section.color),
                CheckYourselfCard(lessonId: lesson.id, color: section.color),
                // A lesson that is not written yet cannot be marked as done.
                if (!lesson.isPlaceholder && lesson.status != 'broken')
                  LessonDoneButton(lessonId: lesson.id, color: section.color),
                if (reportService.enabled && !lesson.isPlaceholder) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.of(context).muted,
                    ),
                    onPressed: () => openReport(
                      context,
                      lessonId: lesson.id,
                      lessonTitle: lesson.title,
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Report a problem with this lesson'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The labels above the title in the open bar. They are gone after the first few
/// pixels of scrolling, before the title slides up to where they are.
class _FadesOnScroll extends StatelessWidget {
  const _FadesOnScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bar = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final scrolled = bar == null ? 0.0 : bar.maxExtent - bar.currentExtent;
    return Align(
      alignment: Alignment.topLeft,
      child: Opacity(
        opacity: (1 - scrolled / 12).clamp(0, 1).toDouble(),
        child: child,
      ),
    );
  }
}

/// Marks a lesson as done, or as not done again.
class LessonDoneButton extends StatelessWidget {
  const LessonDoneButton({
    super.key,
    required this.lessonId,
    required this.color,
  });

  final String lessonId;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    final done = track.done.contains(lessonId);
    return done
        ? OutlinedButton.icon(
            onPressed: () => track.toggleDone(lessonId),
            icon: Icon(
              Icons.check_circle,
              color: AppColors.of(context).readable(color),
            ),
            label: const Text('Done. Tap to mark as not done'),
          )
        : FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final game = GameScope.maybeOf(context);
              final before = (xp: game?.xp ?? 0, level: game?.level ?? 0);
              await track.toggleDone(lessonId);
              if (!context.mounted) return;
              if (game != null) {
                showXpEarned(context, game, game.xp - before.xp, before.level);
                game.takeMoment();
              }
              // Tells the cards, if it was tapped there, to close the lesson as well.
              await Navigator.of(context).maybePop(true);
            },
            icon: const Icon(Icons.check),
            label: const Text('Mark as done'),
          );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final text = switch (status) {
      'placeholder' => 'Placeholder: this lesson is not written yet.',
      'broken' => 'This lesson could not be loaded.',
      'draft' => 'Draft: some quotes in this lesson still need checking.',
      _ => 'Sourced: every quote is checked against its edition. What is still open is listed at the end.',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.of(context).line),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
      ),
    );
  }
}

/// A word chip's label: the Arabic word above its transliteration, never a bare id.
class _TermLabel extends StatelessWidget {
  const _TermLabel({required this.term, required this.id});

  final Term? term;
  final String id;

  @override
  Widget build(BuildContext context) {
    final t = term;
    if (t == null) return Text(displayName(id));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(text: t.arabic, locale: ArabicText.locale),
          textDirection: TextDirection.rtl,
          locale: ArabicText.locale,
          style: const TextStyle(
            fontFamily: 'NotoNaskhArabic',
            // Arabic letters join, so the spacing setting never applies.
            letterSpacing: 0,
            wordSpacing: 0,
            fontSize: 17,
            height: 1.5,
          ),
        ),
        Text(
          t.transliteration,
          style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

/// The lesson's open issues, so the learner can see what has not been checked yet.
class _OpenIssues extends StatelessWidget {
  const _OpenIssues({required this.issues});

  final List<String> issues;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.of(context).muted;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        leading: Icon(Icons.fact_check_outlined, color: muted),
        title: Text(
          'Still being checked (${issues.length})',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        children: [
          for (final i in issues)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: TextStyle(color: muted)),
                  Expanded(
                    child: Text(
                      i,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Links to the lessons this one builds on, or that build on it. Advice only:
/// every lesson stays open whatever has been done.
class LessonLinks extends StatelessWidget {
  const LessonLinks({
    super.key,
    required this.title,
    required this.icon,
    required this.lessonIds,
    required this.color,
  });

  final String title;
  final IconData icon;
  final List<String> lessonIds;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final muted = AppColors.of(context).muted;
    final done = lessonIds.where(track.done.contains).length;
    return Material(
      color: AppColors.of(context).card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: AppColors.of(context).line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: AppColors.of(context).readable(color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                ),
                if (title == 'Builds on')
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      '$done of ${lessonIds.length} done',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ),
              ],
            ),
            for (final id in lessonIds)
              Builder(
                builder: (context) {
                  final lesson = content.lessonNow(id);
                  final section = content.sectionOfLesson(id);
                  final isDone = track.done.contains(id);
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.only(left: 0, right: 8),
                    leading: Icon(
                      isDone ? Icons.check_circle : Icons.circle_outlined,
                      color: isDone ? section.color : const Color(0xFF94A3B8),
                      semanticLabel: isDone ? 'Done' : 'Not done yet',
                    ),
                    title: Text(
                      lesson.title,
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      lesson.isPlaceholder
                          ? '${section.short} · Not written yet'
                          : section.short,
                      style: TextStyle(
                        fontSize: 12,
                        color: section.inkIn(context),
                      ),
                    ),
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
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
