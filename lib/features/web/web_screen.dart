import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../models/content.dart' show Term;
import '../../screens/lesson_screen.dart';
import '../../screens/word_screen.dart';
import '../../state/track.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../../widgets/blocks.dart' show ArabicText;
import '../../widgets/one_line.dart';
import '../library/library.dart' show openBook;
import '../map/map_paint.dart';
import '../people/person_sheet.dart';
import 'web_index.dart';
import 'web_layout.dart';

void openWeb(BuildContext context, WebKind kind, String id) => unawaited(
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => WebScreen(start: (kind, id)))),
);

/// The button that leads here from a topic, person, book or word. Nothing for one without
/// connections.
class ConnectionsButton extends StatelessWidget {
  const ConnectionsButton({super.key, required this.kind, required this.id});

  final WebKind kind;
  final String id;

  @override
  Widget build(BuildContext context) {
    final item = WebIndex.of(ContentScope.of(context))[(kind, id)];
    if (item == null || item.links.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => openWeb(context, kind, id),
        icon: const Icon(Icons.hub_outlined),
        label: const Text('See connections'),
      ),
    );
  }
}

/// One topic, person, book or word with everything it is directly connected to. Tapping a
/// neighbour puts that one in the middle.
class WebScreen extends StatefulWidget {
  const WebScreen({super.key, required this.start});

  final WebKey start;

  @override
  State<WebScreen> createState() => _WebScreenState();
}

class _WebScreenState extends State<WebScreen> {
  /// The ones that stood in the middle, up to now.
  late final List<WebKey> _trail = [widget.start];
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(WebKey to) {
    setState(() => _trail.add(to));
    _scroll.jumpTo(0);
  }

  void _back() {
    setState(_trail.removeLast);
    _scroll.jumpTo(0);
  }

  void _open(ContentRepository content, WebItem item) {
    switch (item.kind) {
      case WebKind.topic:
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LessonScreen(
                section: content.sectionOfLesson(item.id),
                lesson: content.lessonNow(item.id),
              ),
            ),
          ),
        );
      case WebKind.person:
        showPerson(context, item.id);
      case WebKind.book:
        openBook(context, item.id);
      case WebKind.word:
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WordScreen(termId: item.id),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    final web = WebIndex.of(content);
    final item = web[_trail.last];
    final c = AppColors.of(context);
    final drawn = WebLayout.fits(
      MediaQuery.sizeOf(context).width,
      MediaQuery.textScalerOf(context).scale(10) / 10,
    );
    return PopScope(
      canPop: _trail.length == 1,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: AppBar(
          backgroundColor: c.canvas,
          title: const OneLine('Connections'),
          actions: [
            if (_trail.length > 1)
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        body: item == null
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Nothing is connected to this yet.'),
              )
            : ListView(
                controller: _scroll,
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  if (drawn && item.links.isNotEmpty)
                    _Picture(web: web, item: item, track: track, onTap: _go),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _About(
                      item: item,
                      term: item.kind == WebKind.word
                          ? content.terms[item.id]
                          : null,
                      color: _colorOf(content, item, c),
                      onOpen: () => _open(content, item),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                    child: Semantics(
                      header: true,
                      child: Text(
                        item.links.length == 1
                            ? '1 connection'
                            : 'All ${item.links.length} connections',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.muted,
                        ),
                      ),
                    ),
                  ),
                  for (final l in item.links)
                    _LinkTile(
                      link: l,
                      item: web[l.to]!,
                      color: _colorOf(content, web[l.to]!, c),
                      onTap: () => _go(l.to),
                    ),
                ],
              ),
      ),
    );
  }
}

Color _colorOf(ContentRepository content, WebItem item, AppColors c) =>
    item.kind == WebKind.topic
    ? c.readable(content.sectionOfLesson(item.id).color)
    : c.ink;

