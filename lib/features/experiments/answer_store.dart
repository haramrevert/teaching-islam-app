import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../report/feedback_answer.dart';
import '../report/report_service.dart';

const _key = 'experiments.answers';

/// Before answers could be sent, a few test versions kept them on the phone under their
/// own key. This sends those once, unless the same question was answered again since.
/// Can go once no phone has such a version any more.
Future<void> handOverOldAnswers() async {
  final p = await SharedPreferences.getInstance();
  final old = p.getString(_key);
  if (old == null) return;
  final newer = await reportService.savedFeedback();
  for (final answer in _read(old)) {
    if (!newer.containsKey(answer.question)) {
      await reportService.sendFeedback(answer);
    }
  }
  await p.remove(_key);
}

/// The answers in [saved]; one that can't be read is left out.
List<FeedbackAnswer> _read(String saved) {
  final result = <FeedbackAnswer>[];
  try {
    for (final j in jsonDecode(saved) as List) {
      try {
        final answer = j as Map<String, dynamic>;
        result.add(
          FeedbackAnswer(
            question: answer['experiment'] as String,
            version: answer['version'] as int,
            answers: {
              for (final MapEntry(:key, :value)
                  in (answer['ratings'] as Map<String, dynamic>).entries)
                key: '$value',
            },
            comment: answer['comment'] as String,
          ),
        );
      } on Object {
        continue;
      }
    }
  } on Object {
    return result;
  }
  return result;
}
