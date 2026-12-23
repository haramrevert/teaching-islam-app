import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/feedback/feedback_store.dart';
import 'package:teaching_islam/features/feedback/moments.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('org.teachingislam/feedback');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <Map<Object?, Object?>>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.arguments as Map<Object?, Object?>);
      return 'played';
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('every sound file exists, and pubspec.yaml bundles its folder', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final s in SoundSet.values) {
      expect(pubspec, contains('assets/sounds/${s.name}/'));
      for (final m in Moment.values) {
        for (var n = 1; n <= SoundSet.variations; n++) {
          expect(File(s.asset(m, n)).existsSync(), isTrue);
        }
      }
    }
  });

  test('vibrations run forward, land on the hit and stay short', () {
    for (final style in VibrationStyle.values) {
      for (final m in Moment.values) {
        final beats = style.beats(m);
        final at = [for (final b in beats) b.atMs];
        expect(at, [...at]..sort(), reason: '$style $m');
        expect(at.first, greaterThanOrEqualTo(0));
        expect(at.last, lessThan(4500));
        expect(at, contains(m.hitMs), reason: '$style $m');
        for (final b in beats) {
          expect(b.strength, inInclusiveRange(0.1, 1));
        }
        // Phones that can only switch on and off leave out rises and falls.
        expect(
          beats.any((b) => b.touch != Touch.rise && b.touch != Touch.fall),
          isTrue,
          reason: '$style $m',
        );
      }
    }
  });

  test('nothing plays until the learner switches something on', () async {
    final f = FeedbackStore();
    await f.load();
    f.play(Moment.topicPassed);
    await pumpEventQueue();
    expect(calls, isEmpty);

    await f.setVibrationOn(true);
    f.play(Moment.topicPassed);
    await pumpEventQueue();
    expect(calls.single.containsKey('sound'), isFalse);
    expect(calls.single['beats'], isNotEmpty);
  });

  test('the variations take turns and a late hit delays the sound', () async {
    final f = FeedbackStore();
    await f.setSoundOn(true);
    for (var i = 0; i < 4; i++) {
      f.play(
        Moment.topicPassed,
        hitAt: Duration(milliseconds: i == 3 ? 700 : 150),
      );
    }
    await pumpEventQueue();
    expect(
      [for (final c in calls) c['sound']],
      [
        for (final n in [1, 2, 3, 1]) 'assets/sounds/pen/topic_passed_$n.ogg',
      ],
    );
    expect([for (final c in calls) c['delay']], [0, 0, 0, 550]);
  });

  test('choices are kept, and an unknown saved one is ignored', () async {
    final f = FeedbackStore();
    await f.setSoundOn(true);
    await f.setSound(SoundSet.glass);
    await f.setVibration(VibrationStyle.swell);
    final again = FeedbackStore();
    await again.load();
    expect(again.soundOn, isTrue);
    expect(again.vibrationOn, isFalse);
    expect(again.sound, SoundSet.glass);
    expect(again.vibration, VibrationStyle.swell);

    SharedPreferences.setMockInitialValues({'feedback.sound': 'gone'});
    final other = FeedbackStore();
    await other.load();
    expect(other.sound, SoundSet.pen);
  });

  test('natural only hides instrument-like sounds, not the choice', () async {
    final f = FeedbackStore();
    await f.setSound(SoundSet.string);
    f.naturalOnly = true;
    expect(f.sounds, [SoundSet.pen, SoundSet.tile, SoundSet.water]);
    expect(f.sound, SoundSet.pen);
    f.naturalOnly = false;
    expect(f.sound, SoundSet.string);
  });

  test('a phone without this feature is not a crash', () async {
    messenger.setMockMethodCallHandler(channel, null);
    expect(
      await FeedbackStore().tryOut(Moment.topicPassed, sound: SoundSet.pen),
      PlayResult.unavailable,
    );
  });
}
