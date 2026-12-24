import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'map_paint.dart';
import 'map_plan.dart';

/// How the map marks a topic that has just been passed. Testers rate these under Settings >
/// Feedback on new options (question "map-moments").
enum MomentKind {
  /// The topic fills, then light runs along the lines to what it opens.
  light,

  /// The topic fills and one wide ring spreads from it.
  ring,

  /// Light runs along the path that led to the topic, and then it fills.
  path;

  static const usual = light;
}

/// One moment on a subject's map. The map itself stands still; only this moves.
class MapMoment {
  MapMoment(this.plan, this.nodeId, this.kind, {this.opened = const {}});

  final SubjectPlan plan;
  final String nodeId;
  final MomentKind kind;

  /// The topics that this one has just opened.
  final Set<String> opened;

  static const seconds = 2.9;
  static const _wait = 0.35; // until the page has slid away

  /// The lines from the start to the topic.
  late final List<MapEdge> _way = () {
    final out = <MapEdge>[];
    MapNode? at = plan.nodes.where((n) => n.id == nodeId).firstOrNull;
    while (at != null) {
      final e = plan.edges.where((e) => e.to == at).firstOrNull;
      if (e == null) break;
      out.insert(0, e);
      at = e.from;
    }
    // Only the last steps, so that the light does not come from far outside the view.
    return out.length > 4 ? out.sublist(out.length - 4) : out;
  }();

  double get _fillAt => _wait + (kind == MomentKind.path ? 0.75 : 0);

  /// When the topic is seen to fill, for the sound and the vibration.
  Duration get hitAt =>
      Duration(milliseconds: ((_fillAt + 0.15) * 1000).round());

  static double _part(double t, double from, double length) =>
      ((t - from) / length).clamp(0.0, 1.0);

  /// How far the passed topic has filled after [t] seconds.
  double fill(double t) =>
      Curves.easeOutCubic.transform(_part(t, _fillAt, 0.6));

  /// How far what it opened has appeared.
  double open(double t) => _part(t, _fillAt + 1, 0.3);

  void paint(MapPen pen, double t, Color subject) {
    final color = pen.style.colors.ink;
    void run(MapEdge e, double from, double length) {
      final p = _part(t, from, length);
      if (p <= 0 || p >= 1) return;
      final q = Curves.easeInOut.transform(p);
      pen.part(e.points, math.max(0, q - 0.4), q, color, 5);
    }

    if (kind == MomentKind.path) {
      final each = 0.75 / math.max(1, _way.length);
      for (final (i, e) in _way.indexed) {
        run(e, _wait + i * each, each * 1.6);
      }
    }
    for (final e in plan.edges) {
      if (kind != MomentKind.ring && opened.contains(e.to?.id)) {
        run(e, _fillAt + 0.35, 0.8);
      }
    }
    final node = plan.nodes.where((n) => n.id == nodeId).firstOrNull;
    if (node == null) return;
    final wide = kind == MomentKind.ring;
    final p = _part(t, _fillAt, wide ? 1.4 : 0.8);
    if (p <= 0 || p >= 1) return;
    pen.circle(
      node.at,
      node.radius * (1 + (wide ? 3 : 0.7) * Curves.easeOutCubic.transform(p)) +
          3,
      color.withValues(alpha: 0.95 * (1 - p)),
      3.4 * (1 - p * 0.5),
    );
  }
}
