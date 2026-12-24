import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'voice.dart';

/// How the learner found their own reading.
enum SelfRating {
  again('Not yet'),
  nearly('Nearly'),
  good('Good');

  const SelfRating(this.label);
  final String label;
}

enum _Step { start, recording, recorded, withoutRecording, refused, blocked }

/// Reading aloud: record, listen, record again, then rate yourself. Put it under the text to
/// read. The app never judges the voice, and a learner who does not want to record, or cannot
/// speak where they are, always has a way on.
///
/// Give it a new [Key] for each new text, so that the old recording is deleted.
class VoicePractice extends StatefulWidget {
  const VoicePractice({
    super.key,
    this.onRated,
    this.mayRecord = true,
    this.onCannotSpeak,
    this.question = 'How did it go?',
    this.longest = const Duration(minutes: 1),
  });

  /// Null where recording is only an offer and the page asks its own question. Nothing is
  /// shown then on devices that cannot record.
  final ValueChanged<SelfRating>? onRated;

  /// False once the text can be seen, when only listening makes sense.
  final bool mayRecord;

  /// Shows "I can't speak right now". The page decides what comes instead; it should not
  /// count as a mistake.
  final VoidCallback? onCannotSpeak;

  /// Asked above the ratings, such as "Did you hold the n long enough?"
  final String question;

  /// Recording stops by itself after this long.
  final Duration longest;

  @override
  State<VoicePractice> createState() => _VoicePracticeState();
}

class _VoicePracticeState extends State<VoicePractice> {
  static const _tick = Duration(milliseconds: 100);

  late final AppLifecycleListener _lifecycle;
  _Step _step = Voice.supported ? _Step.start : _Step.withoutRecording;
  Timer? _timer;
  Duration _length = Duration.zero;
  double _level = 0;
  bool _playing = false;

  /// Waiting for Android. Buttons do nothing meanwhile, so a double tap starts one recording.
  bool _busy = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    // Never keep listening while the learner is in another app.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_step == _Step.recording) _stop();
        if (_playing) _quietly(Voice.stopPlaying);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    if (Voice.supported) _quietly(Voice.clear);
    super.dispose();
  }

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException {
      // Nothing the learner could do about it, and the app deletes leftovers when it starts.
    } on MissingPluginException {
      // The same.
    }
  }

  /// Runs [action], and says so in plain words if the phone could not do it.
  Future<void> _try(String problem, Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await action();
    } on PlatformException {
      _problem = problem;
    } on MissingPluginException {
      _problem = problem;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _record() => _try(
    'The recording could not start. Another app may be using the microphone.',
    () async {
      final answer = await Voice.ask();
      if (!mounted) return;
      if (answer != MicAnswer.granted) {
        _step = answer == MicAnswer.blocked ? _Step.blocked : _Step.refused;
        return;
      }
      _step = _Step.start;
      _playing = false;
      await Voice.start();
      if (!mounted) {
        await Voice.clear();
        return;
      }
      _step = _Step.recording;
      _length = Duration.zero;
      _level = 0;
      _timer = Timer.periodic(_tick, (_) => _onTick());
    },
  );

  Future<void> _onTick() async {
    setState(() => _length += _tick);
    if (_length >= widget.longest) return _stop();
    await _quietly(() async {
      final level = await Voice.level();
      if (mounted && _step == _Step.recording) setState(() => _level = level);
    });
  }

  Future<void> _stop() {
    _timer?.cancel();
    return _try('The recording was lost. Please try again.', () async {
      _step = _Step.start;
      if (await Voice.stop()) {
        _step = _Step.recorded;
      } else {
        _problem = 'That was too short to record. Tap Stop when you have finished reading.';
      }
    });
  }

  Future<void> _listen() async {
    if (_playing) return _quietly(Voice.stopPlaying);
    setState(() {
      _playing = true;
      _problem = null;
    });
    try {
      await Voice.play();
    } on PlatformException {
      _problem = 'The recording could not be played.';
    }
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(liveRegion: true, child: Text(_problem!)),
          ),
        ...switch (_step) {
          _Step.start when !widget.mayRecord => const <Widget>[],
          _Step.start => [
            if (widget.onRated == null)
              OutlinedButton.icon(
                onPressed: _busy ? null : _record,
                icon: const Icon(Icons.mic),
                label: const Text('Record yourself'),
              )
            else
              FilledButton.icon(
                onPressed: _busy ? null : _record,
                icon: const Icon(Icons.mic),
                label: const Text('Record yourself'),
              ),
            const SizedBox(height: 8),
            Text(
              'Your recording stays on this phone and is deleted when you go on.',
              style: small,
              textAlign: TextAlign.center,
            ),
            if (widget.onRated != null) _withoutRecording(),
          ],
          _Step.recording => [
            Semantics(
              liveRegion: true,
              child: Text(
                widget.onRated == null
                    ? 'Recording. Say it aloud now.'
                    : 'Recording. Read aloud now.',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                // Speech is quiet on this scale; the root makes it move visibly.
                value: math.sqrt(_level.clamp(0, 1)),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_length.inSeconds} s',
              style: small,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : _stop,
              icon: const Icon(Icons.stop),
              label: const Text('Stop'),
            ),
          ],
          _Step.recorded => [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _listen,
                  icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                  label: Text(_playing ? 'Stop' : 'Listen'),
                ),
                if (widget.mayRecord)
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _record,
                    icon: const Icon(Icons.mic),
                    label: const Text('Record again'),
                  ),
              ],
            ),
            if (widget.onRated != null) ..._ratings(theme),
          ],
          _Step.withoutRecording =>
            widget.onRated == null ? const <Widget>[] : _ratings(theme),
          _Step.refused || _Step.blocked => [
            Text(
              _step == _Step.blocked
                  ? "The app may not use the microphone. If Android doesn't ask you again, "
                        'you can allow it in the settings, or go on without recording.'
                  : 'Without the microphone the app cannot record you. You can still read '
                        'aloud and rate yourself.',
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _busy ? null : _record,
              child: const Text('Ask me again'),
            ),
            if (_step == _Step.blocked)
              OutlinedButton(
                onPressed: () => _try(
                  "Android's settings could not be opened.",
                  Voice.openSettings,
                ),
                child: const Text('Open settings'),
              ),
            _withoutRecording(),
          ],
        },
        if (widget.onCannotSpeak != null &&
            _step != _Step.recording &&
            _step != _Step.recorded)
          TextButton(
            onPressed: _busy ? null : widget.onCannotSpeak,
            child: const Text("I can't speak right now"),
          ),
      ],
    );
  }

  Widget _withoutRecording() => TextButton(
    onPressed: _busy
        ? null
        : () => setState(() {
            _step = _Step.withoutRecording;
            _problem = null;
          }),
    child: const Text('Read aloud without recording'),
  );

  List<Widget> _ratings(ThemeData theme) => [
    const SizedBox(height: 16),
    Text(
      widget.question,
      style: theme.textTheme.titleMedium,
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in SelfRating.values)
          OutlinedButton(
            onPressed: _busy ? null : () => widget.onRated!(r),
            child: Text(r.label),
          ),
      ],
    ),
    const SizedBox(height: 8),
    Text(
      _step == _Step.recorded
          ? 'You judge this yourself; the app does not listen to it.'
          : 'Read it aloud first, then choose.',
      style: theme.textTheme.bodySmall,
      textAlign: TextAlign.center,
    ),
  ];
}
