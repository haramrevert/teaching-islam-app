/// The longest comment on an experiment. The receiver enforces the same limit.
const maxFeedbackComment = 500;

/// One learner's answer to one question about something experimental, such as which
/// sounds feel like a reward. Sent like a problem report (docs/REPORTS.md) but kept apart.
class FeedbackAnswer {
  FeedbackAnswer({
    required this.question,
    required this.answers,
    this.version = 1,
    String comment = '',
  }) : comment = comment.trim() {
    final names = [question, ...answers.keys, ...answers.values];
    if (!names.every(_name.hasMatch)) {
      throw ArgumentError.value(names, 'question and answers', 'not names');
    }
    if (answers.length > maxAnswers || version < 1 || version > 999) {
      throw ArgumentError('Too many answers, or a version outside 1 to 999');
    }
    if (this.comment.length > maxFeedbackComment) {
      throw ArgumentError('The comment is too long');
    }
    if (answers.isEmpty && this.comment.isEmpty) {
      throw ArgumentError('Nothing was answered');
    }
  }

  /// Reads an answer saved on the phone. Throws if it is not one.
  factory FeedbackAnswer.fromJson(Map<String, dynamic> json) => FeedbackAnswer(
    question: json['question'] as String,
    version: json['version'] as int,
    answers: (json['answers'] as Map).cast<String, String>(),
    comment: json['comment'] as String? ?? '',
  );

  static const maxAnswers = 30;
  static final _name = RegExp(r'^[a-z0-9-]{1,40}$');

  /// Which question, such as "reward-sounds".
  final String question;

  /// Goes up when the choices of a question change, so old answers are not mixed in.
  final int version;

  /// What was chosen, such as {"water": "4", "vibration": "soft-tap"}.
  final Map<String, String> answers;
  final String comment;

  Map<String, dynamic> toJson() => {
    'question': question,
    'version': version,
    'answers': answers,
    if (comment.isNotEmpty) 'comment': comment,
  };
}
