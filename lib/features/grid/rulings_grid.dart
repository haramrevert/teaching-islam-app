import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart'
    show AssetBundle, AssetManifest, rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/track.dart';
import '../../widgets/blocks.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';

/// One cell: what a school's manual says about one item.
class GridCell {
  const GridCell({
    required this.verdict,
    this.source,
    this.block,
    this.note,
    this.find,
  });

  factory GridCell.fromJson(Map<String, dynamic> json) => GridCell(
    verdict: json['v'] as String,
    source: json['source'] as int?,
    block: json['block'] as int?,
    note: json['note'] as String?,
    find: json['find'] as String?,
  );

  /// 'yes', 'if' (under conditions), 'no', or 'none' (not on the manual's list).
  final String verdict;

  /// Index of the quote: in the school's position of the positions block, or in the
  /// `sources` of [block] when that block is not a positions block.
  final int? source;

  /// The block the quote is in, when it is not the block the grid sits above.
  final int? block;
  final String? note;

  /// Words the quote contains; a test checks them so a lesson edit cannot move the quote unseen.
  final String? find;
}

class GridRow {
  GridRow({required this.label, required this.cells});

  factory GridRow.fromJson(Map<String, dynamic> json) => GridRow(
    label: json['label'] as String,
    cells: {
      for (final e in (json['cells'] as Map<String, dynamic>).entries)
        e.key: GridCell.fromJson(e.value as Map<String, dynamic>),
    },
  );

  final String label;
  final Map<String, GridCell> cells;
}

/// A summary of one positions block as a table: items as rows, schools as columns.
class RulingsGrid {
  RulingsGrid({
    required this.lessonId,
    required this.block,
    required this.title,
    required this.note,
    required this.schools,
    required this.rows,
    this.labels = const {},
  });

  factory RulingsGrid.fromJson(Map<String, dynamic> json) => RulingsGrid(
    lessonId: json['lesson'] as String,
    block: json['block'] as int,
    title: json['title'] as String,
    note: json['note'] as String?,
    schools: (json['schools'] as List).cast<String>(),
    rows: (json['rows'] as List)
        .map((r) => GridRow.fromJson(r as Map<String, dynamic>))
        .toList(),
    labels: ((json['labels'] as Map?) ?? const {}).cast<String, String>(),
  );

  final String lessonId;

  /// Index of the positions block this grid summarises; the grid is shown just above it.
  final int block;
  final String title;
  final String? note;

  /// Madhab ids, in column order.
  final List<String> schools;
  final List<GridRow> rows;

  /// What each mark means for this topic, e.g. 'yes' -> 'Breaks wudu'.
  final Map<String, String> labels;

  String label(String verdict) =>
      labels[verdict] ?? _verdictLong[verdict] ?? verdict;

