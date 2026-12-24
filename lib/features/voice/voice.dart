import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android's answer to whether this app may use the microphone.
enum MicAnswer {
  granted,

  /// Refused for now; Android will ask again.
  denied,

  /// Refused for good; only Android's settings can allow it.
  blocked,
}

/// Records the learner's voice and plays it back, through VoiceRecorder.kt. There is only
/// ever one recording. It never leaves the phone, and nothing here judges it.
abstract final class Voice {
  static const _channel = MethodChannel('org.teachingislam/voice');

  /// How loud Android's meter can go.
  static const _loudest = 32767;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Shows Android's microphone question unless it was answered before. Call it only when
  /// the learner has tapped a record button.
  static Future<MicAnswer> ask() async =>
      MicAnswer.values.byName((await _channel.invokeMethod<String>('ask'))!);

  /// Starts a new recording; the one before is deleted.
  static Future<void> start() => _channel.invokeMethod('start');

  /// How loud it was since the last call, from 0 to 1.
  static Future<double> level() async =>
      (await _channel.invokeMethod<int>('level') ?? 0) / _loudest;

  /// Whether there is now something to listen to.
  static Future<bool> stop() async =>
      await _channel.invokeMethod<bool>('stop') ?? false;

  /// Plays the recording; done when it ends or [stopPlaying] is called.
  static Future<void> play() => _channel.invokeMethod('play');

  static Future<void> stopPlaying() => _channel.invokeMethod('stopPlaying');

  /// Stops everything and deletes the recording.
  static Future<void> clear() => _channel.invokeMethod('clear');

  static Future<void> openSettings() => _channel.invokeMethod('openSettings');
}
