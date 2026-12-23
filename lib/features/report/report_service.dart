import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Sends one report and returns the HTTP status. Throws without internet.
typedef ReportSender = Future<int> Function(Uri url, ProblemReport report);

/// Saves reports on the phone first and then sends them, so none is lost when there
/// is no internet or the app closes.
class ReportService {
  ReportService({this._url = _reportUrl, this._send = _post});

  static const _key = 'reports.waiting';
  static const _maxWaiting = 20;
  static const _channel = MethodChannel('org.teachingislam/updates');

  final String _url;
  final ReportSender _send;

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
      await _sendWaiting(await SharedPreferences.getInstance());
    });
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
      final int status;
      try {
        status = await _send(Uri.parse(_url), report);
      } on Object {
        break; // No internet: the rest would fail too.
      }
      if (status >= 200 && status < 300) {
        results[report.id] = SendResult.sent;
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

  static Future<int> _post(Uri url, ProblemReport report) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'learn-islam-app';
    try {
      return await () async {
        final request = await client.postUrl(url);
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(report.toJson()));
        final response = await request.close();
        await response.drain<void>();
        return response.statusCode;
      }().timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }
}

/// The app's one report service. Tests replace it.
ReportService reportService = ReportService();