IconData _iconOf(WebKind kind) => switch (kind) {
  WebKind.topic => Icons.school_outlined,
  WebKind.person => Icons.person_outline,
  WebKind.book => Icons.menu_book_outlined,
  WebKind.word => Icons.translate,
};

/// Whether the learner has met it: a topic that is done, or anything that stands in one.
bool _isMet(WebItem item, Track track) => item.kind == WebKind.topic
    ? track.done.contains(item.id)
    : item.links.any(
        (l) => l.to.$1 == WebKind.topic && track.done.contains(l.to.$2),
      );

/// Many book titles add a translation or a note in brackets: too long for the picture.
String _shortTitle(WebItem item) =>
    item.kind == WebKind.book ? item.title.split(' (').first : item.title;

TextStyle _nameStyle(MapStyle style, {required bool met, required bool main}) =>
    style.label(faded: !met && !main, strong: main, size: main ? 14 : 12.5);

class _Picture extends StatelessWidget {
  const _Picture({
    required this.web,
    required this.item,
    required this.track,
    required this.onTap,
  });

  final WebIndex web;
  final WebItem item;
  final Track track;
  final void Function(WebKey key) onTap;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final style = MapStyle.of(context);
    final near = [
      for (final l in item.links.take(WebLayout.most)) (l, web[l.to]!),
    ];
    final here = _isMet(item, track);
    return LayoutBuilder(
      builder: (context, box) {
        final layout = WebLayout(
          box.maxWidth,
          near.length,
          textScale: MediaQuery.textScalerOf(context).scale(10) / 10,
        );
        // Lines stop short of the names. The name's place is measured as it will be drawn.
        Rect nameBox(WebItem i, Offset at, {bool main = false}) {
          final painter = TextPainter(
            text: TextSpan(
              text: _shortTitle(i),
              style: DefaultTextStyle.of(context).style
                  .merge(_nameStyle(style, met: _isMet(i, track), main: main)),
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: main ? WebLayout.middleLines : WebLayout.nameLines,
          )..layout(maxWidth: layout.widthOf(main: main));
          final r = main ? WebLayout.middleRadius : WebLayout.radius;
          final box = Rect.fromLTWH(
            at.dx - painter.width / 2,
            at.dy + r + 4,
            painter.width,
            painter.height,
          );
          painter.dispose();
          return box.inflate(3);
        }

        Widget spot(WebItem i, Offset at, {String? words}) {
          final main = words == null;
          final r = main ? WebLayout.middleRadius : WebLayout.radius;
          final width = layout.widthOf(main: main);
          final met = _isMet(i, track);
          return Positioned(
            left: at.dx - width / 2,
            top: at.dy - r,
            width: width,
            child: Semantics(
              button: !main,
              label: [
                i.title,
                i.kind.label,
                ?words,
                if (!met) 'Not met yet',
              ].join('. '),
              excludeSemantics: true,
              onTap: main ? null : () => onTap(i.key),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: main ? null : () => onTap(i.key),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: Size.square(r * 2),
                      painter: _SpotPainter(
                        kind: i.kind,
                        style: style,
                        color: _colorOf(content, i, style.colors),
                        met: met,
                        main: main,
                      ),
                      child: SizedBox.square(
                        dimension: r * 2,
                        child: Icon(
                          _iconOf(i.kind),
                          size: r,
                          color: met ? style.colors.canvas : style.colors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _shortTitle(i),
                      textAlign: TextAlign.center,
                      maxLines: main
                          ? WebLayout.middleLines
                          : WebLayout.nameLines,
                      overflow: TextOverflow.ellipsis,
                      style: _nameStyle(style, met: met, main: main),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SizedBox.fromSize(
          size: layout.size,
          child: Stack(
            children: [
              const Positioned.fill(child: MapBackdrop()),
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _LinesPainter(
                      layout: layout,
                      style: style,
                      names: [
                        nameBox(item, layout.middle, main: true),
                        for (final (i, (_, other)) in near.indexed)
                          nameBox(other, layout.around[i]),
                      ],
                      strong: [
                        for (final (_, i) in near) here && _isMet(i, track),
                      ],
                    ),
                  ),
                ),
              ),
              for (final (i, (l, other)) in near.indexed)
                spot(other, layout.around[i], words: l.words),
              spot(item, layout.middle),
            ],
          ),
        );
      },
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter({
    required this.layout,
    required this.style,
    required this.names,
    required this.strong,
  });

  final WebLayout layout;
  final MapStyle style;

  /// Where the names stand: no line runs through them.
  final List<Rect> names;

  /// For each neighbour: both ends have been met.
  final List<bool> strong;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addPath(
            names.fold(
              Path(),
              (all, box) =>
                  Path.combine(PathOperation.union, all, Path()..addRect(box)),
            ),
            Offset.zero,
          ),
      );
    for (final (i, to) in layout.around.indexed) {
      canvas.drawLine(
        layout.middle,
        to,
        Paint()
          ..color = strong[i] ? style.colors.ink : style.faint
          ..strokeWidth = strong[i] ? 2.2 : 1.6,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinesPainter old) => true;
}

/// Each kind has its own shape: a circle for topics and people, a page for books and a
/// diamond for words.
class _SpotPainter extends CustomPainter {
  _SpotPainter({
    required this.kind,
    required this.style,
    required this.color,
    required this.met,
    required this.main,
  });

  final WebKind kind;
  final MapStyle style;
  final Color color;
  final bool met;
  final bool main;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    final r = size.width / 2;
    final shape = Path();
    switch (kind) {
      case WebKind.topic || WebKind.person:
        shape.addOval(Rect.fromCircle(center: at, radius: r));
      case WebKind.book:
        shape.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: r * 1.7, height: r * 2),
            const Radius.circular(3),
          ),
        );
      case WebKind.word:
        shape.addPolygon([
          for (var i = 0; i < 4; i++)
            at + Offset.fromDirection(i * math.pi / 2, r * 1.12),
        ], true);
    }
    canvas
      ..drawPath(shape, Paint()..color = style.colors.canvas)
      ..drawPath(shape, Paint()..color = met ? color : style.faintFill)
      ..drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = main ? 3 : 1.5
          ..color = main
              ? style.colors.ink
              : met
              ? color
              : style.faint,
      );
  }

  @override
  bool shouldRepaint(_SpotPainter old) => true;
}

