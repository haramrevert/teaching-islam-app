import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../models/content.dart';
import '../../state/track.dart';
import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../grid/rulings_grid.dart';
import 'deck.dart';
import 'flash.dart';

/// The two buttons under a turned flash card, in a lesson and in the pile.
const forgotLabel = 'Not yet';
const knewLabel = 'I knew it';

/// The button that turns a flash card, or a phrase in a lesson when [flash] is null.
String turnLabel(Flash? flash, {bool reversed = false}) => reversed
    ? 'Show the word'
    : flash is ViewFlash
    ? 'Show the answer'
    : 'Show the meaning';

/// Draws one card, except questions and pauses, which the deck draws itself.
class StudyCardView extends StatelessWidget {
  const StudyCardView({
    super.key,
    required this.card,
    required this.lesson,
    required this.section,
    this.turned = false,
  });

  final StudyCard card;
  final Lesson lesson;
  final Section section;

  /// Whether the other side is shown, for cards that have one.
  final bool turned;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    Widget block(Map<String, dynamic> b) =>
        LessonBlock(block: b, section: section, track: track, content: content);

    return switch (card) {
      ReadCard(:final markdown, :final verses, :final sources) => CardPaper(
        children: [
          _Reading(markdown),
          for (final v in verses) ...[const SizedBox(height: 14), block(v)],
          SourcesFold(sources: sources, section: section),
        ],
      ),
      BlockCard(block: final b, :final lead, :final sources) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead != null) _Lead(lead),
          block(b),
          SourcesFold(sources: sources, section: section),
        ],
      ),
      PhraseCard(:final phrase, :final lead, :final sources) => CardPaper(
        label: 'What does it mean?',
        turns: true,
        children: [
          // A text that tells the meaning waits until the card is turned.
          if (lead != null && !givesAway(lead, phrase['translation'] as String))
            _Lead(lead),
          ..._arabicSide(
            context,
            phrase['arabic'] as String,
            phrase['transliteration'] as String,
          ),
          if (turned) ...[
            _Answer(
              children: [
                _Meaning(phrase['translation'] as String),
                if (lead != null &&
                    givesAway(lead, phrase['translation'] as String)) ...[
                  const SizedBox(height: 10),
                  _Lead(lead),
                ],
                SourcesFold(sources: sources, section: section),
              ],
            ),
          ],
        ],
      ),
      RecallCard(:final flash) => FlashFace(flash: flash, turned: turned),
      MythCard(block: final b, :final lead) => CardPaper(
        label: 'You may have heard…',
        turns: true,
        children: [
          if (lead != null) _Lead(lead),
          Text(
            '“${b['claim'] as String? ?? ''}”',
            style: TextStyle(
              fontSize: 18,
              height: 1.45,
              fontStyle: FontStyle.italic,
              color: AppColors.of(context).ink,
            ),
          ),
          if (turned) ...[
            _Answer(
              children: [
                const _Label('What the sources say'),
                const SizedBox(height: 6),
                _Reading(b['markdown'] as String),
                SourcesFold(
                  sources: ((b['sources'] as List?) ?? const [])
                      .cast<Map<String, dynamic>>(),
                  section: section,
                ),
              ],
            ),
          ],
        ],
      ),
      final DisagreementCard c => _Disagreement(card: c, section: section),
      final ViewCard c => _View(card: c, section: section, content: content),
      GridCard(:final grid) => RulingsGridView(
        grid: grid,
        lesson: lesson,
        section: section,
        track: track,
        content: content,
      ),
      QuestionCard() || PauseCard() => const SizedBox.shrink(),
    };
  }
}

/// The Arabic and transliteration of a flash card, each on its own line.
List<Widget> _arabicSide(
  BuildContext context,
  String arabic,
  String transliteration,
) => [
  const SizedBox(height: 12),
  // One long word shrinks to fit; joined letters cannot be split over two lines.
  if (arabic.contains(' '))
    ArabicText(arabic, fontSize: 30, height: 1.8, textAlign: TextAlign.center)
  else
    FittedBox(
      fit: BoxFit.scaleDown,
      child: ArabicText(arabic, fontSize: 32, height: 1.8),
    ),
  const SizedBox(height: 10),
  Text(
    transliteration,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 17,
      fontStyle: FontStyle.italic,
      color: AppColors.of(context).body,
    ),
  ),
  const SizedBox(height: 12),
];

/// Both sides of a flash card, the second only once it is [turned]. [reversed] asks a word
/// from its meaning to the Arabic.
class FlashFace extends StatelessWidget {
  const FlashFace({
    super.key,
    required this.flash,
    required this.turned,
    this.reversed = false,
  });

  final Flash flash;
  final bool turned;
  final bool reversed;

  @override
  Widget build(BuildContext context) => switch (flash) {
    WordFlash(:final term) => _word(context, term),
    final ViewFlash f => _view(context, f),
  };

  Widget _word(BuildContext context, Term term) {
    final arabic = _arabicSide(context, term.arabic, term.transliteration);
    final meaning = [
      const SizedBox(height: 12),
      _Meaning(term.translation),
      const SizedBox(height: 12),
    ];
    return CardPaper(
      label: reversed ? 'What is the Arabic word?' : 'What does it mean?',
      turns: true,
      children: [
        ...reversed ? meaning : arabic,
        if (turned) _Answer(children: reversed ? arabic : meaning),
      ],
    );
  }

