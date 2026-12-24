import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../library/library.dart';
import '../web/web_index.dart';
import '../web/web_screen.dart';
import 'people.dart';
import 'people_store.dart';

/// Opens the short card on a person over the current page, so the learner keeps
/// their place in the lesson.
void showPerson(BuildContext context, String id) => unawaited(
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.of(context).card,
    builder: (_) => PersonCard(id: id),
  ),
);

/// Who someone is, why they matter and whom they are tied to. Everything else (name,
/// books, sources) stays behind "More", so the card can be read at a glance.
class PersonCard extends StatefulWidget {
  const PersonCard({super.key, required this.id});

  final String id;

  @override
  State<PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<PersonCard> {
  /// The people opened from this card; the last one is shown.
  late final List<String> _trail = [widget.id];
  bool _more = false;

  void _go(VoidCallback change) => setState(() {
    change();
    _more = false;
  });

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final people = content.people;
    final colors = AppColors.of(context);
    final p = people.byId[_trail.last];
    if (p == null) return const SizedBox.shrink();
    final store = PeopleScope.maybeOf(context);
    final known = store?.known.contains(p.id) ?? false;
    final links = people.linksOf(p.id);
    final shown = _more ? links : links.take(2).toList();

    return SingleChildScrollView(
      key: ValueKey(p.id),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_trail.length > 1)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _go(_trail.removeLast),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: Text(
                  'Back to ${people.byId[_trail[_trail.length - 2]]!.name}',
                ),
              ),
            ),
          Semantics(
            header: true,
            child: Text(
              p.name,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            p.role,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.body,
            ),
          ),
          if (p.dates case final dates?)
            Text(dates, style: TextStyle(fontSize: 13, color: colors.muted)),
          const SizedBox(height: 12),
          Text(
            p.why,
            style: TextStyle(fontSize: 15, height: 1.5, color: colors.ink),
          ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Heading('Connected to'),
            for (final l in shown)
              ConnectionTile(
                link: l,
                from: p.id,
                onTap: () => _go(() => _trail.add(l.otherThan(p.id))),
              ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (store != null)
                FilterChip(
                  label: const Text('I know this person'),
                  selected: known,
                  onSelected: (v) => store.setKnown(p.id, v),
                ),
              TextButton(
                onPressed: () => openWeb(context, WebKind.person, p.id),
                child: const Text('See connections'),
              ),
              TextButton(
                onPressed: () => setState(() => _more = !_more),
                child: Text(_more ? 'Show less' : 'Name, books and sources'),
              ),
            ],
          ),
          if (_more) ..._details(context, p, content),
        ],
      ),
    );
  }

  List<Widget> _details(
    BuildContext context,
    Person p,
    ContentRepository content,
  ) {
    final colors = AppColors.of(context);
    final body = TextStyle(fontSize: 14, height: 1.5, color: colors.ink);
    final books = content.people.booksBy(p, content.books.values);
    final sources = [
      ...p.sources,
      for (final l in content.people.linksOf(p.id))
        for (final s in l.sources)
          if (!p.sources.any((o) => o['quote'] == s['quote'])) s,
    ];
    return [
      const SizedBox(height: 8),
      _Heading('The name'),
      ArabicText(p.arabic, fontSize: 22, textAlign: TextAlign.left),
      Text(
        p.transliteration,
        style: TextStyle(
          fontSize: 14,
          fontStyle: FontStyle.italic,
          color: colors.body,
        ),
      ),
      if (p.nameMeaning case final meaning?) ...[
        const SizedBox(height: 4),
        Text(meaning, style: body),
      ],
      if (p.notToConfuse case final other?) ...[
        const SizedBox(height: 12),
        _Heading('Do not mix up with'),
        Text(other, style: body),
      ],
      if (books.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Heading('Books quoted in the lessons'),
        for (final b in books)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.menu_book_outlined, color: colors.muted),
            title: Text(b.title, style: body),
            trailing: Icon(Icons.chevron_right, color: colors.muted),
            onTap: () => openBook(context, b.id),
          ),
      ],
      const SizedBox(height: 12),
      _Heading('Where this comes from'),
      for (final c in sources)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CitationView(citation: c, content: content),
        ),
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.of(context).muted,
        ),
      ),
    ),
  );
}

/// One connection, such as "Taught al-Shafi'i". Tapping it opens the other person.
class ConnectionTile extends StatelessWidget {
  const ConnectionTile({
    super.key,
    required this.link,
    required this.from,
    required this.onTap,
  });

  final PeopleLink link;
  final String from;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(Icons.link, size: 18, color: colors.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  link.textFor(from),
                  style: TextStyle(fontSize: 14.5, color: colors.link),
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
