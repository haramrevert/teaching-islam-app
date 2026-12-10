import 'package:material_ui/material_ui.dart';

import '../data/content_repository.dart';
import '../models/content.dart';
import '../state/track.dart';

const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF475569);
const _border = Color(0xFFE2E8F0);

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
      'text' => RichMarkdown(block['markdown'] as String),
      'arabic' => _card(ArabicTriad(phrase: block['phrase'] as Map<String, dynamic>)),
      'quran' => _QuranRef(block: block, quranColor: content.section('quran').color),
      'hadith' => _Hadith(block: block, hadithColor: content.section('hadith-collections').color),
      'positions' => _Positions(block: block, section: section, track: track),
      'consistencyNote' => _ConsistencyNote(block: block),
      'note' => _card(RichMarkdown(block['markdown'] as String)),
      'libraryLink' => _LibraryLink(block: block, color: content.section('library').color),
      _ => const SizedBox.shrink(),
    };
  }
}

Widget _card(Widget child, {Color border = _border, Color color = Colors.white}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: child,
    );

Widget _pill(String text, Color color, Color tint) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );

/// Minimal markdown: paragraphs and **bold**.
class RichMarkdown extends StatelessWidget {
  const RichMarkdown(this.source, {super.key});

  final String source;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final parts = source.split('**');
    for (var i = 0; i < parts.length; i++) {
      spans.add(TextSpan(
          text: parts[i], style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w700) : null));
    }
    return Text.rich(TextSpan(children: spans),
        style: const TextStyle(fontSize: 15, height: 1.55, color: _ink));
  }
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
        Text(
          phrase['arabic'] as String,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: const TextStyle(fontFamily: 'NotoNaskhArabic', fontSize: 26, height: 1.8, color: _ink),
        ),
        const SizedBox(height: 8),
        Text(phrase['transliteration'] as String,
            style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: Color(0xFF334155))),
        const SizedBox(height: 8),
        Text(phrase['translation'] as String, style: const TextStyle(fontSize: 15, color: _ink)),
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
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pill('Quran ${block['surah']}:${block['ayah']}', quranColor, const Color(0xFFE6F4EF)),
        if (comment != null) ...[
          const SizedBox(height: 10),
          Text(comment, style: const TextStyle(fontSize: 15, height: 1.5, color: _ink)),
        ],
        const SizedBox(height: 8),
        const Text('The verse text and word-by-word study will appear here once the Quran data is added.',
            style: TextStyle(fontSize: 12, color: _muted)),
      ],
    ));
  }
}

class _Hadith extends StatelessWidget {
  const _Hadith({required this.block, required this.hadithColor});

  final Map<String, dynamic> block;
  final Color hadithColor;

  @override
  Widget build(BuildContext context) {
    final source = block['source'] as Map<String, dynamic>;
    final gradings = (block['gradings'] as List).cast<Map<String, dynamic>>();
    final accepted = ((block['acceptedBy'] as List?) ?? const []).cast<String>();
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pill('Hadith · ${source['collection']} ${source['number']}', hadithColor, const Color(0xFFFDF1E4)),
        const SizedBox(height: 12),
        ArabicTriad(phrase: block['text'] as Map<String, dynamic>),
        const SizedBox(height: 12),
        if (block['narrator'] != null)
          Text('Narrated by ${block['narrator']}', style: const TextStyle(fontSize: 13, color: _muted)),
        for (final g in gradings)
          Text('Graded ${g['grade']} by ${g['by']}', style: const TextStyle(fontSize: 13, color: _muted)),
        if (accepted.isNotEmpty)
          Text('Collection accepted by: ${accepted.join(', ')}',
              style: const TextStyle(fontSize: 13, color: _muted)),
      ],
    ));
  }
}

class _Positions extends StatefulWidget {
  const _Positions({required this.block, required this.section, required this.track});

  final Map<String, dynamic> block;
  final Section section;
  final Track track;

  @override
  State<_Positions> createState() => _PositionsState();
}

class _PositionsState extends State<_Positions> {
  bool _showOthers = false;

  String _who(List<Group> groups) => groups
      .map((g) => [g.tradition, g.madhab, g.aqeedah, g.label].whereType<String>().join(' '))
      .join(', ');

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final track = widget.track;
    final all = (widget.block['positions'] as List).cast<Map<String, dynamic>>().map((p) {
      final groups =
          (p['heldBy'] as List).map((g) => Group.fromJson(g as Map<String, dynamic>)).toList();
      final score = groups.map(track.matchScore).fold<int>(0, (a, b) => a > b ? a : b);
      return (p: p, groups: groups, score: score);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    // "Only my school": keep the positions of the learner's own madhab or aqeedah,
    // unless none of them matches, in which case everything is shown.
    final mine = all.where((e) => e.score >= 2).toList();
    final hiding = track.onlyMine && mine.isNotEmpty && !_showOthers;
    final shown = hiding ? mine : all;
    final hidden = all.length - shown.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: section.tint),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: section.color.withValues(alpha: 0.14),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Text(widget.block['question'] as String,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: section.color)),
          ),
          for (final (i, e) in shown.indexed)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                border: i == 0 ? null : const Border(top: BorderSide(color: _border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _who(e.groups) + (e.score > 0 ? ' (your path)' : ''),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
                  ),
                  const SizedBox(height: 4),
                  Text(e.p['position'] as String,
                      style: const TextStyle(fontSize: 14, height: 1.45, color: _ink)),
                ],
              ),
            ),
          if (hiding || (track.onlyMine && _showOthers && mine.isNotEmpty))
            TextButton(
              onPressed: () => setState(() => _showOthers = !_showOthers),
              child: Text(hiding ? 'Show other views ($hidden)' : 'Show only my school'),
            ),
        ],
      ),
    );
  }
}

/// Only rendered when a lesson actually contains a flag.
class _ConsistencyNote extends StatelessWidget {
  const _ConsistencyNote({required this.block});

  final Map<String, dynamic> block;

  @override
  Widget build(BuildContext context) {
    String line(String key) => (block[key] as Map<String, dynamic>?)?['text'] as String? ?? '';
    const style = TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF713F12));
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Consistency note',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF713F12))),
          const SizedBox(height: 6),
          Text('Standard: ${line('standard')}', style: style),
          Text('Applied to: ${line('appliedTo')}', style: style),
          Text('Not applied to: ${line('notAppliedTo')}', style: style),
        ],
      ),
      border: const Color(0xFFF2C46D),
      color: const Color(0xFFFFF7E6),
    );
  }
}

class _LibraryLink extends StatelessWidget {
  const _LibraryLink({required this.block, required this.color});

  final Map<String, dynamic> block;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ref = (block['ref'] as String).split(':');
    return _card(Row(
      children: [
        Icon(ref.first == 'book' ? Icons.menu_book : Icons.person, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Library: ${ref.last}', style: TextStyle(fontWeight: FontWeight.w600, color: color)),
              if (block['why'] != null)
                Text(block['why'] as String, style: const TextStyle(fontSize: 13, color: _muted)),
              const Text('Profile coming soon.', style: TextStyle(fontSize: 12, color: _muted)),
            ],
          ),
        ),
      ],
    ));
  }
}
