import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/report/problem_report.dart';
import 'package:teaching_islam/features/report/report_service.dart';
import 'package:teaching_islam/screens/about_screen.dart';

ProblemReport report(String text) => ProblemReport(
  id: ProblemReport.newId(),
  kind: ProblemKind.broken,
  text: text,
  appVersion: '0.1.0',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late List<String> arrived;
  late List<Uri> asked;
  String? state;
  late Object answer; // An HTTP status, or an exception to throw.
  ReportService service() => ReportService(
    url: 'https://reports.example/',
    send: (_, r) async {
      if (answer is int) {
        if (answer == 201) arrived.add(r.text);
        return (status: answer as int, number: answer == 201 ? 12 : null);
      }
      throw answer;
    },
    ask: (url) async {
      asked.add(url);
      if (state == null) throw const SocketException('no internet');
      return state == 'gone'
          ? (status: 404, state: null)
          : (status: 200, state: state);
    },
  );
  setUp(() {
    arrived = [];
    asked = [];
    state = 'open';
    answer = 201;
  });

  test('without an address for reports the feature is off', () {
    expect(ReportService().enabled, isFalse);
    expect(service().enabled, isTrue);
  });

  test('a report holds only what the form says it sends', () {
    expect(report('a').toJson().keys, ['id', 'kind', 'text', 'app']);
    final full = ProblemReport(
      id: ProblemReport.newId(),
      kind: ProblemKind.content,
      text: 'a',
      appVersion: '0.1.0',
      system: 'Android 14',
      lessonId: 'fiqh.purity.1',
    );
    expect(full.toJson().keys, [
      'id',
      'kind',
      'text',
      'app',
      'system',
      'lesson',
    ]);
    expect(ProblemReport.fromJson(full.toJson()).toJson(), full.toJson());
    expect(full.id, matches(r'^[0-9a-f]{16}$'));
  });

  test(
    'written without internet, sent once when the app opens again',
    () async {
      answer = const SocketException('no internet');
      expect(await service().submit(report('first')), SendResult.waiting);
      expect(await service().submit(report('second')), SendResult.waiting);

      answer = 201;
      final reopened = service();
      await Future.wait([reopened.sendWaiting(), reopened.sendWaiting()]);
      expect(arrived, ['first', 'second']);
      await service().sendWaiting();
      expect(arrived, hasLength(2));
    },
  );

  test('a busy receiver means later, a refusal means never', () async {
    for (final busy in [429, 502]) {
      answer = busy;
      expect(await service().submit(report('$busy')), SendResult.waiting);
    }
    answer = 400;
    expect(await service().submit(report('refused')), SendResult.refused);
    answer = 201;
    await service().sendWaiting();
    expect(arrived, isEmpty, reason: 'refused reports are not kept');
  });

  test('says so when too many reports are waiting', () async {
    answer = const SocketException('no internet');
    for (var i = 0; i < 20; i++) {
      expect(await service().submit(report('$i')), SendResult.waiting);
    }
    expect(await service().submit(report('20')), SendResult.full);
  });

  Future<void> aDayLater() async =>
      (await SharedPreferences.getInstance()).remove('reports.lastAsk');

  test('a solved report is answered once', () async {
    final r = report('Search finds nothing');
    await service().submit(r);
    expect(await service().newAnswers(), isEmpty);
    expect(asked.single.queryParameters, {'id': r.id, 'number': '12'});

    state = 'solved';
    expect(await service().newAnswers(), isEmpty, reason: 'asked today');
    await aDayLater();
    final answers = await service().newAnswers();
    expect(answers.single.kind, ProblemKind.broken);
    expect(answers.single.solved, isTrue);

    await aDayLater();
    expect(await service().newAnswers(), isEmpty);
    expect(asked, hasLength(2));
  });

  test(
    'without internet the app asks again, a deleted report is let go',
    () async {
      await service().submit(report('a'));
      state = null;
      expect(await service().newAnswers(), isEmpty);
      await aDayLater();
      state = 'gone';
      expect(await service().newAnswers(), isEmpty);
      await aDayLater();
      await service().newAnswers();
      expect(asked, hasLength(2));
    },
  );

  test('the text of a sent report does not stay on the phone', () async {
    await service().submit(report('something private'));
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect('${prefs.get(key)}', isNot(contains('something private')));
    }
  });

  test('the source code download matches the version someone has', () {
    expect(
      sourceCodeUrl('0.1.0-dev.7faaf4d'),
      endsWith('/archive/7faaf4d.zip'),
    );
    expect(sourceCodeUrl('0.2.0'), endsWith('/archive/refs/tags/v0.2.0.zip'));
    expect(
      sourceCodeUrl('development build'),
      endsWith('/archive/refs/heads/main.zip'),
    );
  });
}
