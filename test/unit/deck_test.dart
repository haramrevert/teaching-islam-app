import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/cards/deck.dart';
import 'package:teaching_islam/features/cards/flash.dart';
import 'package:teaching_islam/features/cards/flash_pile.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:teaching_islam/state/track.dart';

List<String> paragraphs(String text) => [
  for (final p in text.split(RegExp(r'\n\s*\n')))
    if (p.trim().isNotEmpty) p.trim(),
];

/// Every piece of lesson text and every source on a card, in the order it is shown.
({List<String> texts, List<Object> sources}) shownOn(List<StudyCard> cards) {
  final texts = <String>[];
  final sources = <Object>[];
  void block(Map<String, dynamic> b) {
    texts.addAll(paragraphs(b['markdown'] as String? ?? ''));
    texts.add('${b['type']} ${b['surah']}:${b['ayah']} ${b['ref']}');
  }

  for (final c in cards) {
    final lead = switch (c) {
      BlockCard(:final lead) ||
      PhraseCard(:final lead) ||
      MythCard(:final lead) ||
      DisagreementCard(:final lead) => lead,
      _ => null,
    };
    if (lead != null) texts.addAll(paragraphs(lead));
    switch (c) {
      case ReadCard():
        texts.addAll(paragraphs(c.markdown));
        c.verses.forEach(block);
        sources.addAll(c.sources);
      case BlockCard():
        block(c.block);
        sources.addAll(c.sources);
      case PhraseCard():
        texts.add(c.phrase['translation'] as String);
        sources.addAll(c.sources);
      case MythCard():
        texts.addAll(paragraphs(c.block['markdown'] as String));
        sources.addAll((c.block['sources'] as List?)?.cast<Object>() ?? []);
      case ViewCard():
        texts.add(c.view.position['position'] as String);
        sources.addAll(
          (c.view.position['evidence'] as List?)?.cast<Object>() ?? [],
        );
      default:
    }
  }
  return (texts: texts, sources: sources);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = ContentRepository();
  final bank = QuestionBank(content);
  final grids = GridBank();
  late List<Lesson> written;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await content.load();
    await Future.wait([bank.load(), grids.load()]);
    written = [
      for (final s in content.sections)
        for (final id in s.modules.expand((m) => m.lessonIds))
          if (!content.lessonNow(id).isPlaceholder) content.lessonNow(id),
    ];
  });

  List<StudyCard> deck(Lesson lesson, [Track? track]) => buildDeck(
    lesson: lesson,
    content: content,
    track: track ?? Track(),
    questions: bank.forLesson(lesson.id),
    grids: grids,
  );

  test('the cards of a lesson hold all of its text and sources, in order', () {
    expect(written.length, greaterThan(50));
    for (final lesson in written) {
      final expected = <String>[];
      final sources = <Object>[];
      for (final b in lesson.blocks) {
        final text = paragraphs(b['markdown'] as String? ?? '');
        switch (b['type']) {
          case 'text':
            expected.addAll(text);
          case 'arabic':
            expected.add((b['phrase'] as Map)['translation'] as String);
          case 'positions':
            for (final p in b['positions'] as List) {
              expected.add((p as Map)['position'] as String);
              sources.addAll((p['evidence'] as List?)?.cast<Object>() ?? []);
            }
          default:
            expected.addAll(text);
            if (b['kind'] != 'myth') {
              expected.add(
                '${b['type']} ${b['surah']}:${b['ayah']} ${b['ref']}',
              );
            }
        }
        sources.addAll((b['sources'] as List?)?.cast<Object>() ?? []);
      }
      final shown = shownOn(deck(lesson));
      expect(shown.texts, expected, reason: lesson.id);
      // A block that fills several cards repeats its sources; none may be missing.
      expect(shown.sources.toSet(), sources.toSet(), reason: lesson.id);
    }
  });

  test('a question never comes before the passage it is about', () {
    var questions = 0;
    for (final lesson in written) {
      final cards = deck(lesson);
      final asked = <String>{};
      for (final (i, c) in cards.indexed) {
        if (c is! QuestionCard) continue;
        questions++;
        final q = c.question;
        expect(asked.add(q.id), isTrue, reason: '${q.id} is asked twice');
        final block = q.ref?.block ?? int.parse(q.id.split(':').last);
        final before = shownOn(cards.sublist(0, i)).texts;
        final about = lesson.blocks[block];
        final marker = switch (about['type']) {
          'text' || 'note' => paragraphs(about['markdown'] as String).last,
          'arabic' => (about['phrase'] as Map)['translation'] as String,
          'positions' =>
            ((about['positions'] as List).last as Map)['position'] as String,
          _ => null,
        };
        if (marker != null) expect(before, contains(marker), reason: q.id);
      }
    }
    expect(questions, greaterThan(150));
  });

  test('decks come in parts that fit a short sitting', () {
    for (final lesson in written) {
      var inPart = 0;
      var longest = 0;
      for (final c in deck(lesson)) {
        inPart = c is PauseCard ? 0 : inPart + 1;
        if (inPart > longest) longest = inPart;
      }
      expect(longest, lessThanOrEqualTo(30), reason: lesson.id);
    }
  });

  test('long disagreements and the flash cards at the end do not pile up', () {
    final text = {'type': 'text', 'markdown': 'word ' * 60};
    final views = {
      'type': 'positions',
      'question': 'Which?',
      'positions': [
        for (var i = 0; i < 12; i++)
          {'position': 'View $i', 'heldBy': <Object>[], 'evidence': <Object>[]},
      ],
    };
    final model = content.lessonNow('fiqh.purity.1');
    final cards = buildDeck(
      content: content,
      track: Track(),
      questions: const [],
      lesson: Lesson(
        id: 'test.long.1',
        section: model.section,
        module: model.module,
        order: 1,
        stage: model.stage,
        title: 'Long',
        summary: '',
        status: model.status,
        terms: model.terms,
        blocks: [
          for (var i = 0; i < 9; i++) text,
          views,
          for (var i = 0; i < 4; i++) text,
        ],
      ),
    );
    final parts = [0];
    for (final c in cards) {
      c is PauseCard ? parts.add(0) : parts.last++;
    }
    expect(parts, everyElement(lessThanOrEqualTo(20)));
  });

  test('only my school: other views are left out, and not asked about', () {
    final track = Track()
      ..muslim = 'yes'
      ..setFamily('sunni')
      ..madhab = 'hanafi'
      ..rulingsView = 'mine';
    final cards = deck(content.lessonNow('fiqh.purity.1'), track);
    final views = cards.whereType<ViewCard>().toList();
    expect(views, isNotEmpty);
    for (final v in views.where((v) => v.of.views.length == 1)) {
      expect(v.view.groups.any((g) => g.madhab == 'hanafi'), isTrue);
    }
    final narrowed = {for (final v in views) v.of.block};
    final asked = cards.whereType<QuestionCard>().map(
      (c) => c.question.ref?.block,
    );
    for (final b in asked.nonNulls) {
      final block = content.lessonNow('fiqh.purity.1').blocks[b];
      expect(
        narrowed.contains(block) &&
            views.where((v) => v.of.block == block).length <
                (block['positions'] as List).length,
        isFalse,
      );
    }
  });

  test('text is split at paragraphs, and a heading stays with its text', () {
    final long = 'a' * 200;
    expect(splitText('$long\n\n$long\n\nshort'), [long, '$long\n\nshort']);
    expect(splitText('## Title\n\n${'b' * 400}'), ['## Title\n\n${'b' * 400}']);
    expect(splitText('x\n\n## Title\n\ny'), ['x', '## Title\n\ny']);
    expect(splitText('$long\n\nThe verse says:\n\n$long'), [
      '$long\n\nThe verse says:\n\n$long',
    ]);
  });

  group('the pile of flash cards', () {
    late DateTime now;
    late Track track;
    late FlashPile pile;

    FlashPile open() {
      final pile = FlashPile(
        track: track,
        content: content,
        store: ReviewStore(key: 'flashcards.v1', clock: () => now),
        clock: () => now,
      );
      addTearDown(pile.dispose);
      return pile;
    }

    List<Flash> words() => [
      for (final f in flashesOf(
        content.lessonNow('fiqh.purity.1'),
        content.terms,
      ))
        if (f is WordFlash) f,
    ];

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime.utc(2026, 1, 1, 12);
      track = Track();
      pile = open();
    });

    test('takes the cards of finished lessons, a few new ones a day', () async {
      expect(pile.due(), isEmpty);
      track.done.addAll([for (final l in written) l.id, 'no.such.lesson']);
      await pile.sync();
      expect(pile.store.total, greaterThan(300));
      expect(pile.due(), hasLength(FlashPile.newPerDay));
      for (final f in pile.due().take(4)) {
        await pile.record(f, knew: true);
      }
      expect(pile.due(), hasLength(FlashPile.newPerDay - 4));
      // Closing and opening the app does not start the count again.
      final again = open();
      await again.load();
      expect(again.due(), hasLength(FlashPile.newPerDay - 4));
      now = now.add(const Duration(days: 1));
      expect(
        again.due().where((f) => again.store.isNew(f.id)),
        hasLength(FlashPile.newPerDay),
      );
    });

    test('brings a card back later, sooner when it was not known', () async {
      final [known, forgotten, ...] = words();
      await pile.record(known, knew: true);
      await pile.record(forgotten, knew: false);
      expect(pile.due(), isEmpty);
      now = now.add(const Duration(days: 1, hours: 1));
      expect(pile.due().map((f) => f.id), [forgotten.id]);
      now = now.add(const Duration(days: 30));
      expect(pile.due().map((f) => f.id).toSet(), {known.id, forgotten.id});
    });

    test('asks from meaning to Arabic once a word is known well', () async {
      final word = words().first;
      for (var i = 0; i < FlashPile.turnAfter; i++) {
        expect(pile.turned(word), isFalse);
        await pile.record(word, knew: true);
        now = now.add(const Duration(days: 60));
      }
      expect(pile.turned(word), isTrue);
    });

    test('only my school: cards about other schools stay away', () async {
      track
        ..muslim = 'yes'
        ..setFamily('sunni')
        ..madhab = 'hanafi'
        ..rulingsView = 'mine'
        ..done.add('fiqh.purity.1');
      await pile.sync();
      final views = pile.due().whereType<ViewFlash>().toList();
      expect(views, isNotEmpty);
      expect(views.every((v) => v.who.contains('Hanafi')), isTrue);
    });

    test('every view has its own card', () {
      final ids = <String>{};
      for (final lesson in written) {
        for (final f in flashesOf(lesson, content.terms)) {
          if (f is ViewFlash) expect(ids.add(f.id), isTrue, reason: f.id);
        }
      }
      expect(ids.length, greaterThan(250));
    });

    test('is saved apart from the daily review', () async {
      await pile.record(words().first, knew: true);
      final review = ReviewStore();
      await review.load();
      expect(review.total, 0);
      final again = ReviewStore(key: 'flashcards.v1');
      await again.load();
      expect(again.total, 1);
    });
  });
}
