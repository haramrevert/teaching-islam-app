import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../voice/voice_practice.dart';
import 'drill.dart';
import 'drill_screen.dart';
import 'rules.dart';
import 'tajweed_data.dart';
import 'tajweed_store.dart';
import 'tajweed_text.dart';
import 'tajweed_xp.dart';
import 'trainer_screen.dart';

/// Opens a round of passages to read aloud, each with one of [rules] marked.
void startReadAloud(
  BuildContext context,
  String title,
  List<TajweedRule> rules, {
  Random? random,
}) => unawaited(
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrainerPage(
        title: title,
        builder: (context, data) => ReadAloudRound(
          data: data,
          title: title,
          rules: rules,
          random: random,
        ),
      ),
    ),
  ),
);

/// The learner reads, records if they like, and rates themselves. The app cannot check these
/// ratings, so they do not count towards the rules they know.
class ReadAloudRound extends StatefulWidget {
  const ReadAloudRound({
    super.key,
    required this.data,
    required this.title,
    required this.rules,
    this.random,
  });

  final TajweedData data;
  final String title;
  final List<TajweedRule> rules;
  final Random? random;

  static const length = 5;

  @override
  State<ReadAloudRound> createState() => _ReadAloudRoundState();
}

class _ReadAloudRoundState extends State<ReadAloudRound> {
  /// The passages of this round. Those rated "Not yet" are added once more at the end.
  late List<Drill> _passages = _make();
  final _scroll = ScrollController();
  int _at = 0;

  /// The latest rating of each passage.
  final Map<Drill, SelfRating> _ratings = {};

  List<Drill> _make() => DrillMaker(widget.data, random: widget.random).make(
    widget.rules,
    ReadAloudRound.length,
    need: TajweedStore.shared.need,
    among: const [DrillKind.name],
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _rate(SelfRating rating) {
    final passage = _passages[_at];
    setState(() {
      if (rating == SelfRating.again && !_ratings.containsKey(passage)) {
        _passages.add(passage);
      }
      _ratings[passage] = rating;
      _at++;
    });
    if (_at == _passages.length) unawaited(awardRound(context, 'aloud'));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _byEyeInstead() {
    Navigator.of(context).pop();
    startDrill(context, widget.title, widget.rules);
  }

  @override
  Widget build(BuildContext context) => _at == _passages.length
      ? _end(context)
      : _passage(context, _passages[_at]);

  Widget _passage(BuildContext context, Drill passage) {
    final c = AppColors.of(context);
    final rule = passage.rule;
    final verse = passage.verse;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          _ratings.containsKey(passage)
              ? 'Once more'
              : 'Passage ${_at + 1} of ${ReadAloudRound.length}',
          style: TextStyle(fontSize: 13, color: c.muted),
        ),
        const SizedBox(height: 6),
        Text(
          'Read this aloud: ${rule.title}',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'At the marked letter: ${rule.action}.',
          style: TextStyle(fontSize: 15, height: 1.5, color: c.body),
        ),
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
                verse: verse,
                from: passage.from,
                to: passage.to,
                show: (m) => m.rule == rule,
              ),
              const SizedBox(height: 6),
              Text(
                verse.verse.spoken.sublist(passage.from, passage.to).join(' '),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                  color: c.body,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Quran ${verse.verse.ref}'
                '${passage.to < verse.words.length ? ' (part)' : ', to the end of the verse'}',
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        VoicePractice(
          // The place in the round: a passage that comes back is recorded anew.
          key: ValueKey(_at),
          question: 'How did the marked letters go?',
          onRated: _rate,
          onCannotSpeak: _byEyeInstead,
        ),
      ],
    );
  }

  Widget _end(BuildContext context) {
    final c = AppColors.of(context);
    final weak = {
      for (final e in _ratings.entries)
        if (e.value != SelfRating.good) e.key.rule.title,
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'You read ${ReadAloudRound.length} passages aloud',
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
              ? 'You rated all of them good.'
              : 'By your own rating, worth another look: ${weak.join(', ')}.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.5, color: c.body),
        ),
        const SizedBox(height: 8),
        Text(
          'A teacher can hear mistakes that this app cannot.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
        ),
        const SizedBox(height: 24),
        TrainerButton(
          'Five more',
          onPressed: () => setState(() {
            _passages = _make();
            _ratings.clear();
            _at = 0;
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
