import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/voice/voice.dart';
import 'package:teaching_islam/features/voice/voice_practice.dart';

/// Stands in for the phone's microphone and speaker.
class FakePhone {
  final calls = <String>[];
  String answer = 'granted';
  bool heard = true;
  bool startFails = false;
  Completer<void>? playing;

  Future<Object?> handle(MethodCall call) async {
    if (call.method != 'level') calls.add(call.method);
    switch (call.method) {
      case 'ask':
        return answer;
      case 'start' when startFails:
        throw PlatformException(code: 'voice');
      case 'level':
        return 8000;
      case 'stop':
        return heard;
      case 'play':
        await (playing = Completer<void>()).future;
      case 'stopPlaying':
        playing?.complete();
    }
    return null;
  }
}

void main() {
  late FakePhone phone;
  final ratings = <SelfRating>[];
  var skipped = 0;

  Future<void> open(WidgetTester tester) async {
    phone = FakePhone();
    ratings.clear();
    skipped = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('org.teachingislam/voice'),
      phone.handle,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: VoicePractice(
              onRated: ratings.add,
              onCannotSpeak: () => skipped++,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump();
  }

  const android = TargetPlatformVariant({TargetPlatform.android});

  testWidgets('record, listen, rate; the recording is deleted on leaving', (
    tester,
  ) async {
    await open(tester);
    expect(
      phone.calls,
      isEmpty,
      reason: 'the microphone was asked for unasked',
    );
    expect(find.text('Good'), findsNothing);

    await tap(tester, 'Record yourself');
    expect(phone.calls, ['ask', 'start']);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Recording. Read aloud now.'), findsOneWidget);

    await tap(tester, 'Stop');
    await tap(tester, 'Listen');
    expect(find.text('Stop'), findsOneWidget);
    phone.playing!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Listen'), findsOneWidget);

    await tap(tester, 'Good');
    expect(ratings, [SelfRating.good]);

    await tester.pumpWidget(const SizedBox());
    expect(phone.calls.last, 'clear');
  }, variant: android);

  testWidgets('recording stops by itself, and when the app is left', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Record yourself');
    for (var i = 0; i < 601; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(phone.calls.last, 'stop');
    expect(find.text('Listen'), findsOneWidget);

    await tap(tester, 'Record again');
    expect(phone.calls.last, 'start');
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(phone.calls.last, 'stop');
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await tester.pump();
    expect(find.text('Listen'), findsOneWidget);
  }, variant: android);

  testWidgets('a refused microphone never blocks the learner', (tester) async {
    await open(tester);
    phone.answer = 'denied';
    await tap(tester, 'Record yourself');
    expect(phone.calls, ['ask']);
    expect(find.text('Ask me again'), findsOneWidget);
    phone.answer = 'blocked';
    await tap(tester, 'Ask me again');
    await tap(tester, 'Open settings');
    expect(phone.calls.last, 'openSettings');
    await tap(tester, 'Read aloud without recording');
    await tap(tester, 'Nearly');
    expect(ratings, [SelfRating.nearly]);
    await tap(tester, "I can't speak right now");
    expect(skipped, 1);
  }, variant: android);

  testWidgets('says what went wrong when the phone cannot record', (
    tester,
  ) async {
    await open(tester);
    phone.startFails = true;
    await tap(tester, 'Record yourself');
    expect(find.textContaining('could not start'), findsOneWidget);
    phone
      ..startFails = false
      ..heard = false;
    await tap(tester, 'Record yourself');
    await tap(tester, 'Stop');
    expect(find.textContaining('too short'), findsOneWidget);
    expect(find.text('Record yourself'), findsOneWidget);
  }, variant: android);

  testWidgets('every step fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester);
    await tap(tester, 'Record yourself');
    await tester.ensureVisible(find.text('Stop'));
    await tap(tester, 'Stop');
    phone.answer = 'blocked';
    await tester.ensureVisible(find.text('Record again'));
    await tap(tester, 'Record again');
    expect(find.text('Open settings'), findsOneWidget);
    // A step that does not fit throws, which fails this test.
  }, variant: android);

  testWidgets('without a recorder the learner still reads aloud and rates', (
    tester,
  ) async {
    await open(tester);
    expect(Voice.supported, isFalse);
    expect(find.text('Record yourself'), findsNothing);
    await tap(tester, 'Not yet');
    expect(ratings, [SelfRating.again]);
    await tester.pumpWidget(const SizedBox());
    expect(phone.calls, isEmpty);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
}
