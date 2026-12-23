import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../models/content.dart';
import '../../theme/app_colors.dart';
import 'library.dart';
import '../../widgets/one_line.dart';

/// One author on the timeline, with the books of theirs the lessons quote.
class TimelineEntry {
  TimelineEntry(this.author, this.died);

  final String author;
  final int died;
  final List<Book> books = [];

  /// Sections whose lessons quote this author, most quotes first.
  final Map<String, int> sectionQuotes = {};

  String? get mainSection {
    if (sectionQuotes.isEmpty) return null;
    final e = sectionQuotes.entries.toList()
      ..sort(
        (a, b) => b.value != a.value
            ? b.value.compareTo(a.value)
            : a.key.compareTo(b.key),
      );
    return e.first.key;
  }
}

/// Authors with a recorded death year, oldest first. Books without a death year are left out.
List<TimelineEntry> buildTimeline(ContentRepository content) {
  final uses = bookUses(content);
  final byAuthor = <String, TimelineEntry>{};
  for (final b in content.books.values) {
    if (b.died == null) continue;
    final e = byAuthor.putIfAbsent(
      '${b.author}|${b.died}',
      () => TimelineEntry(b.author, b.died!),
    );
    e.books.add(b);
    for (final u in uses[b.id] ?? const <BookUse>[]) {
      final s = content.sectionOfLesson(u.lessonId).id;
      e.sectionQuotes[s] = (e.sectionQuotes[s] ?? 0) + u.quotes;
    }
  }
  final list = byAuthor.values.toList()
    ..sort(
      (a, b) => a.died != b.died
          ? a.died.compareTo(b.died)
          : a.author.compareTo(b.author),
    );
  return list;
}

/// "3rd century AH" for 201–300 AH.
String centuryLabel(int century) {
  final suffix = (century % 100 >= 11 && century % 100 <= 13)
      ? 'th'
      : switch (century % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$century$suffix century AH';
}

int centuryOf(int ah) => (ah - 1) ~/ 100 + 1;

/// Scholars whose books the lessons quote, by death date, with a filter by field.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  String? _field;

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final library = content.section('library');
    final all = buildTimeline(content);
    final fields = <String>{for (final e in all) ...e.sectionQuotes.keys};
    final sections = content.sections
        .where((s) => fields.contains(s.id))
        .toList();
    final shown = _field == null
        ? all
        : all.where((e) => e.sectionQuotes.containsKey(_field)).toList();

    final children = <Widget>[];
    int? century;
    for (final e in shown) {
      final c = centuryOf(e.died);
      if (c != century) {
        century = c;
        children.add(_CenturyHeader(century: c));
      }
      children.add(_EntryTile(entry: e, content: content));
    }

    return Scaffold(
      backgroundColor: library.pageIn(context),
      appBar: AppBar(
        backgroundColor: library.barIn(context),
        foregroundColor: Colors.white,
        title: const OneLine('Scholars through time'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All fields'),
                    selected: _field == null,
                    onSelected: (_) => setState(() => _field = null),
                  ),
                ),
                for (final s in sections)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: s.color, radius: 6),
                      label: Text(s.short),
                      selected: _field == s.id,
                      onSelected: (_) =>
                          setState(() => _field = _field == s.id ? null : s.id),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              '${shown.length} ${shown.length == 1 ? 'scholar' : 'scholars'} by year of death. '
              'The colour is the field where the lessons quote them most.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenturyHeader extends StatelessWidget {
  const _CenturyHeader({required this.century});

  final int century;

  @override
  Widget build(BuildContext context) {
    final first = (century - 1) * 100 + 1;
    final last = century * 100;
    final ce =
        '${ceYears(first).split('–').first}–${ceYears(last).split('–').first}';
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          '${centuryLabel(century)}  ·  c. $ce CE',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.of(context).muted,
          ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.content});

  final TimelineEntry entry;
  final ContentRepository content;

  @override
  Widget build(BuildContext context) {
    final main = entry.mainSection;
    final color = main == null
        ? const Color(0xFF94A3B8)
        : content.section(main).color;
    final textColor = main == null
        ? AppColors.of(context).muted
        : content.section(main).inkIn(context);
    final fieldNames = [
      for (final id
          in (entry.sectionQuotes.keys.toList()..sort(
            (a, b) =>
                entry.sectionQuotes[b]!.compareTo(entry.sectionQuotes[a]!),
          )))
        content.section(id).short,
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                '${entry.died}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.of(context).ink,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Container(width: 2, color: AppColors.of(context).line),
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.of(context).card,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Card(
              elevation: 0,
              color: AppColors.of(context).card,
              margin: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => entry.books.length == 1
                    ? openBook(context, entry.books.single.id)
                    : _pickBook(context),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.author,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.of(context).ink,
                        ),
                      ),
                      Text(
                        'd. ${entry.died} AH (${ceYears(entry.died)} CE)',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.of(context).muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final b in entry.books)
                        Text(
                          b.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      if (entry.books.first.school != null)
                        Text(
                          entry.books.first.school!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.of(context).muted,
                          ),
                        ),
                      if (fieldNames.isNotEmpty)
                        Text(
                          'Quoted in: ${fieldNames.join(', ')}',
                          style: TextStyle(fontSize: 12.5, color: textColor),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBook(BuildContext context) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final b in entry.books)
              ListTile(
                leading: const Icon(Icons.menu_book),
                title: Text(b.title),
                onTap: () => Navigator.of(context).pop(b.id),
              ),
          ],
        ),
      ),
    );
    if (id != null && context.mounted) openBook(context, id);
  }
}
