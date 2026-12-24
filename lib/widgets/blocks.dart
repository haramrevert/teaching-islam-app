import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content_repository.dart';
import '../features/arabic/arabic_blocks.dart';
import '../features/library/library.dart';
import '../features/people/name_text.dart';
import '../features/people/person_sheet.dart';
import '../features/reading/reading_prefs.dart';
import '../models/content.dart';
import '../state/track.dart';
import '../theme/app_colors.dart';

/// Display names for tradition, madhab and aqeedah ids.
const groupNames = {
  'sunni': 'Sunni',
  'twelver': 'Twelver Shia',
  'zaydi': 'Zaydi',
  'ismaili': "Isma'ili",
  'ibadi': 'Ibadi',
  'hanafi': 'Hanafi',
  'maliki': 'Maliki',
  'shafii': "Shafi'i",
  'hanbali': 'Hanbali',
  'zahiri': 'Zahiri',
  'non-madhhab': 'no single madhab',
  'jafari': "Ja'fari",
  'ashari': "Ash'ari",
  'maturidi': 'Maturidi',
  'athari': 'Athari',
  'mutazili': "Mu'tazili",
  'all': 'All',
};

/// Renders one lesson block by its `type`.
class LessonBlock extends StatelessWidget {
  const LessonBlock({
    super.key,
    required this.block,
    required this.section,
    required this.track,
    required this.content,
  });

  final Map<String, dynamic> block;
  final Section section;
  final Track track;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    return switch (block['type']) {
      'text' => _withSources(
        RichMarkdown(block['markdown'] as String),
        block,
        content,
      ),
      'arabic' => _withSources(
        _card(ArabicTriad(phrase: block['phrase'] as Map<String, dynamic>)),
        block,
        content,
      ),
      'quran' => _QuranRef(
        block: block,
        quranColor: content.section('quran').color,
      ),
      'hadith' => _Hadith(
        block: block,
        hadithColor: content.section('hadith-collections').color,
        content: content,
      ),
      'positions' => _Positions(
        block: block,
        section: section,
        track: track,
        content: content,
      ),
      'consistencyNote' => _ConsistencyNote(block: block, content: content),
      'note' => _Note(block: block, content: content),
      'libraryLink' => _LibraryLink(
        block: block,
        color: content.section('library').color,
        content: content,
      ),
      'letters' => LettersBlock(block: block),
      'words' => _withSources(WordsBlock(block: block), block, content),
      'table' => _withSources(TableBlock(block: block), block, content),
      'reading' => ReadingBlock(
        block: block,
        content: content,
        color: section.color,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// A block followed by the quotations it rests on, if it lists any.
Widget _withSources(
  Widget child,
  Map<String, dynamic> block,
  ContentRepository content,
) {
  final sources = ((block['sources'] as List?) ?? const [])
      .cast<Map<String, dynamic>>();
  if (sources.isEmpty) return child;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      child,
      for (final c in sources) ...[
        const SizedBox(height: 10),
        CitationView(citation: c, content: content),
      ],
    ],
  );
}

/// One line naming where a claim comes from, e.g. "al-Nawawi (d. 676 AH), Minhaj al-Talibin, 1/10".
String citationLabel(Map<String, dynamic> c, ContentRepository content) {
  String where() {
    final volume = c['volume'] as String?;
    final page = c['page'] as String?;
    if (page == null) return volume == null ? '' : 'vol. $volume';
    if (page.startsWith('§')) return page;
    return volume == null ? 'p. $page' : '$volume/$page';
  }

  switch (c['kind']) {
    case 'quran':
      return 'Quran ${c['surah']}:${c['ayah']}';
    case 'hadith':
      final id = c['collection'] as String? ?? '';
      final name = content.books[id]?.title ?? id;
      return [name, c['number']].whereType<String>().join(' ');
    case 'book':
      final id = c['book'] as String? ?? '';
      final book = content.books[id];
      final head = book == null
          ? id
          : '${book.author}${book.died == null ? '' : ' (d. ${book.died} AH)'}, ${book.title}';
      final w = where();
      return w.isEmpty ? head : '$head, $w';
    default:
      return c['url'] as String? ?? '';
  }
}

final _arabic = RegExp(r'\p{Script=Arabic}', unicode: true);

final _latin = RegExp(r'\p{Script=Latin}', unicode: true);

/// Whether [text] is Arabic script, and not English with an Arabic word in it.
bool isArabic(String text) => _arabic.hasMatch(text) && !_latin.hasMatch(text);

/// A source line, then the quotation in Arabic, its transliteration if given,
/// and its English translation, each on its own line.
class CitationView extends StatelessWidget {
  const CitationView({
    super.key,
    required this.citation,
    required this.content,
  });

