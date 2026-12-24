import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/source_skills/source_skills.dart';
import 'package:teaching_islam/models/content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = ContentRepository();
  final grids = GridBank();
  final bank = QuestionBank(content);
  late final List<String> everyLesson;

  setUpAll(() async {
    await content.load();
    await grids.load();
    await bank.load();
    everyLesson = [
      for (final s in content.sections)
        for (final m in s.modules)
          for (final id in m.lessonIds)
            if (!content.lessonNow(id).isPlaceholder) id,
    ];
  });

  SourceSkills after(Iterable<String> lessons, [int seed = 1]) => SourceSkills(
    content: content,
    grids: grids,
    chains: bank.chains,
    finished: lessons,
    random: Random(seed),
  );

  /// Many rounds, so that every kind of question comes up.
  Iterable<Question> many(SourceSkill skill) sync* {
    for (var seed = 0; seed < 60; seed++) {
      yield* after(everyLesson, seed).round(skill);
    }
  }

  String right(Question q) => q.options[q.answers.single];

  test('nothing to practise before the first lessons', () {
    for (final skill in SourceSkill.values) {
      expect(after(const []).round(skill), isEmpty);
    }
  });

  test('every round is long enough, and every question can be answered', () {
    for (final skill in SourceSkill.values) {
      final round = after(everyLesson).round(skill);
      expect(round.length, inInclusiveRange(5, roundLength), reason: '$skill');
      expect(neededIn(round.length), lessThan(round.length));
      for (final q in many(skill)) {
        expect(q.answers, isNotEmpty, reason: q.id);
        expect(q.options.toSet().length, q.options.length, reason: q.id);
        expect(q.answers.length, lessThan(q.options.length), reason: q.id);
      }
    }
  });

  test('a book recorded twice is never offered twice', () {
    // Two lessons can each bring their own record of the same book, in another edition.
    for (var seed = 0; seed < 60; seed++) {
      for (final q in after(
        everyLesson,
        seed,
      ).round(SourceSkill.readReference)) {
        expect(q.options.toSet().length, q.options.length, reason: q.id);
      }
    }
  });

  test('schools: the answers are what the table says', () {
    for (final q in many(SourceSkill.compareSchools)) {
      final [_, _, lesson, label, asked] = q.id.split(':');
      final grid = [
        for (var i = 0; i < content.lessonNow(lesson).blocks.length; i++)
          ?grids.before(lesson, i),
      ].firstWhere((g) => g.rows.any((r) => r.label == label));
      final row = grid.rows.firstWhere((r) => r.label == label);
      for (final (i, option) in q.options.indexed) {
        final school = grid.schools.firstWhere((s) => schoolNames[s] == option);
        final verdict = row.cells[school]!.verdict;
        expect(q.answers.contains(i), verdict == asked, reason: q.id);
        // A silent manual is never offered, "under conditions" never as a wrong yes or no.
        expect(verdict, isNot('none'));
        if (asked != 'if') expect(verdict, isNot('if'));
      }
    }
  });

  test('books: one right answer, and the question does not give it away', () {
    final byName = {
      for (final b in content.books.values) '${b.title}, by ${b.author}': b,
    };
    for (final q in many(SourceSkill.readReference)) {
      if (q.id.startsWith('s:school')) {
        final school = SourceSkills.lawSchool(byName[right(q)]!);
        expect(q.prompt, contains(school!));
        expect(right(q), isNot(contains(school)));
        for (final o in q.options.where((o) => o != right(q))) {
          expect(SourceSkills.lawSchool(byName[o]!), isNot(school));
        }
      } else {
        final written = content.books.values.where(
          (b) => q.prompt == 'Who wrote ${b.title}?',
        );
        // Two scholars can have written books with the same title, and one scholar can be
        // spelled in two ways.
        final years = {for (final b in written) b.died};
        final fitting = q.options.where(
          (o) => content.books.values.any(
            (b) => b.author == o && years.contains(b.died),
          ),
        );
        expect(fitting, [right(q)], reason: q.prompt);
        expect(
          q.options.toSet().intersection({for (final b in written) b.author}),
          {right(q)},
          reason: q.prompt,
        );
      }
    }
  });

  test('dates: the first is the first, and a gap is more than a lifetime', () {
    int died(String author) =>
        content.books.values.firstWhere((b) => b.author == author).died!;
    for (final q in many(SourceSkill.followDates)) {
      if (q.id.startsWith('s:first')) {
        for (final o in q.options.where((o) => o != right(q))) {
          expect(died(o) - died(right(q)), greaterThanOrEqualTo(60));
        }
      } else {
        final [_, _, early, late] = q.id.split(':');
        final gap = content.books[late]!.died! - content.books[early]!.died!;
        expect(right(q).startsWith('No'), gap >= 150, reason: q.id);
        expect(gap <= 30 || gap >= 150, isTrue, reason: q.id);
      }
    }
  });

  test('chains: every answer rests on a quote that is still in the lesson', () {
    final raw = jsonDecode(
      File('assets/content/chains.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final written = (raw['questions'] as List).cast<Map<String, dynamic>>();
    expect({for (final q in written) q['id']}.length, written.length);
    for (final (i, q) in written.indexed) {
      final loaded = bank.chains[i];
      // The right answer is written first, and moved by the app.
      expect(right(loaded), (q['options'] as List).first);
      final quote = loaded.ref!.citationIn(content.lessonNow(loaded.lessonId))!;
      expect(
        quote['quoteTranslation'],
        contains((q['ref'] as Map)['find']),
        reason: loaded.id,
      );
    }
  });

  test('a school is only read from a record that names one plainly', () {
    Book book(String? school) =>
        Book(id: 'x', title: 'X', author: 'Y', school: school);
    expect(SourceSkills.lawSchool(book("Shafi'i, Ash'ari")), "Shafi'i");
    expect(SourceSkills.lawSchool(book("Ja'fari")), 'Twelver');
    expect(SourceSkills.lawSchool(book("Mu'tazili (Hanafi)")), isNull);
    expect(SourceSkills.lawSchool(book('Sunni')), isNull);
    expect(SourceSkills.lawSchool(book(null)), isNull);
  });

  test('books whose record says more than a name are left out', () {
    bool plain(String author) =>
        SourceSkills.plainAuthor(Book(id: 'x', title: 'X', author: author));
    for (final id in [
      'al-fiqh-al-akbar',
      'ikhtiyar-marifat-al-rijal',
      'sirat-ibn-hisham',
      'al-nukat-al-itiqadiyya',
      'al-mudawwana',
      'nahj-al-balagha',
    ]) {
      expect(plain(content.books[id]!.author), isFalse, reason: id);
    }
    expect(plain('Ibn Rushd (the grandfather)'), isTrue);
    expect(plain("al-Zayla'i, Jamal al-Din"), isTrue);
    expect(plain('Ibn Qudama'), isTrue);
  });

  test('no question or answer uses a note about a writer as a name', () {
    final notes = [
      for (final b in content.books.values)
        if (!SourceSkills.plainAuthor(b)) b.author,
    ];
    expect(notes, isNotEmpty);
    for (final skill in [SourceSkill.readReference, SourceSkill.followDates]) {
      for (final q in many(skill)) {
        final shown = [q.prompt, ...q.options, q.explain ?? ''].join('\n');
        for (final note in notes) {
          expect(shown, isNot(contains(note)), reason: q.id);
        }
      }
    }
  });
}
