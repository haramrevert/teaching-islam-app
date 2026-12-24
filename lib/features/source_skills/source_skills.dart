import 'dart:math';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../grid/rulings_grid.dart';
import '../practice/question.dart';

/// Things a learner can do with a source, apart from remembering what a lesson said.
enum SourceSkill {
  compareSchools(
    'Compare schools',
    'Which schools say the same, and which differ?',
    'when you finish a lesson with a table of schools',
  ),
  readReference(
    'Find the right book',
    'Who wrote it, and which book speaks for which school?',
    'when you finish lessons that quote more books',
  ),
  followDates(
    'Check the dates',
    'Who lived first, and could one have heard the other?',
    'when you finish lessons that quote more books',
  ),
  judgeChain(
    'Judge a chain',
    'Is a link missing, and what do the critics\' words mean?',
    'when you finish the lessons on grading hadith and judging narrators',
  );

  const SourceSkill(this.title, this.description, this.opens);

  final String title;
  final String description;

  /// Said while there are too few questions, after "Opens".
  final String opens;
}

/// Questions in one round, and the fewest that make a round.
const roundLength = 8;
const _shortestRound = 5;

/// Right answers needed for a round of [length] questions: three out of four.
int neededIn(int length) => (length * 0.75).ceil();

/// Makes exercises from the lessons a learner finished. Everything asked comes from the
/// tables of rulings and the book records, so there is no second text that can go wrong:
/// a new lesson, table or book brings new questions by itself.
class SourceSkills {
  SourceSkills({
    required this.content,
    required this.grids,
    this.chains = const [],
    required Iterable<String> finished,
    Random? random,
  }) : _random = random ?? Random() {
    for (final id in finished.where(content.hasLesson)) {
      final lesson = content.lessonNow(id);
      _collect(lesson.blocks, id);
      _finished.add(lesson);
    }
  }

  final ContentRepository content;
  final GridBank grids;

  /// The written exercises in judging a chain (`assets/content/chains.json`).
  final List<Question> chains;
  final Random _random;
  final List<Lesson> _finished = [];

  /// The books quoted in the finished lessons, each with the first lesson that quotes it.
  final Map<Book, String> _books = {};

  void _collect(Object? node, String lessonId) {
    if (node is List) {
      for (final n in node) {
        _collect(n, lessonId);
      }
    } else if (node is Map) {
      if (content.books[node['book']] case final book? when plainAuthor(book)) {
        _books.putIfAbsent(book, () => lessonId);
      }
      for (final n in node.values) {
        _collect(n, lessonId);
      }
    }
  }

  /// Whether a book's record gives one writer and nothing else. Many say more, such as
  /// "attributed to Abu Hanifa" or "Ibn Hisham, from Ibn Ishaq (d. 151 AH)". Asked as a name,
  /// that would state as a fact what is disputed, or give one man the other's year of death.
  static bool plainAuthor(Book book) => !_note.hasMatch(book.author);

  static final _note = RegExp(
    r'\d|\b(attributed|abridged|from|on|with|by|and|ed|eds|editor|compiler|collected|'
    r'transmitted|printed|passed)\b',
    caseSensitive: false,
  );

  /// A round of questions for [skill], or an empty list when there are too few for one.
  List<Question> round(SourceSkill skill) {
    final all = switch (skill) {
      SourceSkill.compareSchools => _compareSchools(),
      SourceSkill.readReference => _readReference(),
      SourceSkill.followDates => _followDates(),
      SourceSkill.judgeChain => [
        for (final q in chains)
          if (_finished.any((l) => l.id == q.lessonId)) q,
      ],
    }..shuffle(_random);
    if (all.length < _shortestRound) return const [];
    return all.take(roundLength).toList();
  }

  T _any<T>(List<T> list) => list[_random.nextInt(list.length)];