  final Map<String, dynamic> citation;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    final quote = citation['quote'] as String?;
    final translit = citation['quoteTransliteration'] as String?;
    final translation = citation['quoteTranslation'] as String?;
    final book = content.books[citation['book'] ?? citation['collection']];
    final edition = citation['edition'] as String? ?? book?.edition;
    final url = citation['url'] as String? ?? book?.url;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.of(context).subtle,
        borderRadius: BorderRadius.circular(10),
        border: const Border(
          left: BorderSide(color: Color(0xFF94A3B8), width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            citationLabel(citation, content),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).muted,
            ),
          ),
          if (quote != null && edition != null)
            Text(
              edition,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.of(context).muted,
              ),
            ),
          if (quote != null) ...[
            const SizedBox(height: 8),
            if (isArabic(quote))
              ArabicText(quote, fontSize: 19, height: 1.9)
            else
              Text(
                quote,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.of(context).ink,
                ),
              ),
          ],
          if (translit != null) ...[
            const SizedBox(height: 6),
            Text(
              translit,
              style: TextStyle(
                fontSize: 14,
                fontStyle: FontStyle.italic,
                color: AppColors.of(context).body,
              ),
            ),
          ],
          if (translation != null) ...[
            const SizedBox(height: 6),
            // A translation may set a book title in *italics*, like lesson text.
            Text.rich(
              TextSpan(children: RichMarkdown.spans(translation)),
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.of(context).ink,
              ),
            ),
          ],
          if (url != null) OpenPageLink(url: url),
        ],
      ),
    );
  }
}

/// A small "Open page" link that opens a source page in the browser.
class OpenPageLink extends StatelessWidget {
  const OpenPageLink({
    super.key,
    required this.url,
    this.label = 'Open page',
    this.showHost = true,
  });

  final String url;
  final String label;

  /// Whether to say which website the link opens.
  final bool showHost;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        link: true,
        hint: showHost ? uri.host : null,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            foregroundColor: AppColors.of(context).link,
          ),
          onPressed: () async {
            final ok = await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            if (!ok && context.mounted) {
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                SnackBar(
                  content: Text(
                    'Could not open ${showHost ? url : 'the link'}',
                  ),
                ),
              );
            }
          },
          icon: const Icon(Icons.open_in_new, size: 16),
          label: showHost
              ? _LabelWithHost(
                  label: label,
                  host: uri.host.replaceFirst('www.', ''),
                )
              : Text(label, style: const TextStyle(fontSize: 13)),
        ),
      ),
    );
  }
}

/// "Open page · example.org" on one line. A website name too long for the
/// line goes on a line of its own and shrinks to fit, so that it is never
/// split in the middle (large text on a small phone).
class _LabelWithHost extends StatelessWidget {
  const _LabelWithHost({required this.label, required this.host});

  final String label;
  final String host;

