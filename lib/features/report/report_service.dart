import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/settings_screen.dart' show appVersion;
import 'feedback_answer.dart';
import 'problem_report.dart';

/// Where reports are sent: the receiver in server/problem-reports. Not a secret.
/// While it is empty, the app does not show "Report a problem" at all.
const _reportUrl = String.fromEnvironment('REPORT_URL');

/// What happened to a report after the learner pressed Send.
enum SendResult {
  /// It arrived.
  sent,

  /// It is saved on the phone and goes out when the app next opens with internet.
  waiting,

  /// The receiver will never accept it, so it is not kept.
  refused,

  /// Too many reports are already waiting on this phone; this one is not kept.
  full,
}

/// Sends one report or feedback answer. Returns the HTTP status and, on success, the number under which it
/// was filed. Throws without internet.
typedef ReportSender = Future<({int status, int? number})> Function(
  Uri url,
  Map<String, dynamic> json,
);

/// Asks the receiver at this address about one sent report. Returns the HTTP status and,
/// on success, 'open', 'solved' or 'closed'. Throws without internet.
typedef ReportAsker = Future<({int status, String? state})> Function(Uri url);

/// A report that got its answer.
class ReportAnswer {
  const ReportAnswer({
    required this.kind,
    required this.sentOn,
    required this.solved,
  });

  final ProblemKind kind;
  final DateTime sentOn;

  /// False if it was looked at but nothing was changed.
  final bool solved;
}

/// Saves reports on the phone first and then sends them, so none is lost when there
/// is no internet or the app closes.
class ReportService {
  ReportService({this._url = _reportUrl, this._send = _post, this._ask = _get});

  static const _key = 'reports.waiting';
  static const _maxWaiting = 20;

  /// Sent reports without an answer yet: only their numbers, kind and day, not the text.
  static const _sentKey = 'reports.sent';
  static const _lastAskKey = 'reports.lastAsk';
  static const _askEvery = Duration(days: 1);
  static const _maxSent = 20;

  /// The latest answer to each feedback question: {question: {id, sent, answer}}.
  static const _feedbackKey = 'feedback.answers';

  /// After this long the app stops asking about a report.
  static const _giveUpAfter = Duration(days: 180);
  static const _channel = MethodChannel('org.teachingislam/updates');

  final String _url;
  final ReportSender _send;
  final ReportAsker _ask;

  /// The current run over the waiting reports; a new run starts after it.
  late Future<void> _last = Future.value();

  bool get enabled => _url.isNotEmpty;

  /// Such as "Android 14". Null where the system can't be asked (tests, web).
  static Future<String?> system() async {
    try {
      final version = await _channel.invokeMethod<String>('androidVersion');
      return version == null ? null : 'Android $version';
    } on Object {
      return null;
    }
  }

  /// Saves [report], then tries to send everything that is waiting.
  Future<SendResult> submit(ProblemReport report) => _inTurn(() async {
    final prefs = await SharedPreferences.getInstance();
    final waiting = prefs.getStringList(_key) ?? const [];
    if (waiting.length >= _maxWaiting) return SendResult.full;
    await prefs.setStringList(_key, [...waiting, jsonEncode(report.toJson())]);
    final results = await _sendWaiting(prefs);
    return results[report.id] ?? SendResult.waiting;
  });

  /// Sends reports that were written without internet. Called when the app opens.
  Future<void> sendWaiting() async {
    if (!enabled) return;
    await _inTurn(() async {
      final prefs = await SharedPreferences.getInstance();
      await _sendWaiting(prefs);
      await _sendFeedback(prefs);
    });
  }