  Question _question({
    required String id,
    required String lessonId,
    required String prompt,
    required String right,
    required Iterable<String> wrong,
    required String explain,
  }) {
    final options = [right, ...wrong]..shuffle(_random);
    return Question(
      id: 's:$id',
      lessonId: lessonId,
      prompt: prompt,
      options: options,
      answers: {options.indexOf(right)},
      explain: explain,
    );
  }

  /// One question for each row of a table where the quoted manuals differ.
  List<Question> _compareSchools() => [
    for (final lesson in _finished)
      for (var i = 0; i < lesson.blocks.length; i++)
        if (grids.before(lesson.id, i) case final grid?)
          for (final row in grid.rows) ?_rowQuestion(grid, row),
  ];

  Question? _rowQuestion(RulingsGrid grid, GridRow row) {
    String verdict(String school) => row.cells[school]?.verdict ?? 'none';
    // A manual that is silent on something is no answer either way.
    final speaking = [
      for (final s in grid.schools)
        if (verdict(s) != 'none') s,
    ];
    final asked = [
      for (final v in ['yes', 'no'])
        if (speaking.any((s) => verdict(s) == v) &&
            speaking.any((s) => verdict(s) != v && verdict(s) != 'if'))
          v,
      // "Under conditions" can only be asked where the table words it as an answer.
      if (grid.label('if').contains('under conditions') &&
          speaking.any((s) => verdict(s) == 'if') &&
          speaking.any((s) => verdict(s) != 'if'))
        'if',
    ];
    if (asked.isEmpty) return null;
    final ask = _any(asked);
    // Someone could call "under conditions" a yes, so it is not offered as a wrong answer.
    final offered = [
      for (final s in speaking)
        if (ask == 'if' || verdict(s) != 'if') s,
    ];
    String name(String s) => schoolNames[s] ?? s;
    return Question(
      id: 's:compare:${grid.lessonId}:${row.label}:$ask',
      lessonId: grid.lessonId,
      prompt:
          '${row.label}\n\nWhose manual, as quoted in the lesson, says: '
          '"${grid.label(ask)}"?',
      options: [for (final s in offered) name(s)],
      answers: {
        for (final (i, s) in offered.indexed)
          if (verdict(s) == ask) i,
      },
      multiple: true,
      explain: [
        for (final s in grid.schools)
          [
            '${name(s)}: ${grid.label(verdict(s))}.',
            ?row.cells[s]?.note,
          ].join(' '),
      ].join('\n'),
    );
  }

  /// Which book speaks for a school, and who wrote a book.
  List<Question> _readReference() {
    final out = <Question>[];
    final books = _books.keys.toList();
    String name(Book b) => '${b.title}, by ${b.author}';
    for (final MapEntry(key: book, value: lesson) in _books.entries) {
      final school = lawSchool(book);
      // The same book can have a record for each edition. By its name, it is offered once.
      final others = [
        ...{
          for (final b in books)
            if (lawSchool(b) != null && lawSchool(b) != school) name(b): b,
        }.values,
      ]..shuffle(_random);
      if (school != null && !_names(book, school) && others.length >= 3) {
        out.add(
          _question(
            id: 'school:${book.id}',
            lessonId: lesson,
            prompt:
                'You want to read ${school.startsWith(RegExp('[AI]')) ? 'an' : 'a'} '
                '$school scholar in his own words. Which book do you open?',
            right: name(book),
            wrong: others.take(3).map(name),
            explain: [
              for (final b in [book, ...others.take(3)])
                '${b.title}: ${b.author}, ${lawSchool(b)}.',
            ].join('\n'),
          ),
        );
      }
      // Some books spell the same writer's name differently, so writers are told apart by
      // the year they died; without a year nobody can be sure, and they are not offered.
      // Two scholars can have written books with the same title. The other one would be a
      // right answer too, so he is not offered, even when a different book names him.
      final wroteIt = {
        for (final b in content.books.values)
          if (b.title == book.title) b.died,
      };
      final writers = [
        ...{
          for (final b in books)
            if (b.died != null && !wroteIt.contains(b.died)) b.died: b.author,
        }.values,
      ]..shuffle(_random);
      if (book.died != null &&
          !_names(book, book.author) &&
          writers.length >= 3) {
        out.add(
          _question(
            id: 'author:${book.id}',
            lessonId: lesson,
            prompt: 'Who wrote ${book.title}?',
            right: book.author,
            wrong: writers.take(3),
            explain: [
              '${book.author} wrote ${book.title}.',
              'He died in ${book.died} AH.',
              if (book.edition != null)
                'The lessons quote this edition: ${book.edition}.',
            ].join(' '),
          ),
        );
      }
    }
    return out;
  }

