import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../game/game_store.dart';
import '../quran/quran_data.dart' show suraNames;
import 'learn_screen.dart';
import 'memorize_plan.dart';
import 'memorize_store.dart';
import 'mushaf.dart';
import 'verse_view.dart';

/// Reciting verses that were learned before, a few at a time: say them, look, and mark
/// the verses that had a slip.
class ReviseScreen extends StatefulWidget {
  const ReviseScreen({
    super.key,
    required this.title,
    required this.refs,
    required this.mushaf,
  });

  final String title;
  final List<String> refs;
  final Mushaf mushaf;

  @override
  State<ReviseScreen> createState() => _ReviseScreenState();
}

class _ReviseScreenState extends State<ReviseScreen> {
  late final List<List<Verse>> _stretches = stretchesOf(
    widget.refs,
    widget.mushaf,
  );
  static const _recorder = ValueKey('recorder');

  int _at = 0;
  bool _revealed = false;
  bool _firstWord = false;
  bool _saving = false;
  final Set<String> _slips = {};
  int _right = 0;
  final List<String> _missed = [];
  int _xp = 0;
  late final int _oldLevel;

  @override
  void initState() {
    super.initState();
    _oldLevel =
        context.getInheritedWidgetOfExactType<GameScope>()?.notifier?.level ??
        0;
  }

  Future<void> _record() async {
    if (_saving) return;
    _saving = true;
    final stretch = _stretches[_at];
    final store = MemorizeScope.of(context);
    final game = GameScope.maybeOf(context);
    final days = [for (final v in stretch) store.daysSince(v.ref)].reduce(min);
    await store.recited({
      for (final v in stretch) v.ref: !_slips.contains(v.ref),
    });
    // A slip costs no XP: the app cannot hear the recital, so marking slips honestly
    // must never be the worse choice.
    if (game != null && days > 0) {
      final xp = Xp.recalled(days);
      await game.earn(xp, section: 'quran');
      _xp += xp;
    }
    _saving = false;
    if (!mounted) return;
    setState(() {
      _right += stretch.length - _slips.length;
      _missed.addAll([
        for (final v in stretch)
          if (_slips.contains(v.ref)) v.ref,
      ]);
      _at++;
      _revealed = false;
      _firstWord = false;
      _slips.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _at >= _stretches.length;
    return Scaffold(
      appBar: sessionBar(
        title: widget.title,
        subtitle: done
            ? 'Finished'
            : 'Passage ${_at + 1} of ${_stretches.length}',
        value: _at / _stretches.length,
      ),
      body: done
          ? SessionEnd(
              title: '$_right of ${widget.refs.length} without a slip',
              text: _missed.isEmpty
                  ? 'These verses come back when it is their turn.'
                  : 'With a slip: ${_missed.join(', ')}. '
                        '${_missed.length == 1 ? 'It comes' : 'They come'} back every day '
                        'for the next days, among your recent verses.',
              xp: _xp,
              oldLevel: _oldLevel,
            )
          : SingleChildScrollView(
              // Not a lazy list: it would drop the recording of a long passage when the
              // recorder scrolls out of view.
              key: ValueKey(_at),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _passage(context, _stretches[_at]),
              ),
            ),
    );
  }

  List<Widget> _passage(BuildContext context, List<Verse> stretch) {
    final c = AppColors.of(context);
    final first = stretch.first;
    final many = stretch.length > 1;
    return [
      Text(
        '${suraNames[first.sura]}, '
        '${many ? 'verses ${first.number} to ${stretch.last.number}' : 'verse ${first.number}'}',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        !_revealed
            ? 'Say ${many ? 'them' : 'it'} aloud from memory. Then look.'
            : many
            ? 'Compare word by word. Mark each verse that had a slip.'
            : 'Compare word by word. Mark the verse if it had a slip.',
        style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
      ),
      const SizedBox(height: 14),
      if (!_revealed) ...[
        RecitalCue(verse: first, mushaf: widget.mushaf, firstWord: _firstWord),
        const SizedBox(height: 14),
        const RecitalRecorder(key: _recorder, hidden: true),
        const SizedBox(height: 14),
        BigButton(
          many ? 'Show the verses' : 'Show the verse',
          onPressed: () => setState(() => _revealed = true),
        ),
        if (!_firstWord) ...[
          const SizedBox(height: 8),
          BigButton(
            'Show only the first word',
            quiet: true,
            onPressed: () => setState(() => _firstWord = true),
          ),
        ],
      ] else ...[
        const RecitalRecorder(key: _recorder, hidden: false),
        const SizedBox(height: 10),
        for (final v in stretch) ...[
          VerseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PassageView(passage: Passage.whole(v), fontSize: 24),
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    label: Text('Slip in verse ${v.number}'),
                    selected: _slips.contains(v.ref),
                    selectedColor: c.tint(
                      const Color(0xFFB45309),
                      const Color(0xFFFEF3C7),
                    ),
                    onSelected: (on) => setState(
                      () => on ? _slips.add(v.ref) : _slips.remove(v.ref),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        BigButton(
          _slips.isEmpty
              ? 'No slips. Go on'
              : '${_slips.length} with a slip. Go on',
          onPressed: _record,
        ),
      ],
    ];
  }
}
