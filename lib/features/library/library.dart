import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../models/content.dart';
import '../../screens/lesson_screen.dart';
import '../../widgets/blocks.dart';
import '../../theme/app_colors.dart';
import '../web/web_index.dart';
import '../web/web_screen.dart';
import '../../widgets/one_line.dart';
import '../../widgets/whole_words.dart';

/// The Common Era years a hijri year falls in. A hijri year is about 354 days, so it
/// usually spans two CE years: 593 AH is "1196–97".
String ceYears(int ah) {
  // 1 AH began on 16 July 622 (day 197 of the year); each hijri year is 354.367 days.
  final start = 622 + 196 / 365.2425 + (ah - 1) * 354.367 / 365.2425;
  final first = start.floor();
  final last = (start + 354.367 / 365.2425).floor();
  if (first == last) return '$first';
  final a = '$first', b = '$last';
  return a.length == b.length &&
          a.substring(0, a.length - 2) == b.substring(0, b.length - 2)
      ? '$a–${b.substring(b.length - 2)}'
      : '$a–$b';
}

String deathLine(Book b) => b.died == null
    ? 'Death date not recorded'
    : 'd. ${b.died} AH (${ceYears(b.died!)} CE)';

/// How often a lesson quotes a book.
class BookUse {
  const BookUse(this.lessonId, this.quotes);

  final String lessonId;
  final int quotes;
}

/// Every lesson that cites each book, found by walking the lesson files for `book` and
/// `collection` fields.
Map<String, List<BookUse>> bookUses(ContentRepository content) {
  final out = <String, List<BookUse>>{};
  for (final s in content.sections) {
    for (final m in s.modules) {
      for (final id in m.lessonIds) {
        final lesson = content.lessonNow(id);
        final counts = <String, int>{};
        void walk(Object? node) {
          if (node is Map) {
            // Quotes name their book; hadith blocks name their collection.
            final book = node['book'] ?? node['collection'];
            if (book is String) counts[book] = (counts[book] ?? 0) + 1;
            node.values.forEach(walk);
          } else if (node is List) {
            node.forEach(walk);
          }
        }

        walk(lesson.blocks);
        for (final e in counts.entries) {
          out.putIfAbsent(e.key, () => []).add(BookUse(id, e.value));
        }
      }
    }
  }
  return out;
}

/// The school filters offered in the Library. A book matches when its school label mentions
/// any of the words (labels such as "Shafi'i, Ash'ari" match more than one filter).
const libraryFilters = <(String, List<String>)>[
  ('All', []),
  ('Hanafi', ['Hanafi']),
  ('Maliki', ['Maliki']),
  ("Shafi'i", ["Shafi'i"]),
  ('Hanbali', ['Hanbali']),
  ('Shia', ['Twelver', "Ja'fari", 'Zaydi', "Isma'ili"]),
  ('Creed', ["Ash'ari", 'Athari', 'Maturidi', "Mu'tazili"]),
  ('Other', []),
];

bool matchesFilter(Book b, String filter) {
  if (filter == 'All') return true;
  final school = b.school ?? '';
  if (filter == 'Other') {
    return !libraryFilters
        .where((f) => f.$2.isNotEmpty)
        .any((f) => f.$2.any((w) => school.contains(w)));
  }
  final words = libraryFilters.firstWhere((f) => f.$1 == filter).$2;
  return words.any((w) => school.contains(w));
}

/// All books the lessons quote, oldest first, with a school filter and a compare mode.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _filter = 'All';
  bool _comparing = false;
  final List<String> _picked = [];

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final color = content.section('library').color;
    final uses = bookUses(content);
    final books =
        content.books.values.where((b) => matchesFilter(b, _filter)).toList()
          ..sort((a, b) => (a.died ?? 99999).compareTo(b.died ?? 99999));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(color),
        foregroundColor: Colors.white,
        title: Text(_comparing ? 'Pick two books' : 'Books'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => setState(() {
              _comparing = !_comparing;
              _picked.clear();
            }),
            child: Text(_comparing ? 'Cancel' : 'Compare'),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final (name, _) in libraryFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(name),
                      selected: _filter == name,
                      onSelected: (_) => setState(() => _filter = name),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              '${books.length} ${books.length == 1 ? 'book' : 'books'}, oldest first',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                for (final b in books)
                  _BookTile(
                    book: b,
                    lessons: uses[b.id]?.length ?? 0,
                    color: color,
                    picked: _comparing ? _picked.contains(b.id) : null,
                    onTap: () => _comparing
                        ? _pick(context, b.id)
                        : openBook(context, b.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pick(BuildContext context, String id) {
    setState(() {
      if (!_picked.remove(id)) _picked.add(id);
    });
    if (_picked.length == 2) {
      final pair = List.of(_picked);
      setState(() {
        _comparing = false;
        _picked.clear();
      });
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CompareBooksScreen(a: pair[0], b: pair[1]),
        ),
      );
    }
  }
}

