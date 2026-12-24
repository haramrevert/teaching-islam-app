import '../models/content.dart';
import 'choices.dart';
import 'track.dart';

enum StageStatus { done, active, optional, locked }

class StageView {
  StageView(this.stage, this.steps, this.status);

  final RoadmapStage stage;
  final List<RoadmapStep> steps;
  final StageStatus status;
}

bool stepDone(RoadmapStep step, Track t) {
  if (step.choice != null) return choices[step.choice]!.isMade(t);
  return t.done.contains(step.lessonId);
}

/// Works out which stages this learner sees and where they are on them.
/// A stage is locked while an earlier stage still has a choice to make.
///
/// A learner who chose "Keep comparing" sees the lessons of every tradition
/// (Sunni first, then the Shia branches), but none of the choices that belong
/// to one tradition.
List<StageView> buildRoadmap(List<RoadmapStage> stages, Track t) {
  final comparing = t.family == 'other';
  final views = <StageView>[];
  var blocked = false;
  for (final stage in stages) {
    final stageMatches = t.matches(stage.when);
    if (!stageMatches && !comparing) continue;
    final steps = stage.steps
        .where(
          (s) =>
              stageMatches && t.matches(s.when) ||
              comparing && s.lessonId != null,
        )
        .toList();
    if (steps.isEmpty) continue;
    final allDone = steps.every((s) => stepDone(s, t));
    final StageStatus status;
    if (blocked) {
      status = StageStatus.locked;
    } else if (allDone) {
      status = StageStatus.done;
    } else if (stage.optionalFor.contains(t.knowledge)) {
      status = StageStatus.optional;
    } else {
      status = StageStatus.active;
    }
    views.add(StageView(stage, steps, status));
    if (steps.any((s) => s.choice != null && !stepDone(s, t))) blocked = true;
  }
  return views;
}

/// The first step still to do, skipping stages marked optional for this learner.
/// Lessons for which [ready] says false (not written yet) are skipped, so an
/// unwritten lesson never stands in the way of the next one.
RoadmapStep? nextStep(
  List<StageView> views,
  Track t, {
  bool Function(String lessonId)? ready,
}) {
  for (final v in views) {
    if (v.status != StageStatus.active) continue;
    for (final s in v.steps) {
      if (s.lessonId != null && ready != null && !ready(s.lessonId!)) continue;
      if (!stepDone(s, t)) return s;
    }
  }
  return null;
}

/// When only optional stages are left, the first optional step still to do, so that My path
/// offers something rather than nothing.
RoadmapStep? optionalStep(
  List<StageView> views,
  Track t, {
  bool Function(String lessonId)? ready,
}) => nextStep(views, t, ready: ready) != null
    ? null
    : views
          .where((v) => v.status == StageStatus.optional)
          .expand((v) => v.steps)
          .where((s) => !stepDone(s, t))
          .where(
            (s) => s.lessonId == null || ready == null || ready(s.lessonId!),
          )
          .firstOrNull;
