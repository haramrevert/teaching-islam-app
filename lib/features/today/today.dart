import 'package:material_ui/material_ui.dart';

import '../cards/flash.dart';
import '../cards/flash_card_screen.dart';
import '../cards/flash_pile.dart';
import '../memorize/memorize_screen.dart';
import '../memorize/memorize_store.dart';
import '../memorize/revise_screen.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import '../review/review_store.dart';
import '../review/review_widgets.dart';

/// The most of each kind in one sitting. After a break far more can be due; a sitting that
/// can be finished is worth more than one that is put off.
const maxQuestions = 15;
const maxCards = 15;
const maxOldVerses = 20;

/// What one sitting holds: a part of everything that is due.
class TodayWork {
  const TodayWork({
    this.questions = const [],
    this.cards = const [],
    this.verses = const [],
    this.moreWaits = false,
  });

  /// Takes a sitting from what is due. Verses learned in the last days all belong to it,
  /// because those are lost first.
  factory TodayWork.from({
    required List<Question> questions,
    required List<Flash> cards,
    required List<String> recentVerses,
    required List<String> oldVerses,
  }) => TodayWork(
    questions: questions.take(maxQuestions).toList(),
    cards: cards.take(maxCards).toList(),
    verses: [...recentVerses, ...oldVerses.take(maxOldVerses)],
    moreWaits:
        questions.length > maxQuestions ||
        cards.length > maxCards ||
        oldVerses.length > maxOldVerses,
  );

  /// What is due now for this learner.
  factory TodayWork.of(BuildContext context) {
    final bank = BankScope.maybeOf(context);
    final memorize = MemorizeScope.of(context);
    return TodayWork.from(
      questions: [
        if (bank != null)
          for (final id in ReviewScope.maybeOf(context)?.due() ?? const [])
            ?bank.byId(id),
      ],
      cards: FlashPileScope.maybeOf(context)?.due() ?? const [],
      recentVerses: memorize.recentDue(),
      oldVerses: memorize.oldDue(),
    );
  }

  final List<Question> questions;
  final List<Flash> cards;
  final List<String> verses;

  /// Whether more is due than fits in this sitting.
  final bool moreWaits;

  bool get isEmpty => questions.isEmpty && cards.isEmpty && verses.isEmpty;

  /// About 20 seconds for a question or a verse, and 8 for a card.
  int get minutes =>
      ((questions.length * 20 + cards.length * 8 + verses.length * 20) / 60)
          .ceil();

  /// What is in it, such as "12 questions, 8 cards".
  String get contents => [
    if (questions.isNotEmpty) count(questions.length, 'question'),
    if (cards.isNotEmpty) count(cards.length, 'card'),
    if (verses.isNotEmpty) count(verses.length, 'verse'),
  ].join(', ');
}

/// Goes through everything in [work], one kind after the other. Closing a part early ends
/// the sitting; what was not done stays due.
Future<void> startToday(BuildContext context, TodayWork work) async {
  final navigator = Navigator.of(context);
  Future<bool> run(Widget screen) async =>
      await navigator.push(MaterialPageRoute<bool>(builder: (_) => screen)) ??
      false;

  if (work.questions.isNotEmpty) {
    final finished = await run(
      reviewScreen(
        context,
        work.questions,
        doneLabel: work.cards.isNotEmpty
            ? 'Next: flash cards'
            : work.verses.isNotEmpty
            ? 'Next: verses'
            : 'Done',
      ),
    );
    if (!finished || !navigator.mounted) return;
  }
  if (work.cards.isNotEmpty) {
    final finished = await run(
      FlashCardScreen(
        cards: work.cards,
        doneLabel: work.verses.isNotEmpty ? 'Next: verses' : 'Done',
      ),
    );
    if (!finished || !navigator.mounted) return;
  }
  if (work.verses.isNotEmpty) {
    await run(
      WithMushaf(
        builder: (_, mushaf) => ReviseScreen(
          title: 'Verses to revise',
          refs: work.verses,
          mushaf: mushaf,
        ),
      ),
    );
  }
}