  static const _style = TextStyle(fontSize: 13);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(
          text: host,
          style: DefaultTextStyle.of(context).style.merge(_style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final fits = painter.width <= constraints.maxWidth;
      painter.dispose();
      if (fits) return Text('$label · $host', style: _style);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label ·', style: _style),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(host, style: _style, maxLines: 1),
          ),
        ],
      );
    },
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.block, required this.content});

  final Map<String, dynamic> block;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    if (block['kind'] == 'myth') return _myth(context);
    final (label, color, tint) = switch (block['kind']) {
      'disputed' => (
        'Disputed',
        const Color(0xFF9F1239),
        const Color(0xFFFFF1F2),
      ),
      'historical' => (
        'Background',
        const Color(0xFF7C2D12),
        const Color(0xFFFFF7ED),
      ),
      _ => ('Tip', const Color(0xFF155E75), const Color(0xFFECFEFF)),
    };
    return _card(
      _withSources(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.of(context).readable(color, tint),
              ),
            ),
            const SizedBox(height: 4),
            RichMarkdown(block['markdown'] as String),
          ],
        ),
        block,
        content,
      ),
      border: color.withValues(alpha: 0.35),
      color: AppColors.of(context).tint(color, tint),
    );
  }

  /// A "You may have heard..." box: the common claim, then what the
  /// sources say, then the sources themselves.
  Widget _myth(BuildContext context) {
    const color = Color(0xFF3730A3);
    const tint = Color(0xFFEEF2FF);
    final colors = AppColors.of(context);
    final heading = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: colors.readable(color, tint),
    );
    return _card(
      _withSources(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('You may have heard…', style: heading),
            const SizedBox(height: 4),
            Text(
              '“${block['claim'] as String? ?? ''}”',
              style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 12),
            Text('What the sources say', style: heading),
            const SizedBox(height: 4),
            RichMarkdown(block['markdown'] as String),
          ],
        ),
        block,
        content,
      ),
      border: color.withValues(alpha: 0.35),
      color: colors.tint(color, tint),
    );
  }
}

Widget _card(Widget child, {Color? border, Color? color}) => Builder(
  builder: (context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border ?? c.line),
      ),
      child: child,
    );
  },
);

Widget _pill(String text, Color color, Color tint) => Builder(
  builder: (context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: c.tint(color, tint),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.readable(color, tint),
        ),
      ),
    );
  },
);

/// Minimal markdown: paragraphs, `## ` headings, `- ` list items, **bold** and *italic*.
/// Names that have a card (people.json) can be tapped at their first mention.
class RichMarkdown extends StatefulWidget {
  const RichMarkdown(this.source, {super.key, this.scale = 1});

  final String source;

  /// Makes the text larger than on a lesson page, for a card with little on it.
  final double scale;

  static final _inline = RegExp(
    r'\*\*(.+?)\*\*|(?<![\w*])\*(?=\S)(.+?)(?<=\S)\*(?![\w*])',
  );

  /// Splits one paragraph into bold, italic and plain runs.
  static List<InlineSpan> spans(String text) {
    final out = <InlineSpan>[];
    var at = 0;
    for (final m in _inline.allMatches(text)) {
      if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
      final bold = m.group(1);
      out.add(
        bold != null
            ? TextSpan(
                children: spans(bold),
                style: const TextStyle(fontWeight: FontWeight.w700),
              )
            : TextSpan(
                text: m.group(2),
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
      );
      at = m.end;
    }
    if (at < text.length) out.add(TextSpan(text: text.substring(at)));
    return out;
  }

  @override
  State<RichMarkdown> createState() => _RichMarkdownState();
}

class _RichMarkdownState extends State<RichMarkdown> with NameLinks {
  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    List<InlineSpan> spans(String text) =>
        linkNames(RichMarkdown.spans(text), seen);
    final base = TextStyle(
      fontSize: 15 * widget.scale,
      height: 1.55,
      color: AppColors.of(context).ink,
    );
    final paragraphs = widget.source.split(RegExp(r'\n\s*\n'));
    final children = <Widget>[];
    for (final raw in paragraphs) {
      final para = raw.trim();
      if (para.isEmpty) continue;
      if (children.isNotEmpty) children.add(const SizedBox(height: 10));
      if (para.startsWith('## ') || para.startsWith('### ')) {
        children.add(
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                children: RichMarkdown.spans(
                  para.replaceFirst(RegExp(r'^#+ '), ''),
                ),
              ),
              style: base.copyWith(
                fontSize: 17 * widget.scale,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        );
        continue;
      }
      final lines = para.split('\n');
      if (lines.every((l) => l.trimLeft().startsWith('- '))) {
        for (final l in lines) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: base),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: spans(l.trimLeft().substring(2))),
                      style: base,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        continue;
      }
      children.add(Text.rich(TextSpan(children: spans(para)), style: base));
    }
    if (children.length == 1) return children.single;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// Arabic text, right to left, tagged as Arabic so that screen readers
