import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/track.dart';
import '../grid/rulings_grid.dart';
import '../practice/question.dart';
import 'flash.dart';

/// One card of a lesson. Cards are made from the lesson's own blocks and questions, word
/// for word: nothing is shortened, so a card cannot say something the lesson does not.
sealed class StudyCard {
  const StudyCard();
}

/// A short piece of the lesson's text, with the verses and sources that belong to it.
class ReadCard extends StudyCard {
  const ReadCard(
    this.markdown, {
    this.verses = const [],
    this.sources = const [],
  });

  final String markdown;
  final List<Map<String, dynamic>> verses;

  /// Every source of the block the text comes from. A block that fills several cards
  /// shows them on each, because they are listed for the block as a whole.
  final List<Map<String, dynamic>> sources;
}

/// A block shown as it is in the lesson: a hadith, a verse, a note, a link.
class BlockCard extends StudyCard {
  const BlockCard(this.block, {this.lead, this.sources = const []});

  /// The block without its sources, which are folded away under it.
  final Map<String, dynamic> block;
  final String? lead;
  final List<Map<String, dynamic>> sources;
}

/// An Arabic phrase whose meaning is turned over.
class PhraseCard extends StudyCard {
  const PhraseCard(this.phrase, {this.lead, this.sources = const []});

  final Map<String, dynamic> phrase;
  final String? lead;
  final List<Map<String, dynamic>> sources;
}

/// "You may have heard...": the claim first, what the sources say on the other side.
class MythCard extends StudyCard {
  const MythCard(this.block, {this.lead});

  final Map<String, dynamic> block;
  final String? lead;
}

/// A question the schools or scholars answer differently, before their answers.
class DisagreementCard extends StudyCard {
  const DisagreementCard(this.block, {required this.views, this.lead});

  final Map<String, dynamic> block;
  final List<PositionView> views;
  final String? lead;
}

/// One answer to such a question. The question stays on the card, and says how many
/// answers there are.
class ViewCard extends StudyCard {
  const ViewCard(this.view, {required this.of, required this.index});

  final PositionView view;
  final DisagreementCard of;
  final int index;
}

/// The overview table of rulings that stands before a block.
class GridCard extends StudyCard {
  const GridCard(this.grid);

  final RulingsGrid grid;
}

/// A question about something seen earlier in the deck.
class QuestionCard extends StudyCard {
  const QuestionCard(this.question);

  final Question question;
}

/// A flash card at the end of the lesson, which also joins the learner's own pile.
class RecallCard extends StudyCard {
  const RecallCard(this.flash);

  final Flash flash;
}

/// The end of a part: a good place to stop.
class PauseCard extends StudyCard {
  const PauseCard({required this.part, required this.parts});

  final int part;
  final int parts;
}

/// A position in a disagreement, with who holds it.
class PositionView {
  PositionView(this.position, this.groups, this.score, this.sourceIndex);

  final Map<String, dynamic> position;
  final List<Group> groups;

  /// How close it is to the learner's own choices; the closest comes first.
  final int score;

  /// Its place in the lesson file, which questions refer to.
  final int sourceIndex;
}

/// Reading cards hold about this much text: what fits a small phone without scrolling.
const cardLength = 320;

/// Learning cards between two questions, and learning cards in one part.
const _questionEvery = 3;
const _partLength = 10;

/// A long group, such as many views on one question, starts a part of its own rather than
/// making the one before it longer than this.
const _partLimit = 20;

/// Flash cards at the end of a lesson. The rest joins the pile when the lesson is done.
const wordsPerLesson = 6;
const viewsPerLesson = 2;

/// Whether [lead], the text above a word card, already says what the word means.
bool givesAway(String lead, String translation) {
  Set<String> words(String text) =>
      {
        for (final m in RegExp(r"[\p{L}']+", unicode: true).allMatches(text))
          if (m[0]!.length > 2) m[0]!.toLowerCase(),
      }..removeAll(const {
        'the',
        'and',
        'for',
        'with',
        'from',
        'that',
        'who',
        'not',
      });
  return words(lead).intersection(words(translation)).isNotEmpty;
}

