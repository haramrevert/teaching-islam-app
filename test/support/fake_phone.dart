import 'dart:async';

import 'package:flutter/services.dart';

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