  /// The quote behind a cell: from the school's position in a positions block, or from a
  /// block's `sources`.
  Map<String, dynamic>? citation(Lesson lesson, String school, GridCell cell) {
    final at = cell.block ?? block;
    if (cell.source == null || at >= lesson.blocks.length) return null;
    final b = lesson.blocks[at];
    if (b['positions'] == null) {
      final sources = ((b['sources'] as List?) ?? const [])
          .cast<Map<String, dynamic>>();
      return cell.source! < sources.length ? sources[cell.source!] : null;
    }
    final positions = (b['positions'] as List).cast<Map<String, dynamic>>();
    for (final p in positions) {
      final held = (p['heldBy'] as List).cast<Map<String, dynamic>>();
      if (held.any((g) => g['madhab'] == school)) {
        final evidence = ((p['evidence'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        return cell.source! < evidence.length ? evidence[cell.source!] : null;
      }
    }
    return null;
  }
}

/// All grids in `assets/content/grids/`.
class GridBank {
  GridBank({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, List<RulingsGrid>> _byLesson = {};

  Future<void> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    const dir = 'assets/content/grids/';
    for (final path in manifest.listAssets().where(
      (a) => a.startsWith(dir) && a.endsWith('.json'),
    )) {
      final raw = jsonDecode(await _bundle.loadString(path));
      final list = raw is List ? raw : [raw];
      for (final g in list.cast<Map<String, dynamic>>()) {
        final grid = RulingsGrid.fromJson(g);
        (_byLesson[grid.lessonId] ??= []).add(grid);
      }
    }
  }

  /// The grid that goes above block [index] of a lesson, if there is one.
  RulingsGrid? before(String lessonId, int index) {
    for (final g in _byLesson[lessonId] ?? const <RulingsGrid>[]) {
      if (g.block == index) return g;
    }
    return null;
  }
}

class GridScope extends InheritedWidget {
  const GridScope({super.key, required this.bank, required super.child});

  final GridBank bank;

  static GridBank? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GridScope>()?.bank;

  @override
  bool updateShouldNotify(GridScope oldWidget) => bank != oldWidget.bank;
}

const schoolNames = {
  'hanafi': 'Hanafi',
  'maliki': 'Maliki',
  'shafii': "Shafi'i",
  'hanbali': 'Hanbali',
  'jafari': "Ja'fari",
  'zaydi': 'Zaydi',
  'ismaili': "Isma'ili",
  'zahiri': 'Zahiri',
};

const _short = {
  'hanafi': 'Han.',
  'maliki': 'Mal.',
  'shafii': 'Sha.',
  'hanbali': 'Hbl.',
  'jafari': "Ja'f.",
  'zaydi': 'Zay.',
  'ismaili': 'Ism.',
  'zahiri': 'Zah.',
};

const _verdictText = {'yes': 'Yes', 'if': 'If', 'no': 'No', 'none': '–'};

const _verdictLong = {
  'yes': 'Yes',
  'if': 'Under conditions',
  'no': 'No',
  'none': 'Not on this manual\'s list',
};

/// The grid as the learner sees it, above the full positions block.
class RulingsGridView extends StatefulWidget {
  const RulingsGridView({
    super.key,
    required this.grid,
    required this.lesson,
    required this.section,
    required this.track,
    required this.content,
  });

  final RulingsGrid grid;
  final Lesson lesson;
  final Section section;
  final Track track;
  final ContentRepository content;

  @override
  State<RulingsGridView> createState() => _RulingsGridViewState();
}

class _RulingsGridViewState extends State<RulingsGridView> {
  bool _showAll = false;

  void _open(String school, GridRow row) {
    final cell = row.cells[school];
    if (cell == null) return;
    final citation = widget.grid.citation(widget.lesson, school, cell);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(c).size.height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(
                '${schoolNames[school] ?? school} · ${row.label}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.of(context).ink,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _Mark(verdict: cell.verdict, color: widget.section.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.grid.label(cell.verdict),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.of(context).ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (cell.note != null) ...[
                const SizedBox(height: 8),
                Text(
                  cell.note!,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.of(context).ink,
                  ),
                ),
              ],
              if (citation != null) ...[
                const SizedBox(height: 12),
                CitationView(citation: citation, content: widget.content),
              ],
              if (cell.verdict == 'none') ...[
                const SizedBox(height: 8),
                Text(
                  'The text quoted in this lesson does not say. That is not the same as '
                  'the school saying no.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.of(context).muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static const _rowStyle = TextStyle(fontSize: 13, height: 1.3);

  /// The width of the longest word in [text].
  double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width.ceilToDouble();
  }

  /// The width of the longest word among the row names.
  double _longestWord(BuildContext context) => widget.grid.rows
      .map((row) => _width(context, row.label, _rowStyle))
      .fold(0.0, math.max);

  String _name(String school, bool onlyMine) =>
      (onlyMine ? schoolNames[school] : _short[school]) ?? school;

  static const _headingStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );

  double _widestHeading(
    BuildContext context,
    List<String> columns,
    bool onlyMine,
  ) => columns
      .map((s) => _width(context, _name(s, onlyMine), _headingStyle) + 4)
      .reduce(math.max);

  Widget _table(List<String> columns, bool onlyMine) {
    final grid = widget.grid;
    return Table(
      columnWidths: {
        // At least as wide as the longest word in it, so that no word is split; the
        // marks shrink a little instead.
        0: MaxColumnWidth(
          const FlexColumnWidth(2.4),
          FixedColumnWidth(_longestWord(context)),
        ),
        for (var i = 1; i <= columns.length; i++) i: const FlexColumnWidth(1),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            for (final s in columns) _heading(s, onlyMine),
          ],
        ),
        for (final row in grid.rows)
          TableRow(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.of(context).line),
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  row.label,
                  style: _rowStyle.copyWith(color: AppColors.of(context).ink),
                ),
              ),
              for (final s in columns) _cell(s, row),
            ],
          ),
      ],
    );
  }

  /// For large text on a small phone: each row's name stands above its marks, so that
  /// the headings and marks have the whole width and stay readable.
  Widget _stacked(List<String> columns, bool onlyMine) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          for (final s in columns) Expanded(child: _heading(s, onlyMine)),
        ],
      ),
      for (final row in widget.grid.rows) ...[
        Divider(height: 1, color: AppColors.of(context).line),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Text(
            row.label,
            style: _rowStyle.copyWith(color: AppColors.of(context).ink),
          ),
        ),
        Row(
          children: [for (final s in columns) Expanded(child: _cell(s, row))],
        ),
      ],
    ],
  );

  Widget _heading(String s, bool onlyMine) {
    final color = widget.section.color;
    final mine = widget.track.madhab;
    return Container(
      color: s == mine ? color.withValues(alpha: 0.10) : null,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Semantics(
        label: schoolNames[s],
        child: ExcludeSemantics(
          child: OneLine(
            _name(s, onlyMine),
            alignment: Alignment.center,
            style: _headingStyle.copyWith(
              color: s == mine
                  ? AppColors.of(context).readable(color)
                  : AppColors.of(context).muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _cell(String s, GridRow row) {
    final grid = widget.grid;
    final color = widget.section.color;
    final mine = widget.track.madhab;
    return Container(
      color: s == mine ? color.withValues(alpha: 0.10) : null,
      child: Semantics(
        button: true,
        label:
            '${schoolNames[s]}, ${row.label}: '
            '${grid.label(row.cells[s]?.verdict ?? 'none')}',
        child: InkWell(
          onTap: () => _open(s, row),
          child: ExcludeSemantics(
            child: SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Mark(
                    verdict: row.cells[s]?.verdict ?? 'none',
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grid = widget.grid;
    final mine = widget.track.madhab;
    final canFilter = mine != null && grid.schools.contains(mine);
    final onlyMine = canFilter && widget.track.onlyMine && !_showAll;
    final columns = onlyMine ? [mine] : grid.schools;
    final color = widget.section.color;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.of(context).line),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            grid.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tap a cell to read the text behind it.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.of(context).muted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final v in ['yes', 'if', 'no', 'none'])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Mark(verdict: v, color: color, small: true),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        grid.label(v),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.of(context).muted,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final lane = math.min(
                box.maxWidth / (columns.length + 2.4),
                (box.maxWidth - _longestWord(context)) / columns.length,
              );
              return lane < _widestHeading(context, columns, onlyMine)
                  ? _stacked(columns, onlyMine)
                  : _table(columns, onlyMine);
            },
          ),
          if (grid.note != null) ...[
            const SizedBox(height: 8),
            Text(
              grid.note!,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.of(context).muted,
              ),
            ),
          ],
          if (canFilter && widget.track.onlyMine)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.of(context).readable(color),
                ),
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Text(
                  _showAll ? 'Show only my school' : 'Show the other schools',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A round mark with a word in it, so the verdict never depends on colour alone.
class _Mark extends StatelessWidget {
  const _Mark({required this.verdict, required this.color, this.small = false});

  final String verdict;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    // Grows with the text size, so the word always fits inside the circle.
    final size = MediaQuery.textScalerOf(context).scale(small ? 20 : 30);
    final text = _verdictText[verdict] ?? '?';
    if (verdict == 'none') {
      return SizedBox(
        width: size,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: small ? 13 : 16,
            color: AppColors.of(context).muted,
          ),
        ),
      );
    }
    final filled = verdict == 'yes';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : AppColors.of(context).card,
        border: Border.all(
          color: verdict == 'no'
              ? AppColors.of(context).muted
              : AppColors.of(context).readable(color),
          width: 1.5,
        ),
      ),
      child: OneLine(
        text,
        alignment: Alignment.center,
        style: TextStyle(
          fontSize: small ? 8.5 : 11,
          fontWeight: FontWeight.w700,
          color: filled
              ? Colors.white
              : (verdict == 'no'
                    ? AppColors.of(context).muted
                    : AppColors.of(context).readable(color)),
        ),
      ),
    );
  }
}
