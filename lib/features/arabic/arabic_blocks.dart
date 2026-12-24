import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../../widgets/whole_words.dart';
import '../tracing/trace_screen.dart';

/// The blocks that only the Arabic lessons use: `letters`, `words`, `table` and `reading`.
/// In all of them Arabic, transliteration and English sit on separate lines.

/// Vowel signs and the other marks written above or below letters.
final _marks = RegExp('[\u064b-\u0652\u0670]');

/// [text] as most Arabic books print it, without the vowel signs.
String withoutVowels(String text) => text.replaceAll(_marks, '');

/// The invisible sign that makes a letter take the shape it has beside another letter.
const _join = '\u200d';

/// The shapes a letter takes inside a word. Letters that never join the letter after them
/// have only two.
({String start, String? middle, String end}) letterShapes(
  String letter, {
  required bool joins,
}) => (
  start: joins ? '$letter$_join' : letter,
  middle: joins ? '$_join$letter$_join' : null,
  end: '$_join$letter',
);

class ArabicBlockCard extends StatelessWidget {
  const ArabicBlockCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.of(context).ink,
      ),
    ),
  );
}

TextStyle _translitStyle(BuildContext context, [double size = 14]) => TextStyle(
  fontSize: size,
  fontStyle: FontStyle.italic,
  color: AppColors.of(context).body,
);

TextStyle _meaningStyle(BuildContext context, [double size = 14]) =>
    TextStyle(fontSize: size, height: 1.4, color: AppColors.of(context).ink);

TextStyle _noteStyle(BuildContext context) =>
    TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.of(context).muted);

/// Letters to learn: a card each, or with `grid` small tiles that open one card at a time.
class LettersBlock extends StatefulWidget {
  const LettersBlock({super.key, required this.block, required this.color});

  final Map<String, dynamic> block;
  final Color color;

  @override
  State<LettersBlock> createState() => _LettersBlockState();
}

class _LettersBlockState extends State<LettersBlock> {
  static const _tileWidth = 72.0;
  static const _gap = 6.0;

  final _card = GlobalKey();
  int? _open;

  void _trace(List<Map<String, dynamic>> letters, int first) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              TraceScreen(letters: letters, first: first, color: widget.color),
        ),
      );

  void _tap(int i) {
    setState(() => _open = _open == i ? null : i);
    if (_open == null) return;
    // The new card can be below the screen, or above it once the card before it closes.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _bringIn(ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      await _bringIn(ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    });
  }

  Future<void> _bringIn(ScrollPositionAlignmentPolicy policy) async {
    final card = _card.currentContext;
    if (card == null || !card.mounted) return;
    await Scrollable.ensureVisible(
      card,
      duration: MediaQuery.disableAnimationsOf(card)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      alignmentPolicy: policy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final letters = (widget.block['letters'] as List)
        .cast<Map<String, dynamic>>();
    if (widget.block['grid'] != true) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, l) in letters.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _LetterCard(letter: l, onTrace: () => _trace(letters, i)),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final tile = MediaQuery.textScalerOf(context).scale(_tileWidth);
        final columns = max(1, (box.maxWidth + _gap) ~/ (tile + _gap));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < letters.length; start += columns) ...[
              if (start > 0) const SizedBox(height: _gap),
              Row(
                textDirection: TextDirection.rtl,
                spacing: _gap,
                children: [
                  for (var i = start; i < start + columns; i++)
                    Expanded(
                      child: i < letters.length
                          ? _LetterTile(
                              letter: letters[i],
                              open: _open == i,
                              onTap: () => _tap(i),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
              // The card opens right under the row of its letter.
              if (_open != null && _open! ~/ columns == start ~/ columns) ...[
                const SizedBox(height: _gap),
                Semantics(
                  key: _card,
                  liveRegion: true,
                  child: _LetterCard(
                    letter: letters[_open!],
                    onTrace: () => _trace(letters, _open!),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.letter,
    required this.open,
    required this.onTap,
  });

  final Map<String, dynamic> letter;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: open,
      child: Material(
        color: open ? c.subtle : c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: open ? c.muted : c.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ArabicText(
                    letter['letter'] as String,
                    fontSize: 28,
                    height: 1.6,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    letter['name'] as String,
                    style: _translitStyle(context, 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.letter, required this.onTrace});

  final Map<String, dynamic> letter;
  final VoidCallback onTrace;

  @override
  Widget build(BuildContext context) {
    final joins = letter['joins'] as bool? ?? true;
    final glyph = letter['letter'] as String;
    final shapes = letterShapes(glyph, joins: joins);
    return ArabicBlockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      letter['name'] as String,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.of(context).ink,
                      ),
                    ),
                    Text(
                      'written ${letter['transliteration']}',
                      style: _translitStyle(context),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      letter['sound'] as String,
                      style: _meaningStyle(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: arabicTileWidth,
                child: ArabicText(
                  glyph,
                  fontSize: 40,
                  height: 1.6,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Right to left, as in a word: the start is on the right.
              _Shape(shapes.end, 'at the end'),
              if (shapes.middle != null)
                _Shape(shapes.middle!, 'in the middle'),
              _Shape(shapes.start, 'at the start'),
            ],
          ),
          if (!joins)
            Text(
              'Never joins the letter after it.',
              textAlign: TextAlign.center,
              style: _noteStyle(context),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onTrace,
              icon: const Icon(Icons.gesture),
              label: const Text('Trace it with your finger'),
            ),
          ),
        ],
      ),
    );
  }
}

const arabicTileWidth = 84.0;

class _Shape extends StatelessWidget {
  const _Shape(this.text, this.label);

  final String text;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        ArabicText(
          text,
          fontSize: 28,
          height: 1.6,
          textAlign: TextAlign.center,
        ),
        Text(label, textAlign: TextAlign.center, style: _noteStyle(context)),
      ],
    ),
  );
}

