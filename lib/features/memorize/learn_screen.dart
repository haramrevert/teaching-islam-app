import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../game/game_store.dart';
import '../quran/quran_data.dart' show suraNames;
import 'memorize_plan.dart';
import 'memorize_progress.dart';
import 'memorize_store.dart';
import 'mushaf.dart';
import 'verse_view.dart';

/// Learning a new portion, step by step: read, say with words covered, say from memory,
/// join to the verses before.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, required this.portion, required this.mushaf});

  final List<Verse> portion;
  final Mushaf mushaf;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  static const _readings = 3;
  static const _recorder = ValueKey('recorder');

  late final List<LearnStep> _plan = stepsFor(widget.portion);
  late final List<LearnStep> _steps = [..._plan];
  late final List<String> _refs = [for (final v in widget.portion) v.ref];
  int _at = 0;

  /// How many steps of the plan are done, without the extra practice.
  int _planned = 0;
  bool _saving = false;
  int _read = 0;
  bool _revealed = false;
  bool _firstWord = false;
  int _xp = 0;

  bool get _done => _at >= _steps.length;

  @override
  void initState() {
    super.initState();
    final store = context.getInheritedWidgetOfExactType<MemorizeScope>()!;
    final done = store.notifier!.stepsDone(_refs);
    if (done < _plan.length) _at = _planned = done;
  }

  Future<void> _next() async {
    if (_saving) return;
    _saving = true;
    final store = MemorizeScope.of(context);
    final game = GameScope.maybeOf(context);
    final last = _at + 1 >= _steps.length;
    if (last) {
      await store.learned(_refs);
      if (game != null) {
        final before = game.xp;
        // Once for each verse, also when it is forgotten and learned again.
        for (final ref in _refs) {
          await game.awardOnce(
            'hafiz:$ref',
            xp: Xp.verse,
            section: memorizeTreeId,
          );
        }
        await syncSuras(game, store);
        _xp = game.xp - before;
      }
    } else {
      if (identical(_steps[_at], _plan[_planned])) _planned++;
      await store.keepPlace(_refs, _planned);
    }
    _saving = false;
    if (!mounted) return;
    setState(() {
      _at++;
      _read = 0;
      _revealed = false;
      _firstWord = false;
    });
  }

  /// Practises the same words again, with only the first one shown, then from memory.
  void _again() => setState(() {
    final step = _steps[_at];
    _steps.insertAll(_at + 1, [
      for (final p in step.passages) LearnStep(StepKind.mostHidden, [p]),
      step,
    ]);
    _at++;
    _read = 0;
    _revealed = false;
    _firstWord = false;
  });

  @override
  Widget build(BuildContext context) {
    final sura = widget.portion.first.sura;
    final first = widget.portion.first.number;
    final last = widget.portion.last.number;
    final range = first == last ? 'verse $first' : 'verses $first to $last';
    return Scaffold(
      appBar: sessionBar(
        context,
        title: 'New portion',
        subtitle: '${suraNames[sura]}, $range',
        value: _at / _steps.length,
      ),
      body: _done
          ? SessionEnd(
              title: 'New portion learned',
              text:
                  'From tomorrow, ${suraNames[sura]}, $range, is part of your recent '
                  'revision: once a day for ${MemorizeStore.recentDays} days. After that it '
                  'comes back in old revision.',
              xp: _xp,
            )
          : SingleChildScrollView(
              // Not a lazy list: it would drop the recording of a long passage when the
              // recorder scrolls out of view.
              key: ValueKey(_at),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _step(context, _steps[_at]),
              ),
            ),
    );
  }

  List<Widget> _step(BuildContext context, LearnStep step) {
    final c = AppColors.of(context);
    final (title, help) = _instructions(step);
    final hidden = step.fromMemory && !_revealed;
    return [
      Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      const SizedBox(height: 4),
      Text(help, style: TextStyle(fontSize: 14, height: 1.45, color: c.muted)),
      const SizedBox(height: 14),
      if (hidden) ...[
        _Cue(
          passage: step.passages.first,
          mushaf: widget.mushaf,
          firstWord: _firstWord,
        ),
        const SizedBox(height: 14),
        const RecitalRecorder(key: _recorder, hidden: true),
        const SizedBox(height: 14),
        BigButton(
          step.passages.length > 1 ? 'Show the verses' : 'Show the verse',
          onPressed: _reveal,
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
        if (step.fromMemory) ...[
          const RecitalRecorder(key: _recorder, hidden: false),
          const SizedBox(height: 10),
        ],
        for (final p in step.passages) ...[
          VerseCard(
            child: PassageView(
              passage: p,
              shown: step.fromMemory || step.kind == StepKind.read
                  ? null
                  : (i) => isShown(step.kind, i),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        if (step.kind == StepKind.read)
          BigButton(
            _read + 1 < _readings
                ? 'I read it aloud (${_read + 1} of $_readings)'
                : 'I read it aloud ($_readings of $_readings). Go on',
            onPressed: () =>
                _read + 1 < _readings ? setState(() => _read++) : _next(),
          )
        else if (!step.fromMemory)
          BigButton('I said it', onPressed: _next)
        else ...[
          BigButton('Every word was right', onPressed: _next),
          const SizedBox(height: 8),
          BigButton(
            'Not yet, practise it again',
            quiet: true,
            onPressed: _again,
          ),
        ],
      ],
    ];
  }

  void _reveal() => setState(() => _revealed = true);

  (String, String) _instructions(LearnStep step) => switch (step.kind) {
    StepKind.read => (
      'Read it aloud',
      step.passages.first.isWhole
          ? 'Read the verse aloud three times, slowly. Look at every word.'
          : 'This is one part of a long verse. Read it aloud three times, slowly.',
    ),
    StepKind.someHidden => (
      'Fill in the covered words',
      'Say it aloud with the covered words. Tap one if you can\'t think of it.',
    ),
    StepKind.mostHidden => (
      'Only the first word',
      'Say all of it aloud. Tap a covered word if you are stuck.',
    ),
    StepKind.recall => (
      'From memory',
      'Say it aloud without looking. Then show it and compare word by word.',
    ),
    StepKind.join => (
      step.passages.length == 1 ? 'The whole verse' : 'Join the verses',
      step.passages.length == 1
          ? 'Say all parts of the verse in one go, from memory.'
          : 'Say verses ${step.passages.first.verse.number} to '
                '${step.passages.last.verse.number} in one go, from memory.',
    ),
  };
}

/// What helps to begin a recital: where the verse stands and what comes before it.
class _Cue extends StatelessWidget {
  const _Cue({
    required this.passage,
    required this.mushaf,
    required this.firstWord,
  });

  final Passage passage;
  final Mushaf mushaf;
  final bool firstWord;

  @override
  Widget build(BuildContext context) => RecitalCue(
    verse: passage.verse,
    from: passage.from,
    mushaf: mushaf,
    firstWord: firstWord,
  );
}

/// The words just before a passage, and if asked for, its first word.
class RecitalCue extends StatelessWidget {
  const RecitalCue({
    super.key,
    required this.verse,
    required this.mushaf,
    this.from = 0,
    this.firstWord = false,
  });

  final Verse verse;
  final int from;
  final Mushaf mushaf;
  final bool firstWord;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final store = MemorizeScope.of(context);
    final label = TextStyle(fontSize: 13, color: c.muted);
    // The end of what comes before: at most the last six words.
    List<String> tail(List<String> words) =>
        words.length > 6 ? words.sublist(words.length - 6) : words;
    final (List<String>, List<String>)? before = from > 0
        ? (
            tail(verse.words.sublist(0, from)),
            tail(verse.spoken.sublist(0, from)),
          )
        : verse.number > 1
        ? () {
            final v = mushaf.sura(verse.sura)[verse.number - 2];
            return (tail(v.words), tail(v.spoken));
          }()
        : null;
    return VerseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (before == null)
            Text('This is where ${suraNames[verse.sura]} begins.', style: label)
          else ...[
            Text('It comes after these words:', style: label),
            QuranText(before.$1.join(' '), fontSize: 22),
            if (store.showTransliteration)
              Text(before.$2.join(' '), style: spokenStyle(context)),
          ],
          if (firstWord) ...[
            const Divider(height: 24),
            Text('It begins with:', style: label),
            QuranText(verse.words[from]),
            if (store.showTransliteration)
              Text(verse.spoken[from], style: spokenStyle(context)),
          ],
        ],
      ),
    );
  }
}
