import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/update/update_service.dart';

/// Downloading an update: an earlier complete download is used again, a cut-off
/// one is continued, a damaged one is never installed, and files of other builds
/// are removed. The APK comes from a small web server inside the test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('org.teachingislam/updates');
  final apk = List<int>.generate(1000, (i) => i % 251);
  const goodHash = 'aa11';
  late Directory dir;
  late HttpServer server;
  late List<String?> ranges;
  late bool honourRange;
  late String hashAnswer;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('updates');
    ranges = [];
    honourRange = true;
    hashAnswer = goodHash;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'updateDir':
              return dir.path;
            case 'sha256':
              return hashAnswer;
          }
          return null;
        });
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    unawaited(
      server.forEach((request) async {
        final range = request.headers.value(HttpHeaders.rangeHeader);
        ranges.add(range);
        final from = range == null || !honourRange
            ? 0
            : int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
        request.response.statusCode = from > 0 ? 206 : 200;
        request.response.add(apk.sublist(from));
        await request.response.close();
      }),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await server.close(force: true);
    dir.deleteSync(recursive: true);
  });

  AvailableUpdate update({String? sha256 = goodHash}) => AvailableUpdate(
    build: 300,
    title: 'Build 300',
    notes: '',
    apkUrl: 'http://127.0.0.1:${server.port}/learn-islam-build300.apk',
    size: apk.length,
    sha256: sha256,
  );

  Future<String> download(AvailableUpdate u) => HttpOverrides.runZoned(
    () => UpdateService.download(u, (_) {}),
    createHttpClient: (c) => _RealHttp().createHttpClient(c),
  );

  File file(String name) => File('${dir.path}/$name');

  test('downloads under the build\'s own name', () async {
    final path = await download(update());
    expect(path, endsWith('learn-islam-build300.apk'));
    expect(File(path).readAsBytesSync(), apk);
    expect(ranges, [null]);
  });

  test('uses a complete earlier download without downloading again', () async {
    file('learn-islam-build300.apk').writeAsBytesSync(apk);
    final path = await download(update());
    expect(File(path).readAsBytesSync(), apk);
    expect(ranges, isEmpty);
  });

  test('a same-named file of the wrong size is downloaded again', () async {
    file('learn-islam-build300.apk').writeAsBytesSync(apk.sublist(0, 10));
    final path = await download(update());
    expect(File(path).readAsBytesSync(), apk);
    expect(ranges, [null]);
  });

  test('continues a cut-off download from where it stopped', () async {
    file('learn-islam-build300.apk.part').writeAsBytesSync(apk.sublist(0, 400));
    final path = await download(update());
    expect(File(path).readAsBytesSync(), apk);
    expect(ranges, ['bytes=400-']);
  });

  test('starts again when the server sends the whole file', () async {
    honourRange = false;
    file('learn-islam-build300.apk.part').writeAsBytesSync(apk.sublist(0, 400));
    final path = await download(update());
    expect(File(path).readAsBytesSync(), apk);
  });

  test(
    'a download with the wrong checksum is deleted, not installed',
    () async {
      hashAnswer = 'bb22';
      await expectLater(download(update()), throwsA(isA<HttpException>()));
      expect(dir.listSync(), isEmpty);
    },
  );

  test('removes the files of other builds', () async {
    file('learn-islam-build290.apk').writeAsBytesSync([1]);
    file('learn-islam-build299.apk.part').writeAsBytesSync([1]);
    await download(update(sha256: null));
    expect(dir.listSync().map((f) => f.uri.pathSegments.last), [
      'learn-islam-build300.apk',
    ]);
  });

  test('starting a second download while one runs shares it', () async {
    final both = await HttpOverrides.runZoned(
      () => Future.wait([
        UpdateService.download(update(), (_) {}),
        UpdateService.download(update(), (_) {}),
      ]),
      createHttpClient: (c) => _RealHttp().createHttpClient(c),
    );
    expect(both[0], both[1]);
    expect(File(both[0]).readAsBytesSync(), apk);
    expect(ranges, hasLength(1));
  });

  test('reads the build number from an update file name', () {
    expect(UpdateService.buildOfFile('learn-islam-build300.apk'), 300);
    expect(UpdateService.buildOfFile('learn-islam-build12.apk.part'), 12);
    expect(UpdateService.buildOfFile('notes.txt'), isNull);
  });
}

class _RealHttp extends HttpOverrides {}
