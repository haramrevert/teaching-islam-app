import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import 'map_paint.dart';
import 'map_plan.dart';
import 'map_view.dart';
import 'subject_map.dart' show SubjectTermText;

/// Every subject on one map. Tapping one shows what it builds on and opens its own map.
class MainMap extends StatefulWidget {
  const MainMap({
    super.key,
    required this.subjects,
    required this.onOpen,
    this.next,
    this.onNext,
  });

  final List<MapSubject> subjects;
  final void Function(String subjectId) onOpen;

  /// The topic to work on now.
  final String? next;
  final VoidCallback? onNext;

  @override
  State<MainMap> createState() => _MainMapState();
}

class _MainMapState extends State<MainMap> {
  final _camera = MapCamera();
  String? _chosen;

  /// The dot that was tapped, once the map is large enough to tell one from another.
  String? _dot;
  Offset? _dotAt;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  /// The card stands above or below the subject it is about, and never covers it.
  (bool onTop, double height) _cardPlace(MainPlan plan) {
    final at =
        _dotAt ??
        plan.hubs.where((h) => h.subject.id == _chosen).firstOrNull?.at ??
        Offset.zero;
    final all = _camera.view.height;
    final y = _camera.toScreen(at).dy.clamp(0.0, all);
    final onTop = y > all / 2;
    return (onTop, math.max(all / 3, (onTop ? y : all - y) - 48));
  }

  void _tap(MainPlan plan, Offset at, double zoom) {
    String? best, dot;
    Offset? dotAt;
    var nearest = 28 / zoom;
    void near(String id, Offset p, double r, [String? title]) {
      final d = (p - at).distance - r;
      if (d < nearest) {
        nearest = d;
        best = id;
        dot = zoom < 0.55 ? null : title;
        dotAt = dot == null ? null : p;
      }
    }

    for (final h in plan.hubs) {
      near(h.subject.id, h.at, 27);
    }
    if (plan.core case final core?) near(core.id, Offset.zero, 24);
    for (final MapEntry(:key, :value) in plan.nodes.entries) {
      for (final n in value) {
        near(key, n.at, n.radius, n.title);
      }
    }
    setState(() {
      _chosen = best;
      _dot = dot;
      _dotAt = dotAt;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plan = MainPlan(widget.subjects);
    final style = MapStyle.of(context);
    final chosen = plan.subjects.where((s) => s.id == _chosen).firstOrNull;
    return Stack(
      fit: StackFit.expand,
      children: [
        const MapBackdrop(),
        MapView(
          bounds: plan.bounds,
          maxZoom: 1.05,
          camera: _camera,
          // All of it, or nearer when large names would not fit.
          start: (view) => (
            plan.bounds.center,
            // On a phone lying on its side all of it would be tiny: start with the middle.
            math.max(view.shortestSide, 320) /
                plan.bounds.width *
                math.max(1, MediaQuery.textScalerOf(context).scale(1)),
          ),
          onTap: (at, zoom) => _tap(plan, at, zoom),
          bottomLeft: chosen != null
              ? null
              : FilledButton(
                  onPressed: widget.onNext,
                  child: const Text('What’s next'),
                ),
          builder: (context, camera) => ListenableBuilder(
            listenable: camera,
            builder: (context, _) => CustomPaint(
              painter: _MainPainter(
                plan: plan,
                style: style,
                camera: camera,
                chosen: chosen?.id,
                next: widget.next,
                base: DefaultTextStyle.of(context).style,
                scaler: MediaQuery.textScalerOf(context),
                onChoose: (id) => setState(() {
                  _chosen = id;
                  _dot = null;
                  _dotAt = null;
                }),
              ),
              size: Size.infinite,
            ),
          ),
        ),
        if ((chosen, _cardPlace(plan)) case (
          final chosen?,
          (final onTop, final height),
        ))
          Positioned(
            left: 12,
            right: 12,
            top: onTop ? 12 : null,
            bottom: onTop ? null : 12,
            child: _SubjectCard(
              subject: chosen,
              plan: plan,
              dot: _dot,
              height: height,
              onOpen: () => widget.onOpen(chosen.id),
              onClose: () => setState(() => _chosen = null),
            ),
          ),
      ],
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.subject,
    required this.plan,
    required this.dot,
    required this.height,
    required this.onOpen,
    required this.onClose,
  });

  final MapSubject subject;
  final MainPlan plan;

  /// The topic whose dot was tapped.
  final String? dot;

  /// The most it may take. What does not fit scrolls.
  final double height;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final look = AppLook.of(context);
    final byId = {for (final s in plan.subjects) s.id: s.title};
    final from = {
      for (final l in plan.links)
        if (l.to == subject.id) l.from,
    };
    final to = {
      for (final l in plan.links)
        if (l.from == subject.id) l.to,
    };
    final lines = [
      if (dot case final dot?) 'Topic: $dot',
      if (subject.about.isNotEmpty) subject.about,
      if (subject.id == MainPlan.coreId)
        'The other subjects build on it.'
      else
        for (final (words, ids) in [
          ('Builds on', from.difference(to)),
          ('Leads to', to.difference(from)),
          // Some topics of each build on topics of the other.
          ('Goes hand in hand with', from.intersection(to)),
        ])
          if (ids.isNotEmpty)
            '$words: ${[for (final id in ids) ?byId[id]].join(', ')}',
    ];
    return Material(
      color: c.card,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: look.round(16),
        side: BorderSide(color: c.line),
      ),
      child: Container(
        constraints: BoxConstraints(maxHeight: height),
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    subject.title,
                    style: look.title(
                      TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.readable(subject.color),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: _ShowsMore(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subject.term case final term?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SubjectTermText(term, align: TextAlign.start),
                      ),
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(right: 10, bottom: 4),
                        child: Text(
                          line,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: c.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(onPressed: onOpen, child: const Text('Open its map')),
          ],
        ),
      ),
    );
  }
}

