import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/experiments/answer_store.dart';
import 'package:teaching_islam/features/experiments/experiment.dart';
import 'package:teaching_islam/features/experiments/experiments_screen.dart';
import 'package:teaching_islam/features/experiments/previews.dart';
import 'package:teaching_islam/features/feedback/moments.dart';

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

  test(
    'an answer is kept, replaced by a newer one, and can be copied',
    () async {
      ExperimentAnswer answer(int rating) => ExperimentAnswer(
        experiment: 'reward-sounds',
        version: 1,
        ratings: {'water': rating},
        comment: 'Soft.',
      );
      await AnswerStore.save(answer(2));
      await AnswerStore.save(answer(5));
      final saved = await AnswerStore.load();
      expect(saved.keys, ['reward-sounds']);
      expect(
        answersAsText(await loadExperiments(), saved),
        'Which sound feels like a reward? (1 = Not at all, 5 = Very much)\n'
        '- Water: 5\n'
        'Comment: Soft.',
      );
    },
  );

  test('damaged answers do not stop the page', () async {
    SharedPreferences.setMockInitialValues({'experiments.answers': '[{'});
    expect(await AnswerStore.load(), isEmpty);
  });
}
