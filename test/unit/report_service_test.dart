import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/report/feedback_answer.dart';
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
  late List<(Uri, Map<String, dynamic>)> sent;
  String? state;
  late Object answer; // An HTTP status, or an exception to throw.
  ReportService service() => ReportService(
    url: 'https://reports.example/',
    send: (url, r) async {
      if (answer is int) {
        if (answer == 201) {
          arrived.add(r['text'] as String? ?? '${r['question']}');
          sent.add((url, r));
        }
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
    sent = [];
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

  FeedbackAnswer sounds(String water, {String comment = ''}) => FeedbackAnswer(
    question: 'reward-sounds',
    answers: {'water': water, 'vibration': 'soft-tap'},
    comment: comment,
  );

  test('a feedback answer goes to its own address, without a lesson', () async {
    final result = await service().sendFeedback(sounds('4', comment: ' Nice '));
    expect(result, SendResult.sent);
    final (url, json) = sent.single;
    expect(url.toString(), 'https://reports.example/feedback');
    expect(json.keys, [
      'id',
      'question',
      'version',
      'answers',
      'comment',
      'app',
    ]);
    expect(json['answers'], {'water': '4', 'vibration': 'soft-tap'});
    expect(json['comment'], 'Nice');
  });

  test(
    'a changed answer replaces the earlier one, by the same number',
    () async {
      await service().sendFeedback(sounds('4'));
      await service().sendFeedback(sounds('2'));
      expect(sent, hasLength(2));
      expect(sent.first.$2['id'], sent.last.$2['id']);
      final saved = await service().savedFeedback();
      expect(saved.keys, ['reward-sounds']);
      expect(saved.values.single.answers['water'], '2');
    },
  );

  test('feedback waits for a receiver, then only the latest is sent', () async {
    final none = ReportService(send: (_, _) => throw StateError('no address'));
    expect(await none.sendFeedback(sounds('1')), SendResult.waiting);
    expect(await none.sendFeedback(sounds('5')), SendResult.waiting);
    await service().sendWaiting();
    await service().sendWaiting();
    expect(sent.single.$2['answers'], containsPair('water', '5'));
  });

  test(
    'without internet feedback waits, a refused answer is not repeated',
    () async {
      answer = const SocketException('no internet');
      expect(await service().sendFeedback(sounds('3')), SendResult.waiting);
      answer = 400;
      expect(await service().sendFeedback(sounds('3')), SendResult.refused);
      answer = 201;
      await service().sendWaiting();
      expect(sent, isEmpty);
    },
  );

  test('answers given during a slow send are saved at once and all sent', () async {
    final slow = Completer<void>();
    final got = <String>[];
    final service = ReportService(
      url: 'https://reports.example/',
      send: (_, r) async {
        got.add('${r['question']} ${r['answers']}');
        if (got.length == 1) await slow.future;
        return (status: 201, number: 1);
      },
    );
    FeedbackAnswer answer(String question, String rating) =>
        FeedbackAnswer(question: question, answers: {'pen': rating});
    final first = service.sendFeedback(answer('one', '1'));
    while (got.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    // The same question again, and another one, while the first is on its way.
    final changed = service.sendFeedback(answer('one', '5'));
    final second = service.sendFeedback(answer('two', '3'));
    await Future<void>.delayed(Duration.zero);
    final saved = await service.savedFeedback();
    expect(saved['one']!.answers, {'pen': '5'});
    expect(saved['two']!.answers, {'pen': '3'});
    slow.complete();
    expect(await Future.wait([first, changed, second]), [
      SendResult.sent,
      SendResult.sent,
      SendResult.sent,
    ]);
    expect(got, ['one {pen: 1}', 'one {pen: 5}', 'two {pen: 3}']);
  });

  test('damaged saved feedback does not stop anything', () async {
    SharedPreferences.setMockInitialValues({
      'feedback.answers': '{"a": 1, "b": {"id": "x", "answer": {}}}',
    });
    expect(await service().savedFeedback(), isEmpty);
    expect(await service().sendFeedback(sounds('3')), SendResult.sent);
  });

  test('feedback that the receiver would refuse is caught early', () {
    for (final bad in <FeedbackAnswer Function()>[
      () => FeedbackAnswer(question: 'Reward sounds', answers: {'a': 'b'}),
      () => FeedbackAnswer(question: 'q', answers: {'a': 'free text'}),
      () => FeedbackAnswer(question: 'q', answers: {}),
      () => FeedbackAnswer(question: 'q', answers: {}, comment: 'a' * 501),
      () => FeedbackAnswer(
        question: 'q',
        answers: {for (var i = 0; i < 31; i++) '$i': '1'},
      ),
    ]) {
      expect(bad, throwsArgumentError);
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
