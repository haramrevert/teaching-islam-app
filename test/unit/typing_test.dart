import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/typing/typed_text.dart';

Question typing(String id) => Question.fromJson('arabic.script.1', {
  'id': id,
  'kind': 'type',
  'prompt': 'Type bayna.',
  'answer': 'بين',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('typed text', () {
    test('vowel signs do not count unless the question is about them', () {
      expect(typedRight('بَيْنَ', 'بين'), isTrue);
      expect(typedRight('بين', 'بَيْنَ'), isTrue);
      expect(typedRight('بين', 'بَيْنَ', vowels: true), isFalse);
      expect(typedRight('بَيْنَ', 'بَيْنَ', vowels: true), isTrue);
    });

    test('a doubling sign and its vowel can be typed in either order', () {
      const shaddaFirst = 'رَب\u0651\u0650';
      const vowelFirst = 'رَب\u0650\u0651';
      expect(typedRight(shaddaFirst, vowelFirst, vowels: true), isTrue);
    });

    test('other letters and missing letters are wrong', () {
      expect(typedRight('بن', 'بين'), isFalse);
      expect(typedRight('تين', 'بين'), isFalse);
      expect(typedRight('شي', 'شيء'), isFalse);
      expect(typedRight('قلهو', 'قل هو'), isFalse);
    });

    test('extra spaces and the codes of other keyboards are accepted', () {
      expect(typedRight(' قل  هو ', 'قل هو'), isTrue);
      expect(typedRight('ب\u06ccن', 'بين'), isTrue);
      expect(typedRight('\u06a9تاب', 'كتاب'), isTrue);
      expect(typedRight('\ufefb', 'لا'), isTrue);
    });
  });

  group('skills', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('each level asks for five more right answers than the last', () {
      expect(const SkillLevel(0).level, 0);
      expect(const SkillLevel(0).started, isFalse);
      expect(const SkillLevel(4).level, 0);
      expect(const SkillLevel(5).level, 1);
      expect(const SkillLevel(14).level, 1);
      expect(const SkillLevel(15).level, 2);
      expect(const SkillLevel(10).progress, 0.5);
      expect(const SkillLevel(10).toNext, 5);
    });

    test('the same question counts once, and wrong answers do not', () async {
      final skills = SkillStore();
      await skills.record(typing('a'), right: true);
      await skills.record(typing('a'), right: true);
      await skills.record(typing('b'), right: false);
      expect(skills.levelOf(Skill.writing).right, 1);
      expect(skills.levelOf(Skill.reading).started, isFalse);
    });

    test('a postponed question waits until it is answered', () async {
      final skills = SkillStore();
      final q = typing('a');
      await skills.postpone(q);
      expect(skills.hides(q), isTrue);
      expect(skills.leavesOut(q), isFalse);
      await skills.record(q, right: false);
      expect(skills.postponed, isEmpty);
      expect(skills.hides(q), isFalse);
    });

    test('switching typing off keeps what was earned', () async {
      final skills = SkillStore();
      await skills.record(typing('a'), right: true);
      await skills.setOff(QuestionKind.type, off: true);
      expect(skills.leavesOut(typing('b')), isTrue);
      expect(skills.levelOf(Skill.writing).right, 1);
    });

    test('everything is still there after a restart', () async {
      final before = SkillStore();
      await before.record(typing('a'), right: true);
      await before.postpone(typing('b'));
      await before.setOff(QuestionKind.type, off: true);
      await before.setPhoneKeyboard(true);
      final after = SkillStore();
      await after.load();
      expect(after.levelOf(Skill.writing).right, 1);
      expect(after.postponed, [typing('b').id]);
      expect(after.isOff(QuestionKind.type), isTrue);
      expect(after.phoneKeyboard, isTrue);
    });

    test('a damaged store starts empty instead of stopping the app', () async {
      SharedPreferences.setMockInitialValues({
        'skills.v1': jsonEncode({'right': 3}),
      });
      final skills = SkillStore();
      await skills.load();
      expect(skills.levelOf(Skill.reading).right, 0);
      expect(skills.postponed, isEmpty);
    });
  });
}
