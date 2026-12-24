import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../../widgets/blocks.dart' show ArabicText;
import '../../widgets/whole_words.dart';
import '../feedback/feedback_store.dart';
import '../feedback/moments.dart';
import '../game/skill_tree.dart';
import '../reading/reading_prefs.dart' show arabicSize;
import '../game/skill_tree_view.dart';
import 'map_moment.dart';
import 'map_paint.dart';
import 'map_plan.dart';
import 'map_view.dart';

/// One subject as a map: its chapters from top to bottom, with every topic named. It knows
/// nothing about rules or saved progress: what it shows comes in, and taps go out.
class SubjectMap extends StatefulWidget {
  const SubjectMap({
    super.key,
    required this.color,
    required this.branches,
    required this.onTopic,
    required this.onBranchTest,
    this.term,
    this.nextId,
    this.moment = MomentKind.usual,
    this.bottomLeft,
    this.buttons = true,
    this.excerpt = false,
  });

  final Color color;
  final List<BranchLook> branches;
  final void Function(String topicId) onTopic;
  final void Function(int branchIndex) onBranchTest;

  /// Shown over the subject's own circle, so that learners pick the word up.
  final SubjectTerm? term;

  /// The topic to work on now. The map opens there.
  final String? nextId;
  final MomentKind moment;
  final Widget? bottomLeft;
  final bool buttons;

  /// True for a small window on the map that shows the part around [nextId].
  final bool excerpt;

  @override
  State<SubjectMap> createState() => _SubjectMapState();
}

