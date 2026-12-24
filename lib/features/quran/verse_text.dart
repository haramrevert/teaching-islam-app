import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/whole_words.dart';
import '../memorize/mushaf.dart';
import '../memorize/verse_view.dart';

/// The English of the Quran that the app shows, named under every verse.
const quranTranslationName = 'English: Pickthall, 1930';

/// The verses a lesson points to, for example 2:30 or 2:30-39: each in Arabic, how it
/// sounds, and English, on lines of their own. A long passage starts folded.
class VerseText extends StatefulWidget {
  const VerseText({super.key, required this.surah, required this.ayah});

  final int surah;

  /// One verse or a range: '30' or '30-39'.
  final String ayah;

  /// The most verses shown before the learner asks for the rest.
  static const atFirst = 3;

  @override
  State<VerseText> createState() => _VerseTextState();
}

class _VerseTextState extends State<VerseText> {
  late bool _all;

  /// Under this name the page remembers that the passage was opened. Without it the passage
  /// folds again when the learner scrolls far away and comes back.
  String get _name => 'verses ${widget.surah}:${widget.ayah}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final kept = PageStorage.maybeOf(context);
    _all = kept?.readState(context, identifier: _name) == true;
  }

  void _showAll() {
    PageStorage.maybeOf(context)?.writeState(context, true, identifier: _name);
    setState(() => _all = true);
  }

  @override
  Widget build(BuildContext context) {
    final mushaf = MushafScope.maybeOf(context);
    if (mushaf == null) return const SizedBox.shrink();
    if (mushaf.isLoaded) return _verses(context, mushaf);
    return FutureBuilder<void>(
      future: mushaf.load(),
      builder: (context, snapshot) => mushaf.isLoaded
          ? _verses(context, mushaf)
          : _small(
              context,
              snapshot.hasError
                  ? 'The verse could not be opened.'
                  : 'Opening the verse…',
            ),
    );
  }

  Widget _small(BuildContext context, String text) => Text(
    text,
    style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
  );

  Widget _verses(BuildContext context, Mushaf mushaf) {
    final ends = widget.ayah.split('-').map((n) => int.parse(n.trim()));
    final verses = [
      for (final v in mushaf.sura(widget.surah))
        if (v.number >= ends.first && v.number <= ends.last) v,
    ];
    // One verse is never left over behind a button.
    final folded = !_all && verses.length > VerseText.atFirst + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final v in folded ? verses.take(VerseText.atFirst) : verses) ...[
          if (verses.length > 1) _small(context, 'Verse ${v.number}'),
          QuranText(v.arabic, fontSize: 24),
          const SizedBox(height: 6),
          WholeWords(v.transliteration, style: spokenStyle(context)),
          const SizedBox(height: 6),
          Text(v.english, style: englishStyle(context)),
          const SizedBox(height: 14),
        ],
        if (folded)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.of(context).link,
              ),
              onPressed: _showAll,
              child: Text('Show all ${verses.length} verses'),
            ),
          ),
        _small(context, quranTranslationName),
      ],
    );
  }
}
