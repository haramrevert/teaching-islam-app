import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/reading/lesson_steps.dart';

Map<String, dynamic> text(int length) => {
  'type': 'text',
  'markdown': 'x' * length,
};

void main() {
  test('a short lesson is one step', () {
    expect(lessonSteps([text(200), text(200)]), [
      [0, 1],
    ]);
    expect(lessonSteps([]), isEmpty);
  });

  test('a step closes at a new text block once it is long enough', () {
    final steps = lessonSteps([
      text(500),
      text(300),
      {'type': 'arabic'},
      text(400),
      text(400),
    ]);
    expect(steps, [
      [0, 1, 2],
      [3, 4],
    ]);
  });

  test('an Arabic line or verse stays with the text before it', () {
    final steps = lessonSteps([
      text(800),
      {'type': 'arabic'},
      {'type': 'quran'},
      text(100),
    ]);
    expect(steps, [
      [0, 1, 2],
      [3],
    ]);
  });

  test('a comparison of the schools is a step of its own', () {
    final steps = lessonSteps([
      text(100),
      {'type': 'positions'},
      text(100),
    ]);
    expect(steps, [
      [0],
      [1],
      [2],
    ]);
  });
}
