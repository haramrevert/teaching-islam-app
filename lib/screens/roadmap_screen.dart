import 'package:material_ui/material_ui.dart';

import '../features/game/game_store.dart';
import '../features/game/game_widgets.dart';
import '../features/progress/progress_screen.dart';
import '../features/start/map_window.dart';
import '../features/start/path_picture.dart';
import '../features/today/today_box.dart';
import '../main.dart';
import '../models/content.dart';
import '../state/choices.dart';
import '../state/roadmap_logic.dart';
import '../state/track.dart';
import 'choice_screen.dart';
import 'lesson_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_look.dart';

/// The learner's path: stages in order, split by the choices they make.
class RoadmapScreen extends StatelessWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final views = buildRoadmap(content.roadmap, track);
    final next = nextStep(
      views,
      track,
      ready: (id) => !content.lessonNow(id).isPlaceholder,
    );
    // When only optional stages are left, offer the first optional step rather than nothing.
    final optionalNext = next != null
        ? null
        : views
              .where((v) => v.status == StageStatus.optional)
              .expand((v) => v.steps)
              .where((s) => !stepDone(s, track))
              .where(
                (s) =>
                    s.lessonId == null ||
                    !content.lessonNow(s.lessonId!).isPlaceholder,
              )
              .firstOrNull;
    final total = views.fold<int>(0, (n, v) => n + v.steps.length);
    final doneCount = views.fold<int>(
      0,
      (n, v) => n + v.steps.where((s) => stepDone(s, track)).length,
    );

    final progress = PathProgress(done: doneCount, total: total);
    final upNext = next != null
        ? NextCard(step: next)
        : optionalNext != null
        ? NextCard(
            step: optionalNext,
            label: 'Only optional stages are left. Next:',
          )
        : views.isNotEmpty && views.every((v) => v.status == StageStatus.done)
        ? Text(
            'You have finished every stage on your path. Explore has the rest of the app.',
            style: TextStyle(fontSize: 14, color: AppColors.of(context).ink),
          )
        : const SizedBox.shrink();
    final nextLesson = (next ?? optionalNext)?.lessonId;
    final picture = AppLook.of(context).startPicture;
    final drawn = picture != StartPicture.none && picture != StartPicture.map;
    // Before a choice, and at the end of the path, there is no lesson to show on the map.
    final hasMap =
        picture == StartPicture.map &&
        nextLesson != null &&
        MapWindow.treeOf(context, nextLesson) != null;
    final here = views.indexWhere(
      (v) => v.steps.contains(next ?? optionalNext),
    );
    final current = here < 0 ? views.length - 1 : here;
    final accent = AppColors.of(context).accent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (hasMap) ...[
          MapWindow(lessonId: nextLesson),
          upNext,
          const SizedBox(height: 12),
          const GameRow(),
          const TodayEntry(),
          const SizedBox(height: 12),
          progress,
        ] else if (drawn && views.isNotEmpty) ...[
          PathPicture(
            stages: [
              for (final v in views)
                [
                  for (final s in v.steps)
                    (
                      done: stepDone(s, track),
                      color: s.lessonId == null
                          ? accent
                          : content.sectionOfLesson(s.lessonId!).color,
                    ),
                ],
            ],
            current: current,
            title: views[current].stage.title,
          ),
          const SizedBox(height: 16),
          upNext,
          const SizedBox(height: 12),
          const GameRow(),
          const TodayEntry(),
          // The picture says how far the learner is. With XP on, the reading is behind
          // the level card.
          if (GameScope.shownOf(context) == null)
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ReadingButton(),
            ),
        ] else ...[
          const GameRow(),
          progress,
          const SizedBox(height: 16),
          upNext,
          const TodayEntry(),
        ],
        const SizedBox(height: 8),
        for (final (i, v) in views.indexed) _StageCard(view: v, number: i + 1),
      ],
    );
  }
}

/// How far along the path the learner is, and the way to everything they read.
class PathProgress extends StatelessWidget {
  const PathProgress({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              '$done of $total steps done',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          ),
          // With XP on, it is on the progress page behind the level card.
          if (GameScope.shownOf(context) == null)
            const Flexible(child: ReadingButton()),
        ],
      ),
      const SizedBox(height: 6),
      // The line above says it in words; a screen reader would add a bare "3" to it.
      ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 8,
            color: AppColors.of(context).accent,
            backgroundColor: AppColors.of(context).accentBorder,
          ),
        ),
      ),
    ],
  );
}

/// The way to everything the learner has read.
class ReadingButton extends StatelessWidget {
  const ReadingButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProgressScreen())),
    icon: const Icon(Icons.grid_view_rounded, size: 18),
    label: const Text('Your reading'),
  );
}