/// A list of words, each with its transliteration and meaning under it.
class WordsBlock extends StatelessWidget {
  const WordsBlock({super.key, required this.block});

  final Map<String, dynamic> block;

  @override
  Widget build(BuildContext context) {
    final words = (block['words'] as List).cast<Map<String, dynamic>>();
    return ArabicBlockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (block['title'] != null) _Title(block['title'] as String),
          for (final (i, w) in words.indexed) ...[
            if (i > 0) const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (w['label'] != null || w['ref'] != null)
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12, right: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (w['label'] != null)
                            WholeWords(
                              w['label'] as String,
                              style: _meaningStyle(
                                context,
                                13,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          if (w['ref'] != null)
                            WholeWords(
                              'Quran ${w['ref']}',
                              style: _noteStyle(context),
                            ),
                        ],
                      ),
                    ),
                  ),
                Expanded(flex: 5, child: _Word(word: w)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Arabic, transliteration, meaning and note under each other, right aligned.
class _Word extends StatelessWidget {
  const _Word({required this.word, this.center = false});

  final Map<String, dynamic> word;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? TextAlign.center : TextAlign.right;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWords.arabic(
          word['arabic'] as String,
          fontSize: center ? 22 : 26,
          height: 1.7,
          textAlign: align,
        ),
        WholeWords(
          word['transliteration'] as String,
          textAlign: align,
          style: _translitStyle(context, center ? 13 : 14),
        ),
        if (word['translation'] != null)
          WholeWords(
            word['translation'] as String,
            textAlign: align,
            style: _meaningStyle(context, center ? 13 : 14),
          ),
        if (word['note'] != null)
          WholeWords(
            word['note'] as String,
            textAlign: align,
            style: _noteStyle(context),
          ),
      ],
    );
  }
}

/// A grammar table of two or three columns. Each row's label stands above its cells, so
/// the table fits a narrow phone.
class TableBlock extends StatelessWidget {
  const TableBlock({super.key, required this.block});

  final Map<String, dynamic> block;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final columns = (block['columns'] as List).cast<String>();
    final rows = (block['rows'] as List).cast<Map<String, dynamic>>();
    return ArabicBlockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (block['title'] != null) _Title(block['title'] as String),
          Row(
            children: [
              for (final name in columns)
                Expanded(
                  child: WholeWords(
                    name,
                    textAlign: TextAlign.center,
                    style: _meaningStyle(
                      context,
                      13,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          for (final row in rows) ...[
            const SizedBox(height: 8),
            if (row['label'] != null)
              Container(
                color: c.subtle,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  row['label'] as String,
                  textAlign: TextAlign.center,
                  style: _noteStyle(context).copyWith(color: c.body),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final cell
                    in (row['cells'] as List).cast<Map<String, dynamic>>())
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _Word(word: cell, center: true),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A real passage to read word by word: tap a word for its sound, meaning and grammar.
/// The vowels can be hidden, and the translation stays closed until the learner opens it.
class ReadingBlock extends StatefulWidget {
  const ReadingBlock({
    super.key,
    required this.block,
    required this.content,
    required this.color,
  });

  final Map<String, dynamic> block;
  final ContentRepository content;
  final Color color;

  @override
  State<ReadingBlock> createState() => _ReadingBlockState();
}

class _ReadingBlockState extends State<ReadingBlock> {
  int? _open;
  bool _vowels = true;
  bool _meaning = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final block = widget.block;
    final words = (block['words'] as List).cast<Map<String, dynamic>>();
    final source = block['source'] as Map<String, dynamic>;
    final accent = c.readable(widget.color);
    return ArabicBlockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(block['title'] as String? ?? 'Read it word by word'),
          Text(
            citationLabel(source, widget.content),
            style: _noteStyle(context).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            textDirection: TextDirection.rtl,
            spacing: 2,
            runSpacing: 4,
            children: [
              for (final (i, w) in words.indexed)
                Semantics(
                  button: true,
                  selected: _open == i,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _open = _open == i ? null : i),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 32,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: _open == i
                            ? widget.color.withValues(alpha: 0.12)
                            : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ArabicText(
                        _vowels
                            ? w['arabic'] as String
                            : withoutVowels(w['arabic'] as String),
                        fontSize: 27,
                        height: 1.7,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_open == null)
            Text(
              'Try to read it first. Then tap a word to check it.',
              style: _noteStyle(context),
            )
          else
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.subtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _Word(word: words[_open!]),
              ),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: accent),
                onPressed: () => setState(() => _vowels = !_vowels),
                icon: Icon(
                  _vowels ? Icons.visibility_off_outlined : Icons.visibility,
                  size: 18,
                ),
                label: Text(_vowels ? 'Hide the vowels' : 'Show the vowels'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: accent),
                onPressed: () => setState(() => _meaning = !_meaning),
                icon: Icon(
                  _meaning ? Icons.expand_less : Icons.translate,
                  size: 18,
                ),
                label: Text(
                  _meaning ? 'Hide the translation' : 'Show the translation',
                ),
              ),
            ],
          ),
          if (_meaning) ...[
            if (block['transliteration'] != null) ...[
              Text(
                block['transliteration'] as String,
                style: _translitStyle(context, 15),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              block['translation'] as String,
              style: _meaningStyle(context, 15),
            ),
          ],
          if (source['url'] is String)
            OpenPageLink(url: source['url'] as String),
        ],
      ),
    );
  }
}
