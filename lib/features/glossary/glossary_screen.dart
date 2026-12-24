import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/content.dart';
import '../../screens/word_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../../widgets/one_line.dart';
import '../search/search_index.dart';

const _indigo = Color(0xFF4338CA);

/// The first letter a term is filed under: its transliteration without "al-", accents,
/// ʿayn or hamza, so ʿaql is under A and al-fatiha under F.
String glossaryLetter(Term t) {
  final key = glossaryKey(t);
  if (key.isEmpty) return '#';
  final c = key[0].toUpperCase();
  return RegExp('[A-Z]').hasMatch(c) ? c : '#';
}

/// The sort key: the folded transliteration, without a leading article.
String glossaryKey(Term t) =>
    fold(t.transliteration).replaceFirst(RegExp(r'^(al|el)[\s-]+'), '');

/// Terms in A to Z order, with the same words grouped under their letter.
List<(String, List<Term>)> glossaryGroups(Iterable<Term> terms) {
  final sorted = terms.toList()
    ..sort((a, b) {
      final c = glossaryKey(a).compareTo(glossaryKey(b));
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final groups = <(String, List<Term>)>[];
  for (final t in sorted) {
    final l = glossaryLetter(t);
    if (groups.isEmpty || groups.last.$1 != l) groups.add((l, []));
    groups.last.$2.add(t);
  }
  return groups;
}

/// Every word the lessons explain, A to Z, with a filter.
class GlossaryScreen extends StatefulWidget {
  const GlossaryScreen({super.key});

  @override
  State<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends State<GlossaryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final all = ContentScope.of(context).terms.values;
    final q = fold(_query.trim());
    final shown = q.isEmpty
        ? all
        : all.where(
            (t) =>
                fold(t.transliteration).contains(q) ||
                fold(t.translation).contains(q) ||
                fold(t.arabic).contains(q),
          );
    final groups = glossaryGroups(shown);
    return Scaffold(
      backgroundColor: colors.page(_indigo, const Color(0xFFE8EDFF)),
      appBar: AppBar(
        backgroundColor: colors.bar(_indigo),
        foregroundColor: Colors.white,
        title: const OneLine('Glossary'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Every word the lessons explain (${all.length}). Tap one for its '
                    'page: its root and where it is in the Quran.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: colors.body,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Filter the words',
                      prefixIcon: const Icon(Icons.filter_list),
                      filled: true,
                      fillColor: colors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ],
              ),
            ),
          ),
          if (groups.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No word matches "$_query".',
                  style: TextStyle(fontSize: 15, color: colors.muted),
                ),
              ),
            ),
          for (final (letter, terms) in groups) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
                child: Semantics(
                  header: true,
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.readable(_indigo, const Color(0xFFE8EDFF)),
                    ),
                  ),
                ),
              ),
            ),
            SliverList.list(
              children: [for (final t in terms) _TermTile(term: t)],
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _TermTile extends StatelessWidget {
  const _TermTile({required this.term});

  final Term term;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WordScreen(termId: term.id),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ArabicText(term.arabic, fontSize: 22, height: 1.7),
                Text(
                  term.transliteration,
                  style: const TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  term.translation,
                  style: TextStyle(fontSize: 14, color: colors.body),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