/// Makes the cards of [lesson] for this learner.
List<StudyCard> buildDeck({
  required Lesson lesson,
  required ContentRepository content,
  required Track track,
  required List<Question> questions,
  GridBank? grids,
}) {
  final groups = <({List<StudyCard> cards, List<Question> asks})>[];
  String? lead;

  final visible = [
    for (final (i, b) in lesson.blocks.indexed)
      if (track.canSee([
        for (final g in (b['showFor'] as List?) ?? const [])
          Group.fromJson(g as Map<String, dynamic>),
      ]))
        (i, b),
  ];
  for (final (at, (i, block)) in visible.indexed) {
    final cards = <StudyCard>[];
    final grid = grids?.before(lesson.id, i);
    if (grid != null) cards.add(GridCard(grid));

    final sources = ((block['sources'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final bare = {...block}..remove('sources');
    final views = <PositionView>[];
    // The lead is used by the first card made from this block.
    String? takeLead() {
      final l = lead;
      lead = null;
      return l;
    }

    switch (block['type']) {
      case 'text':
        final before = takeLead();
        final pieces = splitText(
          [?before, block['markdown'] as String].join('\n\n'),
        );
        final next = at + 1 < visible.length ? visible[at + 1].$2 : null;
        if (next != null &&
            next['type'] != 'text' &&
            sources.isEmpty &&
            _isLead(pieces.last)) {
          lead = pieces.removeLast();
        }
        cards.addAll([for (final p in pieces) ReadCard(p, sources: sources)]);
      case 'quran':
        final l = takeLead();
        final last = cards.isEmpty && groups.isNotEmpty
            ? groups.last.cards.lastOrNull
            : null;
        if (l != null) {
          cards.add(ReadCard(l, verses: [block]));
        } else if (last is ReadCard) {
          groups.last.cards
            ..removeLast()
            ..add(
              ReadCard(
                last.markdown,
                verses: [...last.verses, block],
                sources: last.sources,
              ),
            );
        } else {
          cards.add(BlockCard(bare, sources: sources));
        }
      case 'arabic':
        cards.add(
          PhraseCard(
            block['phrase'] as Map<String, dynamic>,
            lead: takeLead(),
            sources: sources,
          ),
        );
      case 'note' when block['kind'] == 'myth':
        cards.add(MythCard(block, lead: takeLead()));
      case 'positions':
        views.addAll(_views(block, track));
        final card = DisagreementCard(block, views: views, lead: takeLead());
        cards
          ..add(card)
          ..addAll([
            for (final (n, v) in views.indexed)
              ViewCard(v, of: card, index: n + 1),
          ]);
      default:
        cards.add(BlockCard(bare, lead: takeLead(), sources: sources));
    }
    groups.add((
      cards: cards,
      asks: [
        for (final q in questions)
          if (q.ref?.block == i || q.id == 'p:${lesson.id}:$i')
            // Never ask about a view this learner has chosen not to see.
            if (views.isEmpty ||
                views.length == (block['positions'] as List).length)
              q,
      ],
    ));
  }
  if (lead != null) groups.add((cards: [ReadCard(lead!)], asks: const []));
  final flashes = flashesOf(lesson, content.terms);
  final shown = {
    for (final g in groups)
      for (final c in g.cards)
        if (c is ViewCard) c.view.position,
  };
  final recall = <StudyCard>[
    // Views first: they are longer, and the short words end the lesson lightly.
    for (final f
        in flashes
            .whereType<ViewFlash>()
            .where((f) => shown.contains(f.view))
            .take(viewsPerLesson))
      RecallCard(f),
    for (final f in flashes.whereType<WordFlash>().take(wordsPerLesson))
      RecallCard(f),
  ];
  return _arrange(groups, recall);
}

/// Puts questions between the cards, each after what it asks about, and closes a part
/// where one is due.
List<StudyCard> _arrange(
  List<({List<StudyCard> cards, List<Question> asks})> groups,
  List<StudyCard> recall,
) {
  final parts = <List<StudyCard>>[[]];
  final waiting = <Question>[];
  var sinceQuestion = 0;
  var inPart = 0;
  for (final (i, g) in groups.indexed) {
    if (inPart >= _partLength / 2 && inPart + g.cards.length > _partLimit) {
      parts.add([]);
      inPart = 0;
    }
    parts.last.addAll(g.cards);
    sinceQuestion += g.cards.length;
    inPart += g.cards.length;
    // A phrase is asked a little later, not straight after its meaning was shown.
    final straightAway = g.cards.lastOrNull is! PhraseCard;
    if (straightAway) waiting.addAll(g.asks);
    if (sinceQuestion >= _questionEvery && waiting.isNotEmpty) {
      // The newest block first, so that every block gets its turn.
      final ask = g.asks.where(waiting.contains).firstOrNull ?? waiting.first;
      waiting.remove(ask);
      parts.last.add(QuestionCard(ask));
      sinceQuestion = 0;
    }
    if (!straightAway) waiting.addAll(g.asks);
    final left = groups
        .skip(i + 1)
        .fold(recall.length, (n, g) => n + g.cards.length);
    if (inPart >= _partLength && left >= _partLength / 2) {
      parts.add([]);
      inPart = 0;
    }
  }
  parts.last.addAll(recall);
  return [
    for (final (i, part) in parts.indexed) ...[
      ...part,
      if (i < parts.length - 1) PauseCard(part: i + 1, parts: parts.length),
    ],
  ];
}

List<PositionView> _views(Map<String, dynamic> block, Track track) {
  final all = [
    for (final (i, p)
        in (block['positions'] as List).cast<Map<String, dynamic>>().indexed)
      () {
        final groups = [
          for (final g in p['heldBy'] as List)
            Group.fromJson(g as Map<String, dynamic>),
        ];
        final score = groups
            .map(track.matchScore)
            .fold<int>(0, (a, b) => a > b ? a : b);
        return PositionView(p, groups, score, i);
      }(),
  ];
  // Closest first; equal ones keep the order of the lesson.
  all.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.sourceIndex.compareTo(b.sourceIndex);
  });
  final mine = all.where((v) => v.score >= 2).toList();
  return track.onlyMine && mine.isNotEmpty ? mine : all;
}

bool _isHeading(String paragraph) => paragraph.startsWith('#');

/// A line that only introduces what comes next, such as a heading or "The verse says:".
bool _isLead(String text) =>
    !text.contains('\n\n') &&
    (_isHeading(text) || (text.length <= 120 && text.endsWith(':')));

/// Splits a text at its paragraphs into pieces of about [target] characters. A paragraph
/// is never cut, a heading stays with what follows it, and so does a line ending in ":".
List<String> splitText(String markdown, {int target = cardLength}) {
  final out = <String>[];
  var piece = <String>[];
  var size = 0;
  void close() {
    if (piece.isNotEmpty) out.add(piece.join('\n\n'));
    piece = [];
    size = 0;
  }

  for (final raw in markdown.split(RegExp(r'\n\s*\n'))) {
    final p = raw.trim();
    if (p.isEmpty) continue;
    final glued =
        piece.isNotEmpty &&
        (_isHeading(piece.last) || piece.last.endsWith(':'));
    if (!glued && (_isHeading(p) || size + p.length > target)) close();
    piece.add(p);
    size += p.length;
  }
  close();
  return out;
}
