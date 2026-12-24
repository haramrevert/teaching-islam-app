import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments.dart';

/// What became of a request to play something, so Settings can explain a silence.
enum PlayResult { played, phoneSilent, noVibrator, unavailable }

/// Sounds and vibrations at the moments something was achieved. Both are off until the
/// learner switches them on, and both follow the phone's silent mode.
class FeedbackStore extends ChangeNotifier {
  static const _channel = MethodChannel('org.teachingislam/feedback');

  static const _soundOnKey = 'feedback.soundOn';
  static const _soundKey = 'feedback.sound';
  static const _vibrationOnKey = 'feedback.vibrationOn';
  static const _vibrationKey = 'feedback.vibration';

  bool _soundOn = false;
  bool _vibrationOn = false;
  bool _naturalOnly = false;
  SoundSet _sound = SoundSet.pen;
  VibrationStyle _vibration = VibrationStyle.ripple;
  final Map<Moment, int> _turn = {};

  bool get soundOn => _soundOn;
  bool get vibrationOn => _vibrationOn;
  VibrationStyle get vibration => _vibration;

  /// The chosen sound, or a natural one while only those are wanted.
  SoundSet get sound => _naturalOnly && !_sound.natural ? SoundSet.pen : _sound;

  /// The sounds on offer.
  List<SoundSet> get sounds => [
    for (final s in SoundSet.values)
      if (s.natural || !_naturalOnly) s,
  ];

  /// Leaves out sounds that resemble a musical instrument. The learner's own choice is
  /// kept, and comes back when this is switched off.
  bool get naturalOnly => _naturalOnly;
  set naturalOnly(bool value) {
    if (value == _naturalOnly) return;
    _naturalOnly = value;
    notifyListeners();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _soundOn = p.getBool(_soundOnKey) ?? false;
    _vibrationOn = p.getBool(_vibrationOnKey) ?? false;
    _sound = SoundSet.values.asNameMap()[p.getString(_soundKey)] ?? _sound;
    _vibration =
        VibrationStyle.values.asNameMap()[p.getString(_vibrationKey)] ??
        _vibration;
    notifyListeners();
  }

  Future<void> setSoundOn(bool value) async {
    _soundOn = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_soundOnKey, value);
  }

  Future<void> setVibrationOn(bool value) async {
    _vibrationOn = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(
      _vibrationOnKey,
      value,
    );
  }

  Future<void> setSound(SoundSet value) async {
    _sound = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      _soundKey,
      value.name,
    );
  }

  Future<void> setVibration(VibrationStyle value) async {
    _vibration = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      _vibrationKey,
      value.name,
    );
  }

  /// Plays what the learner switched on for [moment]; with both off it does nothing. Call
  /// it when the moment's animation starts, and give the time of its main hit as [hitAt]
  /// when that is later than [Moment.hitMs].
  void play(Moment moment, {Duration? hitAt}) {
    if (!_soundOn && !_vibrationOn) return;
    unawaited(
      _send(
        moment,
        sound: _soundOn ? sound : null,
        vibration: _vibrationOn ? vibration : null,
        hitAt: hitAt,
      ),
    );
  }

  /// Plays [sound] or [vibration] now, switched on or not, so the learner can judge it.
  Future<PlayResult> tryOut(
    Moment moment, {
    SoundSet? sound,
    VibrationStyle? vibration,
  }) => _send(moment, sound: sound, vibration: vibration);

  Future<PlayResult> _send(
    Moment moment, {
    required SoundSet? sound,
    required VibrationStyle? vibration,
    Duration? hitAt,
  }) async {
    final turn = _turn[moment] ?? 0;
    if (sound != null) _turn[moment] = (turn + 1) % SoundSet.variations;
    final delay = (hitAt?.inMilliseconds ?? moment.hitMs) - moment.hitMs;
    try {
      final result = await _channel.invokeMethod<String>('play', {
        'delay': delay < 0 ? 0 : delay,
        if (sound != null) 'sound': sound.asset(moment, turn + 1),
        if (vibration != null)
          'beats': [
            for (final b in vibration.beats(moment))
              {'at': b.atMs, 'touch': b.touch.name, 'strength': b.strength},
          ],
      });
      return PlayResult.values.asNameMap()[result] ?? PlayResult.unavailable;
    } on MissingPluginException {
      // Not on Android: nothing plays yet.
      return PlayResult.unavailable;
    } on PlatformException {
      // A missing sound must never get in the way of learning.
      return PlayResult.unavailable;
    }
  }
}

/// Makes sounds and vibrations available to every screen.
class FeedbackScope extends InheritedNotifier<FeedbackStore> {
  const FeedbackScope({
    super.key,
    required FeedbackStore store,
    required super.child,
  }) : super(notifier: store);

  /// The store, or null outside the app (for example when a test builds one screen alone).
  static FeedbackStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FeedbackScope>()?.notifier;

  /// The same, without rebuilding when it changes: for a tap or the end of a check.
  static FeedbackStore? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FeedbackScope>()?.notifier;
}