/// (TalkBack) read it with an Arabic voice rather than an English one.
/// Arabic script; its size follows the learner's Arabic size setting (Settings > Reading).
class ArabicText extends StatelessWidget {
  const ArabicText(
    this.text, {
    super.key,
    this.fontSize = 19,
    this.height = 1.9,
    this.textAlign = TextAlign.right,
  });

  final String text;
  final double fontSize;
  final double height;
  final TextAlign textAlign;

  static const locale = Locale('ar');

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(text: text, locale: locale),
    locale: locale,
    textDirection: TextDirection.rtl,
    textAlign: textAlign,
    style: TextStyle(
      fontFamily: 'NotoNaskhArabic',
      // Arabic letters join, so the spacing setting never applies.
      letterSpacing: 0,
      wordSpacing: 0,
      fontSize: arabicSize(context, fontSize),
      height: height,
      color: AppColors.of(context).ink,
    ),
  );
}

/// Arabic, transliteration and English, each on its own line.
class ArabicTriad extends StatelessWidget {
  const ArabicTriad({super.key, required this.phrase});

  final Map<String, dynamic> phrase;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArabicText(phrase['arabic'] as String, fontSize: 26, height: 1.8),
        const SizedBox(height: 8),
        Text(
          phrase['transliteration'] as String,
          style: TextStyle(
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: AppColors.of(context).body,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          phrase['translation'] as String,
          style: TextStyle(fontSize: 15, color: AppColors.of(context).ink),
        ),
      ],
    );
  }
}

class _QuranRef extends StatelessWidget {
  const _QuranRef({required this.block, required this.quranColor});

  final Map<String, dynamic> block;
  final Color quranColor;

  @override
  Widget build(BuildContext context) {
    final comment = block['comment'] as String?;
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _pill(
            'Quran ${block['surah']}:${block['ayah']}',
            quranColor,
            const Color(0xFFE6F4EF),
          ),
          if (comment != null) ...[
            const SizedBox(height: 10),
            Text(
              comment,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.of(context).ink,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'The verse text and word-by-word study will appear here once the Quran data is added.',
            style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
          ),
        ],
      ),
    );
  }
}

class _Hadith extends StatelessWidget {
  const _Hadith({
    required this.block,
    required this.hadithColor,
    required this.content,
  });

  final Map<String, dynamic> block;
  final Color hadithColor;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    final source = block['source'] as Map<String, dynamic>;
    final gradings = (block['gradings'] as List).cast<Map<String, dynamic>>();
    final accepted = ((block['acceptedBy'] as List?) ?? const [])
        .cast<String>();
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _pill(
            'Hadith · ${citationLabel(source, content)}',
            hadithColor,
            const Color(0xFFFDF1E4),
          ),
          const SizedBox(height: 12),
          ArabicTriad(phrase: block['text'] as Map<String, dynamic>),
          const SizedBox(height: 12),
          if (block['narrator'] != null)
            Text(
              'Narrated by ${block['narrator']}',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          for (final g in gradings)
            Text(
              'Graded ${g['grade']} by ${displayName(g['by'] as String)}',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          if (accepted.isNotEmpty)
            Text(
              'Collection accepted by: ${accepted.map((a) => groupNames[a] ?? displayName(a)).join(', ')}',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          if (source['url'] is String)
            OpenPageLink(url: source['url'] as String),
        ],
      ),
    );
  }
}