class _About extends StatelessWidget {
  const _About({
    required this.item,
    required this.term,
    required this.color,
    required this.onOpen,
  });

  final WebItem item;
  final Term? term;
  final Color color;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppLook.of(context).round(14),
        side: BorderSide(color: c.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.kind.label,
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            if (term case final term?)
              ArabicText(term.arabic, fontSize: 24, textAlign: TextAlign.left),
            Semantics(
              header: true,
              child: Text(
                item.title,
                style: AppLook.of(context).title(
                  TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ),
            if (item.about.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.about,
                style: TextStyle(fontSize: 15, height: 1.45, color: c.ink),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: onOpen,
                child: Text(switch (item.kind) {
                  WebKind.topic => 'Open the lesson',
                  WebKind.person => 'Who is this?',
                  WebKind.book => 'About this book',
                  WebKind.word => 'About this word',
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.link,
    required this.item,
    required this.color,
    required this.onTap,
  });

  final WebLink link;
  final WebItem item;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListTile(
      leading: Icon(
        _iconOf(item.kind),
        color: color,
        semanticLabel: item.kind.label,
      ),
      title: Text(item.title, style: TextStyle(fontSize: 15, color: c.ink)),
      subtitle: Text(
        link.words,
        style: TextStyle(fontSize: 13, color: c.muted),
      ),
      trailing: Icon(Icons.chevron_right, color: c.muted),
      onTap: onTap,
    );
  }
}