void openBook(BuildContext context, String id) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => BookScreen(bookId: id)));

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.lessons,
    required this.color,
    required this.onTap,
    this.picked,
  });

  final Book book;
  final int lessons;
  final Color color;
  final VoidCallback onTap;

  /// Null outside compare mode.
  final bool? picked;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.of(context).card,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: picked == null
            ? Icon(
                Icons.menu_book,
                color: AppColors.of(context).readable(color),
              )
            : Icon(
                picked! ? Icons.check_box : Icons.check_box_outline_blank,
                color: AppColors.of(context).readable(color),
              ),
        title: Text(
          book.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.of(context).ink,
          ),
        ),
        subtitle: Text(
          [
            book.author,
            deathLine(book),
            if (book.school != null) book.school!,
            'Quoted in $lessons ${lessons == 1 ? 'lesson' : 'lessons'}',
          ].join('\n'),
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        isThreeLine: true,
      ),
    );
  }
}

/// One book's record: who wrote it, when, which edition the app cites, and where it is quoted.
class BookScreen extends StatelessWidget {
  const BookScreen({super.key, required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final color = content.section('library').color;
    final book = content.books[bookId];
    if (book == null) {
      return Scaffold(
        appBar: AppBar(title: OneLine(displayName(bookId))),
        body: const Padding(
          padding: EdgeInsets.all(16),
          child: Text('This book is not in the Library yet.'),
        ),
      );
    }
    final uses = bookUses(content)[bookId] ?? const <BookUse>[];
    final quotes = uses.fold<int>(0, (n, u) => n + u.quotes);
    return Scaffold(
      backgroundColor: content.section('library').pageIn(context),
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(color),
        foregroundColor: Colors.white,
        title: const Text('Book'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            book.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).ink,
            ),
          ),
          const SizedBox(height: 12),
          _Fact('Author', book.author),
          _Fact('Died', deathLine(book)),
          if (book.school != null) _Fact('School', book.school!),
          if (book.edition != null) _Fact('Edition cited', book.edition!),
          if (book.url != null)
            OpenPageLink(url: book.url!, label: 'Open the book online'),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _pickOther(context),
            icon: const Icon(Icons.compare_arrows),
            label: const Text('Compare with another book'),
          ),
          const SizedBox(height: 4),
          ConnectionsButton(kind: WebKind.book, id: bookId),
          const SizedBox(height: 20),
          Text(
            uses.isEmpty
                ? 'Not quoted in a lesson yet.'
                : 'Quoted $quotes ${quotes == 1 ? 'time' : 'times'} in ${uses.length} '
                      '${uses.length == 1 ? 'lesson' : 'lessons'}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).readable(color),
            ),
          ),
          const SizedBox(height: 8),
          for (final u in uses) _LessonUseTile(use: u),
          const SizedBox(height: 16),
          Text(
            'A fuller profile (why the book matters, how it is used, its strengths and '
            'weaknesses) is still to be written.',
            style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
          ),
        ],
      ),
    );
  }

  Future<void> _pickOther(BuildContext context) async {
    final content = ContentScope.of(context);
    final others = content.books.values.where((b) => b.id != bookId).toList()
      ..sort((a, b) => a.title.compareTo(b.title));
    final other = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, controller) => ListView(
          controller: controller,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Compare with',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final b in others)
              ListTile(
                title: Text(b.title),
                subtitle: Text('${b.author} · ${deathLine(b)}'),
                onTap: () => Navigator.of(context).pop(b.id),
              ),
          ],
        ),
      ),
    );
    if (other != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CompareBooksScreen(a: bookId, b: other),
        ),
      );
    }
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
        ),
        WholeWords(
          value,
          style: TextStyle(
            fontSize: 15,
            color: AppColors.of(context).ink,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _LessonUseTile extends StatelessWidget {
  const _LessonUseTile({required this.use, this.note});

  final BookUse use;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final section = content.sectionOfLesson(use.lessonId);
    final lesson = content.lessonNow(use.lessonId);
    return Card(
      elevation: 0,
      color: AppColors.of(context).card,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: section.color,
            shape: BoxShape.circle,
          ),
        ),
        minLeadingWidth: 10,
        title: WholeWords(lesson.title, style: const TextStyle()),
        subtitle: Text(
          note ??
              '${section.short} · ${use.quotes} ${use.quotes == 1 ? 'quote' : 'quotes'}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonScreen(section: section, lesson: lesson),
          ),
        ),
      ),
    );
  }
}

