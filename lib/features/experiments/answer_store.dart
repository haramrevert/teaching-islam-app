import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The longest comment.
const maxCommentLength = 500;

/// What one tester thinks of one experiment.
class ExperimentAnswer {
  const ExperimentAnswer({
    required this.experiment,
    required this.version,
    required this.ratings,
    required this.comment,
  });

  factory ExperimentAnswer.fromJson(Map<String, dynamic> j) => ExperimentAnswer(
    experiment: j['experiment'] as String,
    version: j['version'] as int,
    ratings: (j['ratings'] as Map<String, dynamic>).cast<String, int>(),
    comment: j['comment'] as String,
  );

  final String experiment;

  /// The version of the question that was answered; see [Experiment.version].
  final int version;

  /// Variant id to a rating from 1 to 5. Variants that were not rated are left out.
  final Map<String, int> ratings;
  final String comment;

  Map<String, dynamic> toJson() => {
    'experiment': experiment,
    'version': version,
    'ratings': ratings,
    'comment': comment,
  };
}

/// Keeps a tester's answers on the phone, one per experiment.
abstract final class AnswerStore {
  static const _key = 'experiments.answers';

  static Future<Map<String, ExperimentAnswer>> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final list = jsonDecode(p.getString(_key) ?? '[]') as List;
      return {
        for (final j in list.cast<Map<String, dynamic>>())
          j['experiment'] as String: ExperimentAnswer.fromJson(j),
      };
    } on Object {
      return {}; // Damaged: start again rather than fail.
    }
  }

  /// Saves [answer] in place of an earlier one to the same experiment. An empty answer
  /// removes it.
  static Future<void> save(ExperimentAnswer answer) async {
    final all = await load();
    if (answer.ratings.isEmpty && answer.comment.isEmpty) {
      all.remove(answer.experiment);
    } else {
      all[answer.experiment] = answer;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode([for (final a in all.values) a.toJson()]),
    );
  }
}
