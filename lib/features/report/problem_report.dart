import 'dart:math';

/// What kind of problem it is, in the learner's words. The [name] is sent, and the
/// receiver (server/problem-reports) turns it into a first guess at the severity.
enum ProblemKind {
  content('A quote, fact or translation is wrong'),
  broken('Something does not work'),
  lost('My progress is gone, or the app keeps closing'),
  unclear('Something is hard to understand'),
  other('Something else');

  const ProblemKind(this.label);

  final String label;
}

/// The longest text the form accepts. The receiver enforces the same limit.
const maxReportLength = 2000;

/// One report. It holds everything that is sent, and nothing about the learner:
/// no name, choices (tradition, madhab, ...), progress or device id.
class ProblemReport {
  const ProblemReport({
    required this.id,
    required this.kind,
    required this.text,
    required this.appVersion,
    this.system,
    this.lessonId,
  });

  /// Reads a report saved on the phone. Throws if it is not one.
  factory ProblemReport.fromJson(Map<String, dynamic> json) => ProblemReport(
    id: json['id'] as String,
    kind: ProblemKind.values.byName(json['kind'] as String),
    text: json['text'] as String,
    appVersion: json['app'] as String,
    system: json['system'] as String?,
    lessonId: json['lesson'] as String?,
  );

  /// Random, made anew for each report, so a report that arrives twice can be
  /// recognised. It says nothing about the phone.
  final String id;
  final ProblemKind kind;
  final String text;
  final String appVersion;

  /// The phone's system and its version, such as "Android 14".
  final String? system;
  final String? lessonId;

  static String newId() {
    final random = Random.secure();
    return [for (var i = 0; i < 16; i++) random.nextInt(16).toRadixString(16)]
        .join();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'text': text,
    'app': appVersion,
    'system': ?system,
    'lesson': ?lessonId,
  };
}
