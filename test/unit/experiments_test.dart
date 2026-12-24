import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/experiments/answer_store.dart';
import 'package:teaching_islam/features/experiments/experiment.dart';
import 'package:teaching_islam/features/experiments/experiments_screen.dart';
import 'package:teaching_islam/features/experiments/previews.dart';
import 'package:teaching_islam/features/feedback/moments.dart';
import 'package:teaching_islam/features/report/feedback_answer.dart';
import 'package:teaching_islam/features/report/report_service.dart';

import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('experiments.json follows docs/EXPERIMENTS.md', () async {
    final id = RegExp(r'^[a-z0-9-]{1,40}$');
    final experiments = await loadExperiments();
    expect({for (final e in experiments) e.id}.length, experiments.length);
    for (final e in experiments) {
      expect(e.id, matches(id));
      expect(e.version, greaterThan(0));
      expect(e.variants.length, inInclusiveRange(2, 30), reason: e.id);
      expect({for (final v in e.variants) v.id}.length, e.variants.length);
      for (final v in e.variants) {
        expect(v.id, matches(id));
        if (v.image != null) expect(File(v.image!).existsSync(), isTrue);
      }
      if (e.preview != null) expect(previews, contains(e.preview));
    }
  });

  test('the sound and vibration questions offer every option', () async {
    final experiments = {for (final e in await loadExperiments()) e.id: e};
    expect(
      [for (final v in experiments['reward-sounds']!.variants) (v.id, v.title)],
      [for (final s in SoundSet.values) (s.name, s.title)],
    );
    expect(
      [
        for (final v in experiments['reward-vibrations']!.variants)
          (v.id, v.title),
      ],
      [for (final s in VibrationStyle.values) (s.name, s.title)],
    );
  });

  test('answers can be copied as text', () async {
    final answers = {
      'reward-sounds': FeedbackAnswer(
        question: 'reward-sounds',
        answers: {'water': '5'},
        comment: 'Soft.',
      ),
    };
    expect(
      answersAsText(await loadExperiments(), answers),
      'Which sound feels like a reward? (1 = Not at all, 5 = Very much)\n'
      '- Water: 5\n'
      'Comment: Soft.',
    );
  });

  group('answers saved before they could be sent', () {
    late List<Map<String, dynamic>> arrived;
    setUp(() {
      arrived = [];
      reportService = ReportService(
        url: 'https://reports.example/',
        send: (_, r) async {
          arrived.add(r);
          return (status: 201, number: 1);
        },
      );
    });
    tearDown(() => reportService = ReportService());

    const old =
        '[{"experiment":"reward-sounds","version":1,"ratings":{"pen":4},'
        '"comment":""},{"experiment":"Broken one"},'
        '{"experiment":"reward-vibrations","version":1,"ratings":{},'
        '"comment":"Too long."}]';

    test('are sent once, without the ones that make no sense', () async {
      SharedPreferences.setMockInitialValues({'experiments.answers': old});
      await handOverOldAnswers();
      await handOverOldAnswers();
      expect(arrived, hasLength(2));
      expect(arrived.first['answers'], {'pen': '4'});
      expect(arrived.last['comment'], 'Too long.');
      expect(await reportService.savedFeedback(), hasLength(2));
    });

    test('never replace a newer answer', () async {
      SharedPreferences.setMockInitialValues({'experiments.answers': old});
      await reportService.sendFeedback(
        FeedbackAnswer(question: 'reward-sounds', answers: {'pen': '1'}),
      );
      await handOverOldAnswers();
      final saved = await reportService.savedFeedback();
      expect(saved['reward-sounds']!.answers, {'pen': '1'});
      expect(saved, contains('reward-vibrations'));
    });

    test('are dropped when damaged', () async {
      SharedPreferences.setMockInitialValues({'experiments.answers': '[{'});
      await handOverOldAnswers();
      expect(arrived, isEmpty);
    });
  });
}