void openStep(BuildContext context, RoadmapStep step) {
  final content = ContentScope.of(context);
  final route = step.choice != null
      ? MaterialPageRoute<void>(
          builder: (_) => ChoiceScreen(choiceKey: step.choice!),
        )
      : MaterialPageRoute<void>(
          builder: (_) => LessonScreen(
            section: content.sectionOfLesson(step.lessonId!),
            lesson: content.lessonNow(step.lessonId!),
          ),
        );
  Navigator.of(context).push(route);
}

String stepTitle(BuildContext context, RoadmapStep step) => step.choice != null
    ? 'Choose: ${choices[step.choice]!.title}'
    : ContentScope.of(context).lessonNow(step.lessonId!).title;

/// The one thing to do next.
class NextCard extends StatelessWidget {
  const NextCard({super.key, required this.step, this.label});

  final RoadmapStep step;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final look = AppLook.of(context);
    return Material(
      color: c.accent,
      borderRadius: AppLook.of(context).round(16),
      child: InkWell(
        borderRadius: AppLook.of(context).round(16),
        onTap: () => openStep(context, step),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label ??
                          (step.choice != null
                              ? 'Next: a choice'
                              : 'Continue with'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Color.lerp(c.onAccent, c.accent, 0.1),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stepTitle(context, step),
                      style: look.title(
                        TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: c.onAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, color: c.onAccent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Which stage cards the learner opened or closed during this session. Without this,
/// a card scrolled off screen is rebuilt in its default state and pops open again.
final Map<String, bool> _openStages = {};

class _StageCard extends StatelessWidget {
  const _StageCard({required this.view, required this.number});

  final StageView view;
  final int number;

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    final locked = view.status == StageStatus.locked;
    final badge = switch (view.status) {
      StageStatus.done => 'Done',
      StageStatus.optional => 'Optional for you',
      StageStatus.locked => 'After your choice',
      StageStatus.active => null,
    };

    // Locked stages use a lock icon and muted (still readable) colours, not transparency.
    return Card(
      elevation: 0,
      color: AppColors.of(context).card,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: AppLook.of(context).round(14),
        side: BorderSide(color: AppColors.of(context).line),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('stage-${view.stage.id}'),
          initiallyExpanded:
              _openStages[view.stage.id] ?? view.status == StageStatus.active,
          onExpansionChanged: (open) => _openStages[view.stage.id] = open,
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: view.status == StageStatus.done
                ? AppColors.of(context).accent
                : (locked
                      ? AppColors.of(context).subtle
                      : AppColors.of(context).accentPanel),
            child: view.status == StageStatus.done
                ? Icon(
                    Icons.check,
                    size: 18,
                    color: AppColors.of(context).onAccent,
                  )
                : locked
                ? Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: AppColors.of(context).muted,
                    semanticLabel: 'Locked',
                  )
                : Text(
                    '$number',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context).accentInk,
                    ),
                  ),
          ),
          title: Text(
            view.stage.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: locked
                  ? AppColors.of(context).muted
                  : AppColors.of(context).ink,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                view.stage.summary,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.of(context).muted,
                ),
              ),
              if (badge != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: locked
                          ? AppColors.of(context).muted
                          : AppColors.of(context).accentInk,
                    ),
                  ),
                ),
            ],
          ),
          children: [
            for (final step in view.steps)
              _StepTile(step: step, done: stepDone(step, track)),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step, required this.done});

  final RoadmapStep step;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    final isChoice = step.choice != null;
    final Color color;
    final String? chosen;
    if (isChoice) {
      color = AppColors.of(context).accent;
      chosen = choices[step.choice]!.currentLabel(track);
    } else {
      color = ContentScope.of(context).sectionOfLesson(step.lessonId!).color;
      chosen = null;
    }
    final lesson = isChoice
        ? null
        : ContentScope.of(context).lessonNow(step.lessonId!);
    return ListTile(
      dense: true,
      leading: Icon(
        done
            ? Icons.check_circle
            : (isChoice ? Icons.call_split : Icons.circle_outlined),
        color: AppColors.of(context).readable(color),
      ),
      title: Text(
        stepTitle(context, step),
        style: TextStyle(
          fontWeight: isChoice ? FontWeight.w700 : FontWeight.w500,
          color: AppColors.of(context).ink,
        ),
      ),
      subtitle: chosen != null
          ? Text('Your choice: $chosen')
          : (lesson != null && lesson.isPlaceholder
                ? const Text('Not written yet')
                : null),
      onTap: () => openStep(context, step),
    );
  }
}