/// Two books side by side: their records, and the lessons that quote both or only one.
class CompareBooksScreen extends StatelessWidget {
  const CompareBooksScreen({super.key, required this.a, required this.b});

  final String a;
  final String b;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final color = content.section('library').color;
    final ba = content.books[a]!;
    final bb = content.books[b]!;
    final uses = bookUses(content);
    final ua = {for (final u in uses[a] ?? const <BookUse>[]) u.lessonId: u};
    final ub = {for (final u in uses[b] ?? const <BookUse>[]) u.lessonId: u};
    final both = ua.keys.where(ub.containsKey).toList();
    final onlyA = ua.keys.where((k) => !ub.containsKey(k)).toList();
    final onlyB = ub.keys.where((k) => !ua.containsKey(k)).toList();
    final gap = (ba.died != null && bb.died != null)
        ? (ba.died! - bb.died!).abs()
        : null;

    // With large text three columns leave too little room for a name: the label then
    // goes above each value.
    final narrow = MediaQuery.textScalerOf(context).scale(10) > 12;
    TableRow row(String label, String x, String y) => TableRow(
      children: [
        if (!narrow) _cell(context, label, header: true),
        _cell(context, x, label: narrow ? label : null),
        _cell(context, y, label: narrow ? label : null),
      ],
    );

    return Scaffold(
      backgroundColor: content.section('library').pageIn(context),
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(color),
        foregroundColor: Colors.white,
        title: const OneLine('Compare books'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.of(context).card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.of(context).line),
            ),
            child: Table(
              columnWidths: {if (!narrow) 0: const FlexColumnWidth(0.8)},
              border: TableBorder(
                horizontalInside: BorderSide(color: AppColors.of(context).line),
              ),
              children: [
                TableRow(
                  children: [
                    if (!narrow) _cell(context, ''),
                    _cell(context, ba.title, title: true),
                    _cell(context, bb.title, title: true),
                  ],
                ),
                row('Author', ba.author, bb.author),
                row('Died', deathLine(ba), deathLine(bb)),
                row('School', ba.school ?? '–', bb.school ?? '–'),
                row('Edition cited', ba.edition ?? '–', bb.edition ?? '–'),
                row(
                  'Quoted in',
                  '${ua.length} ${ua.length == 1 ? 'lesson' : 'lessons'}',
                  '${ub.length} ${ub.length == 1 ? 'lesson' : 'lessons'}',
                ),
              ],
            ),
          ),
          if (gap != null) ...[
            const SizedBox(height: 8),
            Text(
              gap == 0
                  ? 'Both authors died in the same hijri year.'
                  : 'The authors died $gap hijri years apart.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          ],
          _group(context, 'Lessons that quote both', both, (id) {
            return '${ba.title}: ${ua[id]!.quotes} · ${bb.title}: ${ub[id]!.quotes}';
          }, ua),
          _group(context, 'Only ${ba.title}', onlyA, null, ua),
          _group(context, 'Only ${bb.title}', onlyB, null, ub),
        ],
      ),
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    List<String> ids,
    String Function(String id)? note,
    Map<String, BookUse> source,
  ) {
    if (ids.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        for (final id in ids)
          _LessonUseTile(use: source[id]!, note: note?.call(id)),
      ],
    );
  }

  static Widget _cell(
    BuildContext context,
    String text, {
    bool header = false,
    bool title = false,
    String? label,
  }) => Padding(
    padding: const EdgeInsets.all(10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Text(
            label,
            style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
          ),
        WholeWords(
          text,
          style: TextStyle(
            fontSize: header ? 12 : 13.5,
            color: header
                ? AppColors.of(context).muted
                : AppColors.of(context).ink,
            fontWeight: title ? FontWeight.w700 : FontWeight.normal,
            height: 1.35,
          ),
        ),
      ],
    ),
  );
}
