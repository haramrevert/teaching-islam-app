import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/notes/lesson_note.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'a note is kept per lesson, trimmed, and an empty one is removed',
    () async {
      await LessonNotes.write('a', '  ask about tayammum  ');
      await LessonNotes.write('b', 'other');
      expect(await LessonNotes.read('a'), 'ask about tayammum');
      expect(await LessonNotes.read('b'), 'other');
      expect(await LessonNotes.read('c'), '');

      await LessonNotes.write('a', '   ');
      expect(await LessonNotes.read('a'), '');
      final p = await SharedPreferences.getInstance();
      expect(p.getKeys(), {'notes.lesson.b'});
    },
  );

  test('a very long note is cut at the limit', () async {
    await LessonNotes.write('a', 'x' * (LessonNotes.maxLength + 50));
    expect((await LessonNotes.read('a')).length, LessonNotes.maxLength);
  });
}