class _SubjectMapState extends State<SubjectMap>
    with SingleTickerProviderStateMixin {
  final _view = GlobalKey<MapViewState>();
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (MapMoment.seconds * 1000).round()),
  );
  late SubjectPlan _plan;
  late Map<String, TopicState> _seen;
  MapMoment? _moment;

  /// Passed while another page lay over the map: shown when the learner is back.
  (String, Set<String>)? _waiting;

  Map<String, TopicState> _states() => {
    for (final (i, b) in widget.branches.indexed) ...{
      for (final t in b.topics) t.id: t.state,
      if (b.test case final test?)
        testId(i): switch (test) {
          BranchTestState.locked => TopicState.locked,
          BranchTestState.ready => TopicState.open,
          BranchTestState.passed => TopicState.passed,
        },
    },
  };

  static bool _done(TopicState? s) =>
      s == TopicState.passed || s == TopicState.rooted;

  @override
  void initState() {
    super.initState();
    _seen = _states();
    _clock.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _moment = null);
      }
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SubjectMap old) {
    super.didUpdateWidget(old);
    final now = _states();
    final passed = [
      for (final MapEntry(:key, :value) in now.entries)
        if (_done(value) && _seen.containsKey(key) && !_done(_seen[key])) key,
    ];
    if (passed.isNotEmpty) {
      _waiting = (
        passed.last,
        {
          for (final MapEntry(:key, :value) in now.entries)
            if (value == TopicState.open && _seen[key] == TopicState.locked)
              key,
        },
      );
    }
    _seen = now;
  }

  void _playWaiting() {
    final (id, opened) = _waiting!;
    _waiting = null;
    final node = _plan.nodes.where((n) => n.id == id).firstOrNull;
    if (node == null) return;
    _view.currentState?.goTo(node.at, _view.currentState!.camera.zoom);
    final moment = MapMoment(_plan, id, widget.moment, opened: opened);
    final still = MediaQuery.disableAnimationsOf(context);
    FeedbackScope.read(context)?.play(
      node.isTest ? Moment.branchPassed : Moment.topicPassed,
      hitAt: still ? null : moment.hitAt,
    );
    if (still) return;
    setState(() => _moment = moment);
    _clock.forward(from: 0);
  }

  SubjectPlan _layOut(BuildContext context, MapStyle style) {
    final scaler = MediaQuery.textScalerOf(context);
    double height(String text, TextStyle s, double width) {
      final p = TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final h = p.height;
      p.dispose();
      return h;
    }

    return SubjectPlan(
      widget.branches,
      labelHeight: (t, w) => height(t, _labelStyle(style, strong: true), w),
      chapterHeight: (t) => height(t, _chapterStyle(style), 250) + 14,
      above: widget.term == null ? 0 : SubjectTermText.heightIn(context) + 8,
    );
  }

  TextStyle _labelStyle(MapStyle s, {bool faded = false, bool strong = false}) {
    // The app's own spacing settings still count.
    return DefaultTextStyle.of(context).style
        .merge(s.label(faded: faded, strong: strong));
  }

  TextStyle _chapterStyle(MapStyle s) => AppLook.of(context).title(
    DefaultTextStyle.of(context).style.merge(
      TextStyle(
        fontFamily: s.look.bodyFont,
        fontSize: 15.5,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: s.subject(widget.color),
      ),
    ),
  );

  /// From the top, with the subject's name, unless the next topic is too far
  /// down to be seen from there.
  static MapSpot _start(Size view, Rect bounds, Offset? next) {
    final zoom = (view.width / SubjectPlan.width).clamp(0.3, 1.15);
    final seen = bounds.top + (view.height - 190) / zoom;
    return next == null || next.dy < seen
        ? (Offset(0, bounds.top + view.height / 2 / zoom), zoom)
        : (next, zoom);
  }

  /// The part around [topic]. It stands above the middle, as far as its name below it
  /// needs: five lines at most in normal text.
  MapSpot _excerpt(Size view, Offset topic) {
    final zoom = (view.width / SubjectPlan.width).clamp(0.3, 1.15);
    final name = MediaQuery.textScalerOf(context).scale(145);
    final y = (view.height - name).clamp(view.height * 0.28, view.height * 0.5);
    return (topic + Offset(0, (view.height / 2 - y) / zoom), zoom);
  }

  @override
  Widget build(BuildContext context) {
    final style = MapStyle.of(context);
    final plan = _plan = _layOut(context, style);
    if (_moment case final m?) {
      // The names may have been measured anew while the light was running.
      _moment = MapMoment(plan, m.nodeId, m.kind, opened: m.opened);
    }
    // Tickers stand still while another page covers this one.

    if (_waiting != null && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _waiting != null) _playWaiting();
      });
    }
    final next = plan.nodes.where((n) => n.id == widget.nextId).firstOrNull;
    final written = [
      for (final b in widget.branches)
        for (final t in b.topics)
          if (t.state != TopicState.planned) t.state,
    ];
    final progress = written.isEmpty
        ? 0.0
        : written.where(_done).length / written.length;
    // Room below the last topic, so that the buttons never cover it for good.
    final bounds = Rect.fromLTRB(
      plan.bounds.left,
      plan.bounds.top,
      plan.bounds.right,
      plan.bounds.bottom + (widget.buttons ? 150 : 0),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const MapBackdrop(),
        MapView(
          key: _view,
          bounds: bounds,
          bottomLeft: widget.bottomLeft,
          buttons: widget.buttons,
          // A map that is only looked at shows all of itself.
          start: (view) => widget.excerpt && next != null
              ? _excerpt(view, next.at)
              : widget.buttons
              ? _start(view, bounds, next?.at)
              : (bounds.center, 0.01),
          builder: (context, camera) => ListenableBuilder(
            listenable: camera,
            builder: (context, child) => OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: bounds.width,
              maxWidth: bounds.width,
              minHeight: bounds.height,
              maxHeight: bounds.height,
              child: Transform(
                transform: Matrix4.translationValues(
                  camera.toScreen(bounds.topLeft).dx,
                  camera.toScreen(bounds.topLeft).dy,
                  0,
                )..scaleByDouble(camera.zoom, camera.zoom, 1, 1),
                child: child,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _SubjectPainter(
                        plan: plan,
                        style: style,
                        color: widget.color,
                        progress: progress,
                        nextId: widget.nextId,
                        moment: _moment,
                        clock: _clock,
                      ),
                    ),
                  ),
                ),
                if (widget.term case final term?)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 8,
                    child: SubjectTermText(term),
                  ),
                for (final (i, ch) in plan.chapters.indexed)
                  _chapter(ch, bounds, style, i),
                for (final n in plan.nodes) _topic(n, bounds, style),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chapter(ChapterLabel ch, Rect bounds, MapStyle style, int i) {
    final at = ch.at - bounds.topLeft;
    return Positioned(
      left: at.dx - 135,
      top: at.dy,
      width: 270,
      child: FractionalTranslation(
        translation: const Offset(0, -0.5),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.of(context).canvas,
              borderRadius: AppLook.of(context).round(8),
              border: Border.all(color: style.subject(widget.color)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Semantics(
                header: true,
                child: Text(
                  ch.title,
                  textAlign: TextAlign.center,
                  style: _chapterStyle(style),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// For a chapter test, which is not a [TopicLook].
  static const _testWords = {
    TopicState.planned: 'Not written yet',
    TopicState.locked: 'Opens later',
    TopicState.open: 'Open',
    TopicState.passed: 'Passed',
    TopicState.rooted: 'Remembered',
  };

  Widget _topic(MapNode n, Rect bounds, MapStyle style) {
    final at = n.at - bounds.topLeft;
    final next = n.id == widget.nextId;
    final half = n.isTest ? n.radius * 0.82 : n.radius;
    return Positioned(
      left: at.dx - n.labelWidth / 2,
      top: at.dy - n.radius,
      width: n.labelWidth,
      child: Semantics(
        button: true,
        label: '${n.title}. ${next ? 'Next' : n.words ?? _testWords[n.state]}',
        excludeSemantics: true,
        onTap: () => _tap(n),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _tap(n),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: n.radius + half + SubjectPlan.labelGap),
              WholeWords(
                n.title,
                textAlign: TextAlign.center,
                style: _labelStyle(style, faded: n.isFaded, strong: next),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _tap(MapNode n) =>
      n.isTest ? widget.onBranchTest(n.chapter) : widget.onTopic(n.id);
}

/// A subject's Arabic name, with its transliteration on a line of its own.
class SubjectTermText extends StatelessWidget {
  const SubjectTermText(this.term, {super.key, this.align = TextAlign.center});

  final SubjectTerm term;
  final TextAlign align;

  static const _arabicSize = 24.0;
  static const _arabicHeight = 1.6;

  /// How tall it is, for the map to keep room.
  static double heightIn(BuildContext context) =>
      MediaQuery.textScalerOf(context)
          .scale(arabicSize(context, _arabicSize) * _arabicHeight + 14 * 1.5);

  @override
  Widget build(BuildContext context) {
    final style = MapStyle.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        ArabicText(
          term.arabic,
          fontSize: _arabicSize,
          height: _arabicHeight,
          textAlign: align,
        ),
        Text(
          term.transliteration,
          textAlign: align,
          style: TextStyle(
            fontSize: 14,
            fontStyle: FontStyle.italic,
            color: style.colors.muted,
          ),
        ),
      ],
    );
  }
}

class _SubjectPainter extends CustomPainter {
  _SubjectPainter({
    required this.plan,
    required this.style,
    required this.color,
    required this.progress,
    required this.nextId,
    required this.moment,
    required this.clock,
  }) : super(repaint: clock);

  final SubjectPlan plan;
  final MapStyle style;
  final Color color;
  final double progress;
  final String? nextId;
  final MapMoment? moment;
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(-plan.bounds.left, -plan.bounds.top);
    final pen = MapPen(canvas, style);
    final c = style.colors;
    pen
      ..circle(Offset.zero, 150, style.faintFill, 1.5)
      ..circle(Offset.zero, 300, style.faintFill, 1.5);
    final m = moment;
    final t = clock.value * MapMoment.seconds;
    bool opening(MapNode? n) => m != null && m.opened.contains(n?.id);
    bool passing(MapNode? n) => m != null && m.nodeId == n?.id;
    final quiet = Color.lerp(c.muted, c.ink, 0.4)!;
    for (final e in plan.edges) {
      if (!e.isLit) pen.line(e.points, style.faint, 2);
    }
    for (final e in plan.edges) {
      if (!e.isLit) continue;
      final appear = opening(e.to) ? m!.open(t) : 1.0;
      if (appear < 1) pen.line(e.points, style.faint, 2);
      if (appear <= 0) continue;
      final done = e.isDone && !(passing(e.to) && m!.fill(t) < 1);
      pen.part(e.points, 0, appear, done ? style.done(color) : quiet, 2.8);
    }
    pen.hub(Offset.zero, SubjectPlan.hubRadius, color, progress);
    m?.paint(pen, t, color);
    for (final n in plan.nodes) {
      pen.node(
        n,
        n.at,
        n.radius,
        color,
        next: n.id == nextId && (m == null || m.open(t) == 1),
        fill: passing(n) ? m!.fill(t) : 1,
        open: opening(n) ? m!.open(t) : 1,
      );
    }
  }

  @override
  bool shouldRepaint(_SubjectPainter old) =>
      plan != old.plan ||
      style != old.style ||
      nextId != old.nextId ||
      moment != old.moment ||
      color != old.color;
}