class _MainPainter extends CustomPainter {
  _MainPainter({
    required this.plan,
    required this.style,
    required this.camera,
    required this.chosen,
    required this.next,
    required this.base,
    required this.scaler,
    required this.onChoose,
  }) : _center = camera.center,
       _zoom = camera.zoom;

  final MainPlan plan;
  final MapStyle style;
  final MapCamera camera;
  final Offset _center;
  final double _zoom;
  final String? chosen;
  final String? next;
  final TextStyle base;
  final TextScaler scaler;
  final void Function(String id) onChoose;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = MapPen(canvas, style);
    final z = camera.zoom;
    Offset p(Offset o) => camera.toScreen(o);
    List<Offset> ps(List<Offset> l) => [for (final o in l) p(o)];
    pen
      ..circle(
        p(Offset.zero),
        MainPlan.ring * z,
        style.circle,
        math.max(1.2, 3 * z),
      )
      ..circle(
        p(Offset.zero),
        plan.outer * z,
        style.faintFill,
        math.max(1, 2 * z),
      );
    final hubs = {for (final h in plan.hubs) h.subject.id: h};
    for (final l in plan.links) {
      final a = hubs[l.from]!, b = hubs[l.to]!;
      final hot = chosen == l.from || chosen == l.to;
      final mid = p((a.at + b.at) * 0.3), to = p(b.at);
      canvas.drawPath(
        Path()
          ..moveTo(p(a.at).dx, p(a.at).dy)
          ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hot
              ? 2.4
              : math.max(0.8, (1 + l.count * 0.5) * z * 1.4)
          ..color = style
              .subject(a.subject.color)
              .withValues(alpha: hot ? 0.95 : 0.3),
      );
    }
    final quiet = Color.lerp(style.colors.muted, style.colors.ink, 0.3)!;
    for (final s in plan.subjects) {
      for (final e in plan.edges[s.id]!) {
        final done = e.isDone && !e.plain;
        final lit = !e.plain && (e.to == null ? s.progress > 0 : e.isLit);
        pen.line(
          ps(e.points),
          done
              ? style.done(s.color)
              : lit
              ? quiet
              : style.faint,
          math.max(1, (lit ? 3.6 : 2.4) * z),
        );
      }
      for (final n in plan.nodes[s.id]!) {
        pen.node(
          n,
          p(n.at),
          math.max(2.6, n.radius * z),
          s.color,
          next: n.id == next,
          zoom: z,
        );
      }
    }
    for (final h in plan.hubs) {
      pen.hub(
        p(h.at),
        math.max(6, 27 * z),
        h.subject.color,
        h.subject.progress,
      );
    }
    if (plan.core case final core?) {
      pen.hub(p(Offset.zero), math.max(6, 24 * z), core.color, core.progress);
    }
    _names(canvas, size, z);
  }

  /// The subjects' names, each at the first place where it covers no other name.
  void _names(Canvas canvas, Size size, double z) {
    // The zoom buttons cover the corner.
    final taken = <Rect>[
      Rect.fromLTRB(
        size.width - 62,
        size.height - 158,
        size.width,
        size.height,
      ),
    ];
    void name(MapSubject s, List<Offset> places) {
      final color = Color.lerp(style.subject(s.color), style.colors.ink, 0.4)!;
      final text = TextPainter(
        text: TextSpan(
          text: s.short,
          style: base.merge(style.label(strong: true)).copyWith(color: color),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        textScaler: scaler,
        // Two words stand below each other, so that neighbours keep their room.
      )..layout();
      text.layout(maxWidth: math.max(text.minIntrinsicWidth, scaler.scale(88)));
      // Where every place touches another name, the one that covers least.
      Rect? best;
      var least = double.infinity;
      for (final at in places) {
        final c = Offset(
          at.dx.clamp(
            text.width / 2 + 4,
            math.max(text.width / 2 + 4, size.width - text.width / 2 - 4),
          ),
          at.dy,
        );
        final box = Rect.fromCenter(
          center: c,
          width: text.width + 6,
          height: text.height,
        );
        var covered = 0.0;
        for (final t in taken.where(box.overlaps)) {
          final both = box.intersect(t);
          covered += both.width * both.height;
        }
        if (covered < least) {
          least = covered;
          best = box;
        }
        if (covered == 0) break;
      }
      // Rather no name than two on top of each other: a tap or zooming in still tells.
      if (best != null && least < best.width * best.height * 0.08) {
        taken.add(best);
        text.paint(canvas, best.topLeft + const Offset(3, 0));
      }
      text.dispose();
    }

    if (plan.core case final core?) {
      name(core, [camera.toScreen(Offset.zero) + Offset(0, 24 * z + 14)]);
    }
    final byWeight = [...plan.hubs]
      ..sort(
        (a, b) => plan.nodes[b.subject.id]!.length.compareTo(
          plan.nodes[a.subject.id]!.length,
        ),
      );
    for (final h in byWeight) {
      final at = camera.toScreen(h.at);
      if (!(Offset.zero & size).inflate(20).contains(at)) continue;
      name(h.subject, [
        for (final aside in const [0.0, 10.0, -10.0, 20.0, -20.0, 32.0, -32.0])
          for (final r
              in z > 0.6
                  ? const [312.0, 262.0]
                  : const [440.0, 500.0, 560.0, 310.0, 620.0, 362.0])
            camera.toScreen(Offset.fromDirection(h.angle, r)) +
                Offset(0, aside),
      ]);
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final s in plan.subjects)
          if (camera.toScreen(
                plan.hubs.where((h) => h.subject == s).firstOrNull?.at ??
                    Offset.zero,
              )
              case final at when (Offset.zero & size).contains(at))
            CustomPainterSemantics(
              rect: Rect.fromCenter(center: at, width: 48, height: 48),
              properties: SemanticsProperties(
                button: true,
                label: s.title,
                value: s.progress == 0
                    ? 'Not started'
                    : s.progress == 1
                    ? 'Finished'
                    : 'Started',
                textDirection: TextDirection.ltr,
                onTap: () => onChoose(s.id),
              ),
            ),
      ];

  @override
  bool shouldRepaint(_MainPainter old) =>
      _center != old._center ||
      _zoom != old._zoom ||
      plan != old.plan ||
      style != old.style ||
      chosen != old.chosen ||
      next != old.next ||
      base != old.base ||
      scaler != old.scaler;

  @override
  bool shouldRebuildSemantics(_MainPainter old) => shouldRepaint(old);
}

/// Scrolls when there is more than fits, and shows that there is.
class _ShowsMore extends StatefulWidget {
  const _ShowsMore({required this.child});

  final Widget child;

  @override
  State<_ShowsMore> createState() => _ShowsMoreState();
}

class _ShowsMoreState extends State<_ShowsMore> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    thumbVisibility: true,
    child: SingleChildScrollView(controller: _scroll, child: widget.child),
  );
}