class _Positions extends StatefulWidget {
  const _Positions({
    required this.block,
    required this.section,
    required this.track,
    required this.content,
  });

  final Map<String, dynamic> block;
  final Section section;
  final Track track;
  final ContentRepository content;

  @override
  State<_Positions> createState() => _PositionsState();
}

class _PositionsState extends State<_Positions> {
  bool _showOthers = false;
  final Set<int> _open = {};

  String _who(List<Group> groups) => groups
      .map(
        (g) => [
          g.tradition,
          g.madhab,
          g.aqeedah,
          g.label,
        ].whereType<String>().map((v) => groupNames[v] ?? v).join(' · '),
      )
      .join(', ');

  List<Widget> _evidence(Map<String, dynamic> p, int key) {
    final evidence = ((p['evidence'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    if (evidence.isEmpty) return const [];
    final quoted = evidence.where((c) => c['quote'] != null).length;
    final open = _open.contains(key);
    if (quoted == 0) {
      return [
        const SizedBox(height: 4),
        Text(
          'Source: ${evidence.map((c) => citationLabel(c, widget.content)).join('; ')}',
          style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
        ),
        for (final url in {
          for (final c in evidence)
            if ((c['url'] ??
                    widget.content.books[c['book'] ?? c['collection']]?.url)
                case final String u)
              u,
        })
          OpenPageLink(url: url),
      ];
    }
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: widget.section.inkIn(context),
          ),
          onPressed: () =>
              setState(() => open ? _open.remove(key) : _open.add(key)),
          icon: Icon(
            open ? Icons.expand_less : Icons.menu_book_outlined,
            size: 18,
          ),
          label: Text(
            open ? 'Hide the texts' : 'Read the texts (${evidence.length})',
          ),
        ),
      ),
      if (open)
        for (final c in evidence)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CitationView(citation: c, content: widget.content),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final track = widget.track;
    final all =
        (widget.block['positions'] as List).cast<Map<String, dynamic>>().map((
          p,
        ) {
          final groups = (p['heldBy'] as List)
              .map((g) => Group.fromJson(g as Map<String, dynamic>))
              .toList();
          final score = groups
              .map(track.matchScore)
              .fold<int>(0, (a, b) => a > b ? a : b);
          return (p: p, groups: groups, score: score, key: identityHashCode(p));
        }).toList()..sort((a, b) => b.score.compareTo(a.score));

    final best = all.isEmpty ? 0 : all.first.score;

    // "Only my school": keep the positions of the learner's own madhab or aqeedah,
    // unless none of them matches, in which case everything is shown.
    final mine = all.where((e) => e.score >= 2).toList();
    final hiding = track.onlyMine && mine.isNotEmpty && !_showOthers;
    final shown = hiding ? mine : all;
    final hidden = all.length - shown.length;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: section.tintIn(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.of(context).wash(section.color),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Text(
              widget.block['question'] as String,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: section.inkIn(context),
              ),
            ),
          ),
          for (final (i, e) in shown.indexed)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(
                        top: BorderSide(color: AppColors.of(context).line),
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _who(e.groups) +
                        (e.score > 0 && e.score == best ? ' (your path)' : ''),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context).ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  NameText(
                    e.p['position'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.of(context).ink,
                    ),
                  ),
                  if (e.p['reasoning'] != null) ...[
                    const SizedBox(height: 4),
                    NameText(
                      e.p['reasoning'] as String,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.of(context).muted,
                      ),
                    ),
                  ],
                  ..._evidence(e.p, e.key),
                ],
              ),
            ),
          if (hiding || (track.onlyMine && _showOthers && mine.isNotEmpty))
            TextButton(
              onPressed: () => setState(() => _showOthers = !_showOthers),
              child: Text(
                hiding ? 'Show other views ($hidden)' : 'Show only my school',
              ),
            ),
        ],
      ),
    );
  }
}

/// Only rendered when a lesson actually contains a flag. Shows the scholar, the standard
/// he applies, where he applies it and where he does not, each with its sources. If he
/// gives a reason for the difference (statedException), that is reported instead of a flag.
class _ConsistencyNote extends StatefulWidget {
  const _ConsistencyNote({required this.block, required this.content});

