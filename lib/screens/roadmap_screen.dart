import 'package:material_ui/material_ui.dart';

import '../features/progress/progress_screen.dart';
import '../features/review/review_widgets.dart';
import '../main.dart';
import '../models/content.dart';
import '../state/choices.dart';
import '../state/roadmap_logic.dart';
import '../state/track.dart';
import 'choice_screen.dart';
import 'lesson_screen.dart';

const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _accent = Color(0xFF7E22CE);

/// The learner's path: stages in order, split by the choices they make.
class RoadmapScreen extends StatelessWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final views = buildRoadmap(content.roadmap, track);
    final next = nextStep(views, track);
    final total = views.fold<int>(0, (n, v) => n + v.steps.length);
    final doneCount = views.fold<int>(0, (n, v) => n + v.steps.where((s) => stepDone(s, track)).length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('$doneCount of $total steps done',
                  style: const TextStyle(fontSize: 13, color: _muted)),
            ),
            TextButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ProgressScreen())),
              icon: const Icon(Icons.grid_view_rounded, size: 18),
              label: const Text('Your map'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : doneCount / total,
            minHeight: 8,
            color: _accent,
            backgroundColor: const Color(0xFFE9D5FF),
          ),
        ),
        const SizedBox(height: 16),
        if (next != null) _NextCard(step: next),
        const ReviewEntryCard(),
        const SizedBox(height: 8),
        for (final (i, v) in views.indexed) _StageCard(view: v, number: i + 1),
      ],
    );
  }
}

void openStep(BuildContext context, RoadmapStep step) {
  final content = ContentScope.of(context);
  final route = step.choice != null
      ? MaterialPageRoute<void>(builder: (_) => ChoiceScreen(choiceKey: step.choice!))
      : MaterialPageRoute<void>(
          builder: (_) => LessonScreen(
                section: content.sectionOfLesson(step.lessonId!),
                lesson: content.lessonNow(step.lessonId!),
              ));
  Navigator.of(context).push(route);
}

String stepTitle(BuildContext context, RoadmapStep step) => step.choice != null
    ? 'Choose: ${choices[step.choice]!.title}'
    : ContentScope.of(context).lessonNow(step.lessonId!).title;

class _NextCard extends StatelessWidget {
  const _NextCard({required this.step});

  final RoadmapStep step;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _accent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openStep(context, step),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(step.choice != null ? 'Next: a choice' : 'Continue with',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFF3E8FD))),
                const SizedBox(height: 4),
                Text(stepTitle(context, step),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ),
            const Icon(Icons.arrow_forward, color: Colors.white),
          ]),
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

    return Opacity(
      opacity: locked ? 0.55 : 1,
      child: Card(
        elevation: 0,
        color: Colors.white,
        margin: const EdgeInsets.only(top: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey('stage-${view.stage.id}'),
            initiallyExpanded: _openStages[view.stage.id] ?? view.status == StageStatus.active,
            onExpansionChanged: (open) => _openStages[view.stage.id] = open,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: view.status == StageStatus.done ? _accent : const Color(0xFFF3E8FD),
              child: view.status == StageStatus.done
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : Text('$number', style: const TextStyle(fontWeight: FontWeight.w700, color: _accent)),
            ),
            title: Text(view.stage.title, style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(view.stage.summary, style: const TextStyle(fontSize: 13, color: _muted)),
              if (badge != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(badge,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _accent)),
                ),
            ]),
            children: [
              for (final step in view.steps)
                _StepTile(step: step, done: stepDone(step, track)),
            ],
          ),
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
      color = _accent;
      chosen = choices[step.choice]!.currentLabel(track);
    } else {
      color = ContentScope.of(context).sectionOfLesson(step.lessonId!).color;
      chosen = null;
    }
    final lesson = isChoice ? null : ContentScope.of(context).lessonNow(step.lessonId!);
    return ListTile(
      dense: true,
      leading: Icon(
        done ? Icons.check_circle : (isChoice ? Icons.call_split : Icons.circle_outlined),
        color: color,
      ),
      title: Text(stepTitle(context, step),
          style: TextStyle(fontWeight: isChoice ? FontWeight.w700 : FontWeight.w500, color: _ink)),
      subtitle: chosen != null
          ? Text('Your choice: $chosen')
          : (lesson != null && lesson.isPlaceholder ? const Text('Not written yet') : null),
      onTap: () => openStep(context, step),
    );
  }
}
