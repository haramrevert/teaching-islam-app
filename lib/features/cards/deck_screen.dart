import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../main.dart';
import '../../models/content.dart';
import '../../screens/lesson_screen.dart';
import '../../state/track.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../game/game_store.dart';
import '../grid/rulings_grid.dart';
import '../practice/practice_screen.dart';
import '../practice/question.dart';
import '../practice/question_view.dart';
import '../review/review_widgets.dart';
import '../skills/skill_store.dart';
import 'card_views.dart';
import 'deck.dart';
import 'flash.dart';
import 'flash_pile.dart';

/// Where the learner left a deck. Kept on the device.
class DeckPlace {
  DeckPlace._();

  static String _key(String lessonId) => 'cards.at.$lessonId';

  static Future<int> read(String lessonId) async =>
      (await SharedPreferences.getInstance()).getInt(_key(lessonId)) ?? 0;

  static Future<void> write(String lessonId, int at) async {
    final p = await SharedPreferences.getInstance();
    at <= 0
        ? await p.remove(_key(lessonId))
        : await p.setInt(_key(lessonId), at);
  }

  /// Forgets every place, for a learner who starts over.
  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith(_key(''))).toList()) {
      await p.remove(k);
    }
  }
}

/// Opens [lesson] as a deck of cards, where the learner left it.
Future<void> openDeck(
  BuildContext context, {
  required Section section,
  required Lesson lesson,
}) async {
  final cards = buildDeck(
    lesson: lesson,
    content: ContentScope.of(context),
    track: TrackScope.of(context),
    questions: [
      for (final q
          in BankScope.maybeOf(context)?.questionsIfAny(lesson.id) ??
              const <Question>[])
        if (!(SkillScope.maybeOf(context)?.hides(q) ?? false)) q,
    ],
    grids: GridScope.maybeOf(context),
  );
  final saved = await DeckPlace.read(lesson.id);
  if (!context.mounted) return;
  final navigator = Navigator.of(context);
  final done = await navigator.push(
    MaterialPageRoute<bool>(
      builder: (_) => DeckScreen(
        section: section,
        lesson: lesson,
        cards: cards,
        start: saved < cards.length ? saved : 0,
      ),
    ),
  );
  // Done from the last card: go back to where the lesson was opened, as its own button does.
  if (done == true && navigator.mounted) await navigator.maybePop();
}

/// A lesson as cards: one short thing at a time, a question after every few, and what was
/// missed once more at the end.
class DeckScreen extends StatefulWidget {
  const DeckScreen({
    super.key,
    required this.section,
    required this.lesson,
    required this.cards,
    this.start = 0,
  });

  final Section section;
  final Lesson lesson;
  final List<StudyCard> cards;
  final int start;

