import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/update/update_service.dart';
import 'package:teaching_islam/features/update/update_widgets.dart';

/// The update dialog from offer to Android's installer. The download comes from a
/// small web server inside the test; Android's side is played by a stand-in.
void main() {
  const channel = MethodChannel('org.teachingislam/updates');
  const apk = [1, 2, 3, 4, 5];
  late Directory dir;
  late bool allowed;
  late List<String> installed;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('updates');
    allowed = true;
    installed = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'updateDir':
              return dir.path;
            case 'canInstall':
              return allowed;
            case 'install':
              final args = call.arguments as Map<Object?, Object?>;
              installed.add(args['path']! as String);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    dir.deleteSync(recursive: true);
  });

  /// Offers an update served with [status], announced as [size] bytes.
  Future<void> offer(
    WidgetTester tester, {
    int status = 200,
    int size = 5,
  }) async {
    await tester.runAsync(() async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      unawaited(
        server.forEach((request) async {
          request.response.statusCode = status;
          if (status == 200) request.response.add(apk);
          await request.response.close();
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateDialog(
            update: AvailableUpdate(
              build: 9,
              title: 'Build 9',
              notes: 'A clearer path.',
              apkUrl: 'http://127.0.0.1:${server.port}/app.apk',
              size: size,
            ),
          ),
        ),
      );
    });
  }

  /// Taps the button, then lets the real download run until [done] is on screen.
  Future<void> tapUntil(WidgetTester tester, String button, Finder done) async {
    // Tests normally answer every request with "400"; use the real client here.
    await HttpOverrides.runZoned(() async {
      await tester.runAsync(() async {
        await tester.tap(find.text(button));
        for (var i = 0; i < 100 && done.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
    }, createHttpClient: _realClient);
    expect(done, findsOne);
  }

  testWidgets('downloads the APK and hands it to the installer', (
    tester,
  ) async {
    await offer(tester);
    expect(find.textContaining('A clearer path.'), findsOne);
    await tapUntil(tester, 'Download and install', find.text('Installing'));
    expect(installed, hasLength(1));
    expect(File(installed.single).readAsBytesSync(), apk);
  });

  testWidgets('asks for permission once, then installs', (tester) async {
    allowed = false;
    await offer(tester);
    await tapUntil(
      tester,
      'Download and install',
      find.text('Allow updates once'),
    );
    expect(installed, isEmpty);
    allowed = true;
    await tapUntil(tester, 'Install', find.text('Installing'));
    expect(installed, hasLength(1));
  });

  testWidgets('a failed download says so and installs nothing', (tester) async {
    await offer(tester, status: 404);
    await tapUntil(
      tester,
      'Download and install',
      find.text('Update not installed'),
    );
    expect(find.text('Try again'), findsOne);
    expect(installed, isEmpty);
  });
}

HttpClient _realClient(SecurityContext? context) =>
    _RealHttp().createHttpClient(context);

class _RealHttp extends HttpOverrides {}