  /// Whether the title or the author's name already gives [answer] away.
  static bool _names(Book book, String answer) {
    final inTitle = book.title.toLowerCase();
    final inAuthor = book.author.toLowerCase();
    for (final word in answer.toLowerCase().split(' ')) {
      final bare = word.replaceFirst(RegExp('^al-'), '');
      if (bare.length < 4) continue;
      if (inTitle.contains(bare)) return true;
      if (answer != book.author && inAuthor.contains(bare)) return true;
    }
    return false;
  }

  /// The school of law a book's record names, or null when it names none or is not plain.
  static String? lawSchool(Book book) {
    final label = book.school;
    if (label == null || label.contains('(')) return null;
    return switch (label.split(',').first) {
      final s && ('Hanafi' || 'Maliki' || "Shafi'i" || 'Hanbali') => s,
      "Ja'fari" || 'Twelver' || 'Twelver Shia' => 'Twelver',
      final s && ('Zaydi' || 'Ibadi' || 'Zahiri') => s,
      _ => null,
    };
  }

  /// Who died first, and whether one writer can have heard another.
  List<Question> _followDates() {
    final dated = <int, Book>{};
    for (final b in _books.keys) {
      if (b.died != null) dated.putIfAbsent(b.died!, () => b);
    }
    final years = dated.keys.toList()..sort();
    final out = <Question>[];
    for (final (i, year) in years.indexed) {
      final book = dated[year]!;
      final lesson = _books[book]!;
      // At least one lifetime between the first and the others, so that knowing the rough
      // order is enough.
      final later = years.where((y) => y - year >= 60).toList()
        ..shuffle(_random);
      if (later.length >= 2) {
        final picked = later.take(3).toList();
        out.add(
          _question(
            id: 'first:${book.id}',
            lessonId: lesson,
            prompt: 'Which of these writers lived first?',
            right: book.author,
            wrong: [for (final y in picked) dated[y]!.author],
            explain: [
              for (final y in [year, ...picked]..sort())
                '${dated[y]!.author} died in $y AH.',
            ].join('\n'),
          ),
        );
      }
      final near = i + 1 < years.length && years[i + 1] - year <= 30
          ? years[i + 1]
          : null;
      final far = years.where((y) => y - year >= 150).toList();
      final wanted = [?near, if (far.isNotEmpty) _any(far)];
      if (wanted.isEmpty) continue;
      out.add(_couldHaveHeard(book, dated[_any(wanted)]!, lesson));
    }
    return out;
  }

  Question _couldHaveHeard(Book early, Book late, String lessonId) {
    const open = 'The dates leave it open';
    const no = 'No, too many years lie between them';
    final years = late.died! - early.died!;
    final far = years >= 150;
    return Question(
      id: 's:heard:${early.id}:${late.id}',
      lessonId: lessonId,
      prompt:
          '${early.author} died in ${early.died} AH and ${late.author} in '
          '${late.died} AH. Can the second have heard a report from the first himself?',
      options: const [open, no],
      answers: {far ? 1 : 0},
      explain: far
          ? '$years years lie between their deaths. If the second passes on words of the '
                'first, he has them from a book or from people in between. A chain that '
                'leaves those people out has a gap.'
          : 'Only $years years lie between their deaths, so they may have been alive at the '
                'same time. That does not show that they met.',
    );
  }
}