  Widget _view(BuildContext context, ViewFlash f) {
    final c = AppColors.of(context);
    final section = ContentScope.of(context).sectionOfLesson(f.lessonId);
    return CardPaper(
      label: 'What do they say?',
      turns: true,
      children: [
        Text(
          f.who,
          style: TextStyle(
            fontSize: 19,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: section.inkIn(context),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          f.question,
          style: TextStyle(fontSize: 17, height: 1.45, color: c.ink),
        ),
        if (!turned) ...[
          const SizedBox(height: 14),
          Text(
            'Say the main point in your own words, then turn the card.',
            style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
          ),
        ] else ...[
          _Answer(
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  f.view['position'] as String,
                  style: TextStyle(fontSize: 16, height: 1.5, color: c.ink),
                ),
              ),
              SourcesFold(
                sources: ((f.view['evidence'] as List?) ?? const [])
                    .cast<Map<String, dynamic>>(),
                section: section,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The plain sheet every card is written on.
class CardPaper extends StatelessWidget {
  const CardPaper({
    super.key,
    this.label,
    this.turns = false,
    required this.children,
  });

  final String? label;

  /// A card with a second side is taller from the start, so that turning a short one
  /// does not change its size.
  final bool turns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      constraints: turns ? const BoxConstraints(minHeight: 320) : null,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) ...[_Label(label!), const SizedBox(height: 8)],
          ...children,
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.of(context).muted,
    ),
  );
}

/// The other side of a card, under a line. On a small screen it may open below the edge, so
/// it brings itself into view: as much of it as fits, and always its beginning.
class _Answer extends StatefulWidget {
  const _Answer({required this.children});

  final List<Widget> children;

  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        if (!mounted) return;
        await Scrollable.ensureVisible(context, alignmentPolicy: policy);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Divider(height: 1, color: AppColors.of(context).line),
      ),
      ...widget.children,
    ],
  );
}

class _Meaning extends StatelessWidget {
  const _Meaning(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 19,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: AppColors.of(context).ink,
      ),
    ),
  );
}

/// Lesson text, a little larger than on the lesson page because there is less of it.
class _Reading extends StatelessWidget {
  const _Reading(this.markdown);

  final String markdown;

  @override
  Widget build(BuildContext context) => RichMarkdown(markdown, scale: 1.13);
}

class _Lead extends StatelessWidget {
  const _Lead(this.markdown);

  final String markdown;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: RichMarkdown(markdown),
  );
}

/// The sources of a card, one tap away.
class SourcesFold extends StatefulWidget {
  const SourcesFold({super.key, required this.sources, required this.section});

  final List<Map<String, dynamic>> sources;
  final Section section;

  @override
  State<SourcesFold> createState() => _SourcesFoldState();
}

class _SourcesFoldState extends State<SourcesFold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    if (widget.sources.isEmpty) return const SizedBox.shrink();
    final content = ContentScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: widget.section.inkIn(context),
            ),
            onPressed: () => setState(() => _open = !_open),
            icon: Icon(
              _open ? Icons.expand_less : Icons.menu_book_outlined,
              size: 18,
            ),
            label: Text(
              _open
                  ? 'Hide the sources'
                  : 'Read the sources (${widget.sources.length})',
            ),
          ),
        ),
        if (_open)
          for (final c in widget.sources)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CitationView(citation: c, content: content),
            ),
      ],
    );
  }
}

/// The question, who answers it, and a way to see all answers next to each other.
class _Disagreement extends StatelessWidget {
  const _Disagreement({required this.card, required this.section});

  final DisagreementCard card;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final n = card.views.length;
    final total = (card.block['positions'] as List).length;
    return CardPaper(
      label: n == 1 ? 'One view' : '$n views',
      children: [
        if (card.lead != null) _Lead(card.lead!),
        Text(
          card.block['question'] as String,
          style: TextStyle(
            fontSize: 19,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 14),
        for (final v in card.views)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              heldByText(v.groups),
              style: TextStyle(fontSize: 15, height: 1.4, color: c.body),
            ),
          ),
        if (n < total)
          Text(
            'You chose to see only your own school. $total views are in the lesson.',
            style: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
          ),
        if (total > 1) SideBySideButton(card: card, section: section),
      ],
    );
  }
}

/// Opens the whole comparison, as the lesson page shows it.
class SideBySideButton extends StatelessWidget {
  const SideBySideButton({
    super.key,
    required this.card,
    required this.section,
  });

  final DisagreementCard card;
  final Section section;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: section.inkIn(context),
      ),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            backgroundColor: section.tintIn(context),
            appBar: AppBar(title: const Text('All views')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LessonBlock(
                  block: card.block,
                  section: section,
                  track: TrackScope.of(context),
                  content: ContentScope.of(context),
                ),
              ],
            ),
          ),
        ),
      ),
      icon: const Icon(Icons.view_agenda_outlined, size: 18),
      label: const Text('All views on one page'),
    ),
  );
}

class _View extends StatelessWidget {
  const _View({
    required this.card,
    required this.section,
    required this.content,
  });

  final ViewCard card;
  final Section section;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final p = card.view.position;
    final views = card.of.views;
    final yours = card.view.score > 0 && card.view.score == views.first.score;
    return CardPaper(
      label: 'View ${card.index} of ${views.length}',
      children: [
        Text(
          card.of.block['question'] as String,
          style: TextStyle(fontSize: 14, height: 1.4, color: c.muted),
        ),
        const SizedBox(height: 12),
        Text(
          heldByText(card.view.groups) + (yours ? ' (your path)' : ''),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: section.inkIn(context),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          p['position'] as String,
          style: TextStyle(fontSize: 16, height: 1.5, color: c.ink),
        ),
        if (p['reasoning'] != null) ...[
          const SizedBox(height: 10),
          Text(
            p['reasoning'] as String,
            style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
          ),
        ],
        SourcesFold(
          sources: ((p['evidence'] as List?) ?? const [])
              .cast<Map<String, dynamic>>(),
          section: section,
        ),
        if (views.length > 1) SideBySideButton(card: card.of, section: section),
      ],
    );
  }
}
