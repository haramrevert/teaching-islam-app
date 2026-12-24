import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'drill.dart';
import 'marked_sura_screen.dart' show MarkExplained;
import 'rules.dart';
import 'tajweed_data.dart';
import 'tajweed_store.dart';
import 'tajweed_text.dart';
import 'tajweed_xp.dart';
import 'trainer_screen.dart';

/// Opens a round of ten exercises on [rules].
void startDrill(
  BuildContext context,
  String title,
  List<TajweedRule> rules, {
  Random? random,
}) => unawaited(
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrainerPage(
        title: title,
        builder: (context, data) =>
            DrillRound(data: data, rules: rules, random: random),
      ),
    ),
  ),
);

class DrillRound extends StatefulWidget {
  const DrillRound({
    super.key,
    required this.data,
    required this.rules,
    this.random,
  });

  final TajweedData data;
  final List<TajweedRule> rules;
  final Random? random;

  static const length = 10;

  @override
  State<DrillRound> createState() => _DrillRoundState();
}

class _DrillRoundState extends State<DrillRound> {
  late List<Drill> _drills = _make();
  final _scroll = ScrollController();
  int _at = 0;
  int _right = 0;

  /// The answer given: a rule, or a word's place in the verse.
  Object? _answer;

  List<Drill> _make() => DrillMaker(
    widget.data,
    random: widget.random,
  ).make(widget.rules, DrillRound.length, need: TajweedStore.shared.need);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _isRight(Drill drill) => switch (_answer) {
    final int word => drill.isRightWord(word),
    final rule => rule == drill.rule,
  };

  void _give(Object answer) {
    if (_answer != null) return;
    final drill = _drills[_at];
    setState(() {
      _answer = answer;
      if (_isRight(drill)) _right++;
    });
    unawaited(TajweedStore.shared.answer(drill.rule, right: _isRight(drill)));
  }

  void _next() {
    setState(() {
      _at++;
      _answer = null;
    });
    if (_at == _drills.length) {
      unawaited(
        awardRound(
          context,
          'round',
          known: widget.rules.where(TajweedStore.shared.knows),
        ),
      );
    }
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) =>
      _at == _drills.length ? _end(context) : _question(context, _drills[_at]);

  Widget _question(BuildContext context, Drill drill) {
    final c = AppColors.of(context);
    final answered = _answer != null;
    final find = drill.kind == DrillKind.find;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          'Question ${_at + 1} of ${_drills.length}',
          style: TextStyle(fontSize: 13, color: c.muted),
        ),
        const SizedBox(height: 6),
        Text(
          switch (drill.kind) {
            DrillKind.name => 'Which rule applies to the marked letter?',
            DrillKind.action =>
              'What does the reciter do at the marked letter?',
            DrillKind.find => 'Tap a word with this rule: ${drill.rule.title}',
          },
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        if (find) ...[
          const SizedBox(height: 4),
          Text(
            '(${drill.rule.meaning})',
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MarkedVerseText(
                verse: drill.verse,
                from: drill.from,
                to: drill.to,
                plain: !answered,
                show: (m) => find
                    ? answered && m.rule == drill.rule
                    : identical(m, drill.mark),
                onTap: find && !answered ? _give : null,
                selected: answered && find ? _answer as int? : null,
              ),
              const SizedBox(height: 6),
              Text(
                drill.verse.verse.spoken
                    .sublist(drill.from, drill.to)
                    .join(' '),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                  color: c.body,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Quran ${drill.verse.verse.ref}'
                '${drill.to < drill.verse.words.length ? ' (part)' : ', to the end of the verse'}',
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final option in drill.options) _option(context, drill, option),
        if (answered) ..._feedback(context, drill),
      ],
    );
  }

  Widget _option(BuildContext context, Drill drill, TajweedRule option) {
    final c = AppColors.of(context);
    final answered = _answer != null;
    final right = option == drill.rule;
    final chosen = option == _answer;
    final green = c.readable(const Color(0xFF047857));
    final red = c.readable(const Color(0xFFB91C1C));
    final color = !answered
        ? c.line
        : right
        ? green
        : chosen
        ? red
        : c.line;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: !answered,
        child: Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: color, width: color == c.line ? 1 : 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: answered ? null : () => _give(option),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      drill.kind == DrillKind.action
                          ? option.action
                          : option.title,
                      style: TextStyle(fontSize: 16, color: c.ink),
                    ),
                  ),
                  if (answered && right)
                    Icon(Icons.check, color: green, semanticLabel: 'Right'),
                  if (answered && chosen && !right)
                    Icon(Icons.close, color: red, semanticLabel: 'Not this'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _feedback(BuildContext context, Drill drill) {
    final c = AppColors.of(context);
    final right = _isRight(drill);
    // For "find", explain the word that was tapped if it was right.
    final mark = right && _answer is int
        ? drill.verse.words[_answer! as int].marks.firstWhere(
            (m) => m.rule == drill.rule,
          )
        : drill.mark;
    return [
      const SizedBox(height: 4),
      Semantics(
        liveRegion: true,
        child: Text(
          right
              ? 'Right.'
              : drill.kind == DrillKind.find
              ? 'Not there. The marked letters show where it is.'
              : 'Not this time.',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
      ),
      const SizedBox(height: 8),
      MarkExplained(drill.verse, mark),
      TrainerButton(
        _at + 1 == _drills.length ? 'Finish' : 'Next',
        onPressed: _next,
      ),
    ];
  }

  Widget _end(BuildContext context) {
    final c = AppColors.of(context);
    final weak = {
      for (final d in _drills)
        if (TajweedStore.shared.need(d.rule) >= 3) d.rule.title,
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '$_right of ${_drills.length} right',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          weak.isEmpty
              ? 'These rules are settling. Try another group, or mix them.'
              : 'Worth another look: ${weak.join(', ')}.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.5, color: c.muted),
        ),
        const SizedBox(height: 24),
        TrainerButton(
          'Ten more',
          onPressed: () => setState(() {
            _drills = _make();
            _at = 0;
            _right = 0;
            _answer = null;
          }),
        ),
        const SizedBox(height: 10),
        TrainerButton(
          'Done',
          quiet: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
