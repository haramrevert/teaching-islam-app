import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/checks.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:material_ui/material_ui.dart' show Colors;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TreeTopic topic(
    String id, {
    List<String> after = const [],
    bool written = true,
  }) => TreeTopic(id: id, title: id, requires: after, written: written);
  final tree = TreeDef(
    id: 't',
    title: 'T',
    color: Colors.teal,
    branches: [
      TreeBranch(
        id: 'one',
        title: 'One',
        topics: [
          topic('a'),
          topic('b', after: ['a'], written: false),
          topic('c', after: ['b', 'elsewhere']),
          topic('d', after: ['a', 'c']),
        ],
      ),
    ],
  );

  test('a topic that is not written yet does not stand in the way', () {
    expect(tree.before('c'), {'a'});
    expect(tree.before('a'), isEmpty);
  });

  test('a skip test covers every missing topic, earliest first', () {
    expect(tree.missingFor('d', (_) => false), ['a', 'c']);
    expect(tree.missingFor('d', (id) => id == 'a'), ['c']);
    expect(tree.missingFor('d', (_) => true), isEmpty);
  });

  test('the pass mark is 80%, rounded up', () {
    expect(neededToPass(8), 7);
    expect(neededToPass(12), 10);
    expect(neededToPass(5), 4);
    expect(neededToPass(3), 3);
  });

  group('with the real lessons', () {
    late ContentRepository content;
    late QuestionBank bank;
    late SkillTrees trees;
    setUpAll(() async {
      content = ContentRepository();
      await content.load();
      bank = QuestionBank(content);
      await bank.load();
      trees = await SkillTrees.load(content);
    });

    test('every lesson is in exactly one tree, and nothing is unreachable', () {
      final ids = [
        for (final t in trees.all)
          for (final b in t.branches)
            for (final x in b.topics) x.id,
      ];
      expect(ids.toSet().length, ids.length);
      expect(ids.toSet(), {
        for (final s in content.sections)
          for (final m in s.modules) ...m.lessonIds,
      });
      for (final t in trees.all) {
        final keys = [for (final b in t.branches) b.id];
        expect(keys.toSet().length, keys.length, reason: t.id);
        final met = <String>{};
        for (var i = 0; i < t.written.length; i++) {
          met.addAll([
            for (final x in t.written)
              if (t.before(x.id).every(met.contains)) x.id,
          ]);
        }
        expect(met.length, t.written.length, reason: '${t.id} has a dead end');
      }
    });

    test('links to other subjects point at written lessons and never lock', () {
      var links = 0;
      for (final t in trees.all) {
        for (final x in t.written) {
          links += x.links.length;
          for (final id in x.links) {
            expect(
              t.topic(id),
              isNull,
              reason: '${x.id} links inside its subject',
            );
            expect(content.lessonNow(id).isPlaceholder, isFalse, reason: id);
            expect(t.missingFor(x.id, (_) => false), isNot(contains(id)));
          }
        }
      }
      expect(links, greaterThan(20));
    });

    test('each check has different, answerable questions about its lesson', () {
      final checks = CheckBuilder(content, bank, random: Random(1));
      for (final t in trees.all) {
        for (final x in t.written) {
          final length = checks.lengthFor(x.id);
          final questions = checks.forTopic(x.id);
          expect(questions.length, length, reason: x.id);
          expect({for (final q in questions) q.id}.length, length);
          for (final q in questions) {
            expect(q.lessonId, x.id);
          }
        }
      }
    });

    test('a second try asks other questions where there are enough', () {
      final checks = CheckBuilder(content, bank, random: Random(1));
      final lesson = [
        for (final t in trees.all)
          for (final x in t.written)
            if (bank.questionsIfAny(x.id).length >= 2 * checkLength) x.id,
      ].first;
      final first = {for (final q in checks.forTopic(lesson)) q.id};
      final second = {for (final q in checks.forTopic(lesson)) q.id};
      expect(first.intersection(second), isEmpty);
    });

    // Two questions about one word count once, as the check never asks both.
    test('a second try has new questions where a lesson has more', () {
      final checks = CheckBuilder(content, bank, random: Random(2));
      for (final t in trees.all) {
        for (final x in t.written) {
          final spare = checks.differentQuestions(x.id) - checkLength;
          if (spare <= 0) continue;
          final first = {for (final q in checks.forTopic(x.id)) q.id};
          final again = {for (final q in checks.forTopic(x.id)) q.id};
          expect(
            again.difference(first).length,
            greaterThanOrEqualTo(min(2, spare)),
            reason: x.id,
          );
        }
      }
    });

    void expectNoWordTwice(List<Question> questions) {
      for (final (i, a) in questions.indexed) {
        for (final b in questions.skip(i + 1)) {
          expect(sameWord(a, b), isFalse, reason: '${a.id} and ${b.id}');
        }
      }
    }

    test('one question about a word does not give another away', () {
      Question word(String arabic, String latin) => Question(
        id: 't:x:$latin',
        lessonId: 'x',
        prompt: 'What does this word mean?',
        options: const ['a', 'b'],
        answers: const {0},
        phrase: {'arabic': arabic, 'transliteration': latin},
      );
      Question written(String prompt, [String answer = 'a']) => Question(
        id: 'q:x:$prompt',
        lessonId: 'x',
        prompt: prompt,
        options: [answer, 'other'],
        answers: const {0},
      );
      final walaya = word('ٱلْوَلَايَة', 'al-walāya');
      expect(sameWord(walaya, word('وَلاية', 'walāya')), isTrue);
      expect(
        sameWord(written('What does the term walaya mean?'), walaya),
        isTrue,
      );
      expect(sameWord(walaya, written('Which pillar?', 'Walaya')), isTrue);
      expect(sameWord(walaya, written('Who leads the prayer?')), isFalse);
      expect(
        sameWord(written('What is walaya?'), written('Who holds walaya?')),
        isFalse,
      );
    });

    test('no check asks about the same word twice', () {
      final checks = CheckBuilder(content, bank, random: Random(4));
      for (final t in trees.all) {
        for (final x in t.written) {
          for (var i = 0; i < 3; i++) {
            final questions = checks.forTopic(x.id);
            expect(questions.length, checks.lengthFor(x.id));
            expectNoWordTwice(questions);
          }
        }
      }
    });

    test('no chapter test asks about the same word twice', () {
      final checks = CheckBuilder(content, bank, random: Random(3));
      final everything = {
        for (final t in trees.all)
          for (final x in t.written) x.id,
      };
      for (final t in trees.all) {
        for (final b in t.branches) {
          for (final passed in [<String>{}, everything]) {
            final questions = checks.forBranch(b, passed: passed);
            expect(questions.length, lessThanOrEqualTo(branchTestLength));
            if (passed.isNotEmpty) {
              expect(questions.length, branchTestLength, reason: b.title);
            }
            expectNoWordTwice(questions);
          }
        }
      }
    });

    test('word questions never offer two meanings that say the same', () {
      for (final t in trees.all) {
        for (final x in t.written) {
          for (final q in wordQuestions(content, x.id)) {
            expect(q.options.toSet().length, 4, reason: q.id);
            expect(
              q.options[q.answers.single],
              q.phrase!['translation'],
              reason: q.id,
            );
          }
        }
      }
      // "a report" must not be a wrong answer for a word that also means a report.
      final reports = [
        for (final t in trees.all)
          for (final x in t.written)
            for (final q in wordQuestions(content, x.id))
              if (q.options[q.answers.single].contains('report')) q,
      ];
      expect(reports, isNotEmpty);
      for (final q in reports) {
        expect(q.options.where((o) => o.contains('report')).length, 1);
      }
    });

    test('a branch test mixes the branch with older topics', () {
      final checks = CheckBuilder(content, bank, random: Random(2));
      final branch = trees.byId('foundations')!.branches.first;
      final own = {for (final t in branch.written) t.id};
      final alone = checks.forBranch(branch, passed: own);
      expect({for (final q in alone) q.lessonId}.difference(own), isEmpty);
      final mixed = checks.forBranch(
        branch,
        passed: {...own, 'fiqh.purity.1', 'fiqh.prayer.1', 'hafiz:112'},
      );
      expect(mixed.length, branchTestLength);
      expect(mixed.where((q) => !own.contains(q.lessonId)).length, 4);
    });

    test('a skip test asks about every topic it lets you skip', () {
      final checks = CheckBuilder(content, bank, random: Random(3));
      final ids = [
        for (final t in trees.byId('aqeedah')!.branches.first.written) t.id,
      ];
      for (var n = 1; n <= ids.length; n++) {
        final some = ids.take(n).toList();
        expect({
          for (final q in checks.forSkip(some)) q.lessonId,
        }, some.toSet());
      }
    });
  });
}