  @override
  State<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends State<DeckScreen> {
  /// The deck, and after it a second try at what was missed.
  late final List<StudyCard> _queue = [...widget.cards];
  late int _at = widget.start;
  late final PageController _pages = PageController(initialPage: widget.start);

  final Set<int> _turned = {};

  /// How each question or flash card went, by its place in the queue.
  final Map<int, bool> _went = {};

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _atEnd => _at >= _queue.length;

  void _arrived(int page) {
    // A text field or option does not keep the focus of a card that is gone.
    FocusScope.of(context).unfocus();
    setState(() => _at = page);
    // The second tries are not part of the saved deck; the end starts it again.
    unawaited(
      DeckPlace.write(widget.lesson.id, page < widget.cards.length ? page : 0),
    );
    // Going through a whole lesson is a day of study. XP comes from marking it as done.
    if (_atEnd) {
      unawaited(GameScope.maybeOf(context)?.awardOnce('cards', xp: 0));
    }
  }

  void _go(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      unawaited(
        _pages.animateToPage(
          page,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _record(int index, {required bool right}) {
    if (_went.containsKey(index)) return;
    setState(() {
      _went[index] = right;
      if (!right && index < widget.cards.length) _queue.add(_queue[index]);
    });
  }

  Future<void> _judge(Flash flash, {required bool knew}) async {
    final index = _at;
    final first = index < widget.cards.length;
    _record(index, right: knew);
    _go(index + 1);
    if (first) await FlashPileScope.maybeOf(context)?.record(flash, knew: knew);
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    return Scaffold(
      backgroundColor: section.pageIn(context),
      appBar: AppBar(
        backgroundColor: section.barIn(context),
        foregroundColor: Colors.white,
        leading: const CloseButton(),
        // Two lines at a steady size: one line would shrink a long title too far.
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Text(
            widget.lesson.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              height: 1.2,
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: Semantics(
            label: _atEnd ? 'End' : 'Card ${_at + 1} of ${_queue.length}',
            child: LinearProgressIndicator(
              value: _at / _queue.length,
              minHeight: 6,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                onPageChanged: _arrived,
                itemCount: _queue.length + 1,
                itemBuilder: (context, i) => _Kept(
                  key: ValueKey(i),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [_page(i)],
                  ),
                ),
              ),
            ),
            if (!_atEnd) _buttons(context),
          ],
        ),
      ),
    );
  }

  Widget _page(int i) {
    if (i >= _queue.length) return _end();
    final card = _queue[i];
    final again = i >= widget.cards.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (again)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Once more',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: widget.section.inkIn(context),
              ),
            ),
          ),
        switch (card) {
          QuestionCard(:final question) => CardPaper(
            children: [
              QuestionView(
                question: question,
                content: ContentScope.of(context),
                color: widget.section.color,
                onAnswered: (right) => _record(i, right: right),
                onPostponed: () => _go(_at + 1),
              ),
            ],
          ),
          PauseCard(:final part, :final parts) => _pause(part, parts),
          _ => StudyCardView(
            card: card,
            lesson: widget.lesson,
            section: widget.section,
            turned: _turned.contains(i),
          ),
        },
      ],
    );
  }

  Widget _buttons(BuildContext context) {
    final card = _queue[_at];
    final style = FilledButton.styleFrom(
      backgroundColor: widget.section.color,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 52),
    );
    final turns = card is PhraseCard || card is MythCard || card is RecallCard;
    final turned = _turned.contains(_at);
    final answered = _went.containsKey(_at);

    final Widget main;
    if (turns && !turned) {
      main = FilledButton(
        style: style,
        onPressed: () => setState(() => _turned.add(_at)),
        child: OneLine(
          card is MythCard
              ? 'What do the sources say?'
              : turnLabel(card is RecallCard ? card.flash : null),
          alignment: Alignment.center,
        ),
      );
    } else if (card is RecallCard && !answered) {
      main = JudgeButtons(
        style: style,
        onJudged: (knew) => _judge(card.flash, knew: knew),
      );
    } else if (card is QuestionCard && !answered) {
      main = OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: widget.section.inkIn(context),
        ),
        onPressed: () => _go(_at + 1),
        child: const OneLine('Skip', alignment: Alignment.center),
      );
    } else {
      main = FilledButton(
        style: style,
        onPressed: () => _go(_at + 1),
        child: const OneLine('Continue', alignment: Alignment.center),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous card',
            color: widget.section.inkIn(context),
            onPressed: _at == 0 ? null : () => _go(_at - 1),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
          Expanded(child: main),
        ],
      ),
    );
  }

  Widget _pause(int part, int parts) {
    final c = AppColors.of(context);
    return CardPaper(
      label: 'Part $part of $parts',
      children: [
        Text(
          'A good place to stop',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Continue now, or stop here. The cards open at this place next time.',
          style: TextStyle(fontSize: 15, height: 1.5, color: c.body),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: widget.section.inkIn(context),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Stop here for now'),
          ),
        ),
      ],
    );
  }

  Widget _end() {
    final c = AppColors.of(context);
    final asked = [
      for (final (i, card) in widget.cards.indexed)
        if (card is QuestionCard && _went.containsKey(i)) _went[i]!,
    ];
    final right = asked.where((r) => r).length;
    final hasFlashes = widget.cards.any((card) => card is RecallCard);
    final open = widget.lesson.openIssues.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CardPaper(
          label: 'End of the cards',
          children: [
            Text(
              asked.isEmpty
                  ? 'You went through the whole lesson'
                  : '$right of ${asked.length} right the first time',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              [
                if (hasFlashes)
                  'The flash cards come back on My path on later days, '
                      'sooner if you did not know them yet.',
                if (!TrackScope.of(context).done.contains(widget.lesson.id)) 'Mark the lesson as done and its questions join your daily review.',
                if (open > 0)
                  '$open ${open == 1 ? 'point is' : 'points are'} still being '
                      'checked; the end of the full lesson lists '
                      '${open == 1 ? 'it' : 'them'}.',
              ].join(' '),
              style: TextStyle(fontSize: 15, height: 1.5, color: c.body),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CheckYourselfCard(
          lessonId: widget.lesson.id,
          color: widget.section.color,
        ),
        if (widget.lesson.status != 'broken')
          LessonDoneButton(
            lessonId: widget.lesson.id,
            color: widget.section.color,
          ),
        const SizedBox(height: 8),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: widget.section.inkIn(context),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back to the full lesson'),
        ),
      ],
    );
  }
}

/// "Not yet" and "I knew it", under a flash card that has been turned.
class JudgeButtons extends StatelessWidget {
  const JudgeButtons({super.key, required this.style, required this.onJudged});

  final ButtonStyle style;
  final ValueChanged<bool> onJudged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            backgroundColor: AppColors.of(context).card,
            foregroundColor: AppColors.of(context).ink,
          ),
          onPressed: () => onJudged(false),
          child: const OneLine(forgotLabel, alignment: Alignment.center),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: FilledButton(
          style: style,
          onPressed: () => onJudged(true),
          child: const OneLine(knewLabel, alignment: Alignment.center),
        ),
      ),
    ],
  );
}

/// Keeps a card as the learner left it when they swipe away and back.
class _Kept extends StatefulWidget {
  const _Kept({super.key, required this.child});

  final Widget child;

  @override
  State<_Kept> createState() => _KeptState();
}

class _KeptState extends State<_Kept> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// The way from a lesson page into its cards.
class LearnWithCardsButton extends StatelessWidget {
  const LearnWithCardsButton({
    super.key,
    required this.section,
    required this.lesson,
  });

  final Section section;
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    if (lesson.isPlaceholder || lesson.status == 'broken') {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: section.color,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
        ),
        onPressed: () => openDeck(context, section: section, lesson: lesson),
        icon: const Icon(Icons.style_outlined),
        label: const OneLine('Learn with cards'),
      ),
    );
  }
}
