import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/backup/progress_file.dart';

void main() {
  final phoneA = <String, Object>{
    'profile.v1': ['muslim=yes', 'knowledge=new', 'done=a.1,b.2'],
    'review.v1': '{"cards":{"q1":{},"q2":{}}}',
    'saved.items': '[{"kind":"lesson","id":"a.1","at":1}]',
    'notes.lesson.a.1': 'ask about wudu',
    'reading.arabicScale': 1.3,
    'reading.lessonSteps': true,
    'game.xp': 120,
    'icons.branchTests': ['quran'],
    'memorize.v1': '{}',
    'updates.lastCheck': 'yesterday',
    'leagues.v1': '{"secret":"only this phone"}',
    'tajweed.answers': '{}',
    'people.known': ['malik'],
    'reports.waiting': ['a report this phone still has to send'],
    'reports.sent': ['1'],
    'later.feature': 1,
  };

  test(
    'everything but device-only values goes into the file and comes back',
    () async {
      SharedPreferences.setMockInitialValues(phoneA);
      final text = (await ProgressFile.fromPhone()).encode();
      expect(text, isNot(contains('lastCheck')));
      expect(text, isNot(contains('still has to send')));
      expect(text, isNot(contains('only this phone')));

      // A new phone with its own, different state.
      SharedPreferences.setMockInitialValues({
        'profile.v1': ['muslim=no'],
        'notes.lesson.z.9': 'only on the new phone',
        'updates.lastCheck': 'today',
        'reports.waiting': ['written on the new phone'],
      });
      await ProgressFile.decode(text).restore();
      final p = await SharedPreferences.getInstance();
      expect(p.getStringList('profile.v1'), phoneA['profile.v1']);
      expect(p.getDouble('reading.arabicScale'), 1.3);
      expect(p.getBool('reading.lessonSteps'), isTrue);
      expect(p.getInt('game.xp'), 120);
      expect(
        p.getString('notes.lesson.z.9'),
        isNull,
        reason: 'replaced, not merged',
      );
      expect(
        p.getString('updates.lastCheck'),
        'today',
        reason: 'kept on the phone',
      );
      expect(p.getStringList('reports.waiting'), ['written on the new phone']);
    },
  );

  test('the description names what is inside, in plain words', () async {
    SharedPreferences.setMockInitialValues(phoneA);
    final lines = (await ProgressFile.fromPhone()).describe();
    expect(lines, contains('Lessons marked as done: 2'));
    expect(
      lines,
      contains('Review questions and how well you remember them: 2'),
    );
    expect(lines, contains('Saved lessons and words: 1'));
    expect(lines, contains('Your notes: 1'));
    expect(lines.any((l) => l.contains('whether you are Muslim')), isTrue);
    expect(lines, contains('Points, levels and the topics you passed'));
    expect(lines, contains('App icons you earned'));
    expect(lines, contains('The verses you memorized'));
    expect(lines, contains('Your practice in reciting aloud'));
    expect(lines, contains('The scholars and people you know'));
    expect(
      lines,
      contains('Problems you reported and your answers about new options'),
    );
    expect(lines, contains('Other progress: 1 items'));
  });

  test('a wrong, newer or damaged file is refused before anything changes', () {
    for (final (text, message) in [
      ('hello', 'not a progress file'),
      ('{"format":"something-else"}', 'not a progress file'),
      ('{"format":"learn-islam-progress","version":99}', 'newer version'),
      (
        '{"format":"learn-islam-progress","version":1,"savedAt":"2026-12-23T00:00:00Z",'
            '"values":{"a":{"type":"int","value":"x"}}}',
        'damaged',
      ),
      (
        '{"format":"learn-islam-progress","version":1,"savedAt":"2026-12-23T00:00:00Z",'
            '"values":{"a":{"type":"strings","value":[1,2]}}}',
        'damaged',
      ),
    ]) {
      expect(
        () => ProgressFile.decode(text),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(message),
          ),
        ),
        reason: text,
      );
    }
  });
}