  /// Saves [answer] in place of any earlier answer to the same question, then tries to
  /// send it. Works before there is a receiver too: the answer waits on the phone.
  Future<SendResult> sendFeedback(FeedbackAnswer answer) async {
    final prefs = await SharedPreferences.getInstance();
    final all = _feedback(prefs);
    all[answer.question] = {
      // The same number again, so the new answer replaces the earlier one.
      'id': all[answer.question]?['id'] ?? ProblemReport.newId(),
      'sent': false,
      'answer': answer.toJson(),
    };
    // Saved at once, not after a send that is still running: the learner may leave.
    await prefs.setString(_feedbackKey, jsonEncode(all));
    if (!enabled) return SendResult.waiting;
    return _inTurn(() async {
      final results = await _sendFeedback(prefs);
      // The run before this one may have taken it along.
      final sent = _feedback(prefs)[answer.question]?['sent'] == true;
      return results[answer.question] ??
          (sent ? SendResult.sent : SendResult.waiting);
    });
  }

  /// The latest answer to each question answered on this phone, by question.
  Future<Map<String, FeedbackAnswer>> savedFeedback() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final MapEntry(:key, :value) in _feedback(prefs).entries)
        key: FeedbackAnswer.fromJson(value['answer'] as Map<String, dynamic>),
    };
  }

  /// Saved answers; one that can't be read is left out.
  Map<String, Map<String, dynamic>> _feedback(SharedPreferences prefs) {
    final result = <String, Map<String, dynamic>>{};
    try {
      final all = jsonDecode(prefs.getString(_feedbackKey) ?? '{}') as Map;
      for (final MapEntry(:key, :value) in all.entries) {
        try {
          final saved = value as Map<String, dynamic>;
          FeedbackAnswer.fromJson(saved['answer'] as Map<String, dynamic>);
          if (saved['id'] is String) result[key as String] = saved;
        } on Object {
          continue;
        }
      }
    } on Object {
      return result;
    }
    return result;
  }

  Future<Map<String, SendResult>> _sendFeedback(SharedPreferences prefs) async {
    final results = <String, SendResult>{};
    final all = _feedback(prefs);
    final waiting = [
      for (final MapEntry(:key, :value) in all.entries)
        if (value['sent'] != true) key,
    ];
    if (waiting.isEmpty) return results;
    final phone = await system();
    for (final question in waiting) {
      final saved = all[question]!;
      final int status;
      try {
        final reply = await _send(Uri.parse(_url).replace(path: '/feedback'), {
          'id': saved['id'],
          ...saved['answer'] as Map<String, dynamic>,
          'app': appVersion,
          'system': ?phone,
        });
        status = reply.status;
      } on Object {
        break; // No internet: the rest would fail too.
      }
      if (status >= 200 && status < 300) {
        results[question] = SendResult.sent;
      } else if (status == 400 || status == 413) {
        results[question] = SendResult.refused; // Sending it again won't help.
      } else {
        break; // Too busy or broken for the moment: try again next time.
      }
      // Read again: answers may have been given or changed while this one was sent.
      final now = _feedback(prefs);
      if (jsonEncode(now[question]?['answer']) != jsonEncode(saved['answer'])) {
        continue;
      }
      now[question] = {...saved, 'sent': true};
      await prefs.setString(_feedbackKey, jsonEncode(now));
    }
    return results;
  }

  /// Runs [work] after any earlier run has finished, so two never send the same report.
  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<Map<String, SendResult>> _sendWaiting(SharedPreferences prefs) async {
    final results = <String, SendResult>{};
    for (final saved in prefs.getStringList(_key) ?? const <String>[]) {
      final ProblemReport report;
      try {
        report = ProblemReport.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
      } on Object {
        await _forget(prefs, saved);
        continue;
      }
      final ({int status, int? number}) reply;
      try {
        reply = await _send(Uri.parse(_url), report.toJson());
      } on Object {
        break; // No internet: the rest would fail too.
      }
      final status = reply.status;
      if (status >= 200 && status < 300) {
        results[report.id] = SendResult.sent;
        if (reply.number case final number?) {
          await _remember(prefs, report, number);
        }
      } else if (status == 400 || status == 413) {
        results[report.id] = SendResult.refused;
      } else {
        break; // Too busy or broken for the moment: try again next time.
      }
      await _forget(prefs, saved);
    }
    return results;
  }

  Future<void> _forget(SharedPreferences prefs, String saved) =>
      prefs.setStringList(_key, [
        ...(prefs.getStringList(_key) ?? const <String>[]).where(
          (s) => s != saved,
        ),
      ]);

  Future<void> _remember(
    SharedPreferences prefs,
    ProblemReport report,
    int number,
  ) {
    final sent = [
      ...(prefs.getStringList(_sentKey) ?? const <String>[]),
      jsonEncode({
        'id': report.id,
        'number': number,
        'kind': report.kind.name,
        'sent': DateTime.now().millisecondsSinceEpoch,
      }),
    ];
    final tooMany = sent.length - _maxSent;
    return prefs.setStringList(
      _sentKey,
      tooMany > 0 ? sent.sublist(tooMany) : sent,
    );
  }

  /// Asks, at most once a day, whether sent reports are solved. Returns each answer once.
  Future<List<ReportAnswer>> newAnswers() async {
    if (!enabled) return const [];
    return _inTurn(() async {
      final prefs = await SharedPreferences.getInstance();
      final sent = prefs.getStringList(_sentKey) ?? const <String>[];
      final now = DateTime.now();
      final last = prefs.getInt(_lastAskKey) ?? 0;
      if (sent.isEmpty ||
          now.millisecondsSinceEpoch - last < _askEvery.inMilliseconds) {
        return const <ReportAnswer>[];
      }
      final answers = <ReportAnswer>[];
      final keep = <String>[];
      for (final (i, saved) in sent.indexed) {
        try {
          final report = jsonDecode(saved) as Map<String, dynamic>;
          final sentOn = DateTime.fromMillisecondsSinceEpoch(
            report['sent'] as int,
          );
          if (now.difference(sentOn) > _giveUpAfter) continue;
          final kind = ProblemKind.values.byName(report['kind'] as String);
          final reply = await _ask(
            Uri.parse(_url).replace(
              queryParameters: {
                'id': report['id'] as String,
                'number': '${report['number']}',
              },
            ),
          );
          if (reply.status == 404) continue; // Deleted.
          if (reply.status != 200) throw HttpException('${reply.status}');
          if (reply.state == 'solved' || reply.state == 'closed') {
            answers.add(
              ReportAnswer(
                kind: kind,
                sentOn: sentOn,
                solved: reply.state == 'solved',
              ),
            );
          } else {
            keep.add(saved);
          }
        } on Object {
          keep.addAll(
            sent.sublist(i),
          ); // No internet or too busy: ask next time.
          break;
        }
      }
      await prefs.setStringList(_sentKey, keep);
      await prefs.setInt(_lastAskKey, now.millisecondsSinceEpoch);
      return answers;
    });
  }

  static Future<({int status, String? state})> _get(Uri url) async {
    final (status, body) = await _request('GET', url);
    return (
      status: status,
      state: status == 200
          ? (jsonDecode(body) as Map)['state'] as String?
          : null,
    );
  }

  static Future<({int status, int? number})> _post(
    Uri url,
    Map<String, dynamic> json,
  ) async {
    final (status, body) = await _request('POST', url, json);
    int? number;
    try {
      number = (jsonDecode(body) as Map)['number'] as int?;
    } on Object {
      number =
          null; // It arrived all the same; there is just no answer to wait for.
    }
    return (status: status, number: number);
  }

  static Future<(int, String)> _request(
    String method,
    Uri url, [
    Map<String, dynamic>? json,
  ]) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'learn-islam-app';
    try {
      return await () async {
        final request = await client.openUrl(method, url);
        if (json != null) {
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(json));
        }
        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();
        return (response.statusCode, body);
      }().timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }
}

/// The app's one report service. Tests replace it.
ReportService reportService = ReportService();