  final Map<String, dynamic> block;
  final ContentRepository content;

  @override
  State<_ConsistencyNote> createState() => _ConsistencyNoteState();
}

class _ConsistencyNoteState extends State<_ConsistencyNote> {
  bool _open = false;

  static const _brownBase = Color(0xFF713F12);
  static const _amberTint = Color(0xFFFFF7E6);

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final raw = block['scholar'] as String? ?? '';
    final scholar = RegExp(r'^[a-z0-9-]+$').hasMatch(raw)
        ? displayName(raw)
        : raw;
    final exception = block['statedException'] as Map<String, dynamic>?;
    final parts =
        [
              ('Standard', block['standard']),
              ('Applied to', block['appliedTo']),
              ('Not applied to', block['notAppliedTo']),
              if (exception != null) ('His stated reason', exception),
            ]
            .where((p) => p.$2 is Map<String, dynamic>)
            .map((p) => (p.$1, p.$2 as Map<String, dynamic>))
            .toList();
    final sources = [
      for (final p in parts)
        ...((p.$2['sources'] as List?) ?? const [])
            .cast<Map<String, dynamic>>(),
    ];
    final colors = AppColors.of(context);
    final brown = colors.readable(_brownBase, _amberTint);
    final style = TextStyle(fontSize: 14, height: 1.5, color: brown);
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            exception == null
                ? 'Consistency note'
                : 'A difference with a stated reason',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: brown,
            ),
          ),
          if (scholar.isNotEmpty)
            Text(
              scholar,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: brown,
              ),
            ),
          const SizedBox(height: 6),
          for (final (label, part) in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    ...RichMarkdown.spans(part['text'] as String? ?? ''),
                  ],
                ),
                style: style,
              ),
            ),
          if (sources.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: brown,
                ),
                onPressed: () => setState(() => _open = !_open),
                icon: Icon(
                  _open ? Icons.expand_less : Icons.menu_book_outlined,
                  size: 18,
                ),
                label: Text(
                  _open
                      ? 'Hide the texts'
                      : 'Read the texts (${sources.length})',
                ),
              ),
            ),
            if (_open)
              for (final c in sources)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CitationView(citation: c, content: widget.content),
                ),
          ],
        ],
      ),
      border: const Color(0xFFF2C46D),
      color: colors.tint(const Color(0xFFD97706), _amberTint),
    );
  }
}

class _LibraryLink extends StatelessWidget {
  const _LibraryLink({
    required this.block,
    required this.color,
    required this.content,
  });

  final Map<String, dynamic> block;
  final Color color;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    final ref = (block['ref'] as String).split(':');
    final isBook = ref.first == 'book';
    final name = isBook
        ? content.books[ref.last]?.title ?? displayName(ref.last)
        : content.people.byId[ref.last]?.name ?? displayName(ref.last);
    final VoidCallback? open = isBook
        ? (content.books.containsKey(ref.last)
              ? () => openBook(context, ref.last)
              : null)
        : (content.people.byId.containsKey(ref.last)
              ? () => showPerson(context, ref.last)
              : null);
    final card = _card(
      Row(
        children: [
          Icon(
            isBook ? Icons.menu_book : Icons.person,
            color: AppColors.of(context).readable(color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Library: $name',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.of(context).readable(color),
                  ),
                ),
                if (block['why'] != null)
                  Text(
                    block['why'] as String,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.of(context).muted,
                    ),
                  ),
                Text(
                  open == null
                      ? 'Profile coming soon.'
                      : isBook
                      ? 'Open the book record'
                      : 'See who this is',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.of(context).muted,
                  ),
                ),
              ],
            ),
          ),
          if (open != null)
            Icon(
              Icons.chevron_right,
              color: AppColors.of(context).readable(color),
            ),
        ],
      ),
    );
    return open == null ? card : InkWell(onTap: open, child: card);
  }
}
