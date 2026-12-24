import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/practice/question.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = ContentRepository();
  final bank = QuestionBank(content);
  setUpAll(() async {
    await content.load();
    await bank.load();
  });

  Set<String> phrasesOf(Iterable<String> lessons) => {
    for (final id in lessons)
      for (final b in content.lessonNow(id).blocks)
        if (b['type'] == 'arabic')
          (b['phrase'] as Map<String, dynamic>)['translation'] as String,
  };

  Set<String> before(String id) => {
    for (final p in content.prerequisitesOf(id)) ...{p, ...before(p)},
  };

  test('wrong options in the basics are basics, or were read before', () {
    final basics = phrasesOf(
      content.section('foundations').modules.expand((m) => m.lessonIds),
    );
    var seen = 0;
    for (final m in content.section('foundations').modules) {
      for (final id in m.lessonIds) {
        final known = {...basics, ...phrasesOf(before(id))};
        for (final q in bank.forLesson(id)) {
          if (!q.id.startsWith('p:')) continue;
          seen++;
          expect(known, containsAll(q.options), reason: q.id);
        }
      }
    }
    expect(seen, greaterThan(10));
  });

  test('phrase questions have different options and one right answer', () {
    var seen = 0;
    for (final s in content.sections) {
      for (final id in s.modules.expand((m) => m.lessonIds)) {
        for (final q in bank.forLesson(id)) {
          if (!q.id.startsWith('p:')) continue;
          seen++;
          expect(q.options, hasLength(4), reason: q.id);
          expect(q.options.toSet(), hasLength(4), reason: q.id);
          final right = q.options[q.answers.single];
          expect(right, q.phrase!['translation']);
          // Its length alone does not give the answer away.
          expect(
            q.options.where((o) => QuestionBank.similarLength(right, o)),
            hasLength(greaterThan(1)),
            reason: q.id,
          );
        }
      }
    }
    expect(seen, greaterThan(50));
  });

  test('a lesson leads only to lessons that are written', () {
    for (final s in content.sections) {
      for (final id in s.modules.expand((m) => m.lessonIds)) {
        for (final next in content.leadsTo(id)) {
          expect(content.lessonNow(next).isPlaceholder, isFalse, reason: next);
        }
      }
    }
  });
}
