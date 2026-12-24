import 'package:material_ui/material_ui.dart';

import '../reading/reading_prefs.dart';
import 'quran_data.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';

const _indigoBase = Color(0xFF4338CA);
const _tintBase = Color(0xFFE8EDFF);

/// Makes the Quran data available to every screen.
class QuranScope extends InheritedWidget {
  const QuranScope({super.key, required this.data, required super.child});

  final QuranData data;

  static QuranData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuranScope>()?.data;

  @override
  bool updateShouldNotify(QuranScope oldWidget) => data != oldWidget.data;
}

String spacedRoot(String root) => root.split('').join(' ');

/// A section for a word page: the word's root and its place in the Quran, with a link to
/// the full root page.
class QuranRootSection extends StatelessWidget {
  const QuranRootSection({super.key, required this.termId});

  final String termId;

  Future<QuranRoot?> _load(QuranData data) async {
    final root = await data.rootOfTerm(termId);
    return root == null ? null : data.root(root);
  }

  @override
  Widget build(BuildContext context) {
    final data = QuranScope.maybeOf(context);
    if (data == null) return const SizedBox.shrink();
    return FutureBuilder<QuranRoot?>(
      future: _load(data),
      builder: (context, snap) {
        final r = snap.data;
        if (r == null) return const SizedBox.shrink();
        final inQuran = r.occurrences.isNotEmpty;
        return Card(
          elevation: 0,
          color: AppColors.of(context).card,
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => RootScreen(root: r.root)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Root and the Quran',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context)
                          .readable(_indigoBase, _tintBase),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _RootLines(root: r),
                  const SizedBox(height: 10),
                  Text(
                    inQuran
                        ? 'Words from this root occur '
                              '${r.occurrences.length == 1 ? 'once' : '${r.occurrences.length} times'} in '
                              '${r.suraCount} sura${r.suraCount == 1 ? '' : 's'}, in '
                              '${r.forms.length} form${r.forms.length == 1 ? '' : 's'}.'
                        : 'No word from this root occurs in the Quran.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.of(context).ink,
                    ),
                  ),
                  if (inQuran) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          'See every verse',
                          style: TextStyle(
                            color: AppColors.of(context)
                                .readable(_indigoBase, _tintBase),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 18,
                          color: AppColors.of(context)
                              .readable(_indigoBase, _tintBase),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The root in Arabic letters, its transliteration and its general sense, each on its own line.
class _RootLines extends StatelessWidget {
  const _RootLines({required this.root, this.center = false});

  final QuranRoot root;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: [
        Text(
          spacedRoot(root.root),
          textDirection: TextDirection.rtl,
          textAlign: center ? TextAlign.center : TextAlign.right,
          style: TextStyle(
            fontFamily: 'NotoNaskhArabic',
            // Arabic letters join, so the spacing setting never applies.
            letterSpacing: 0,
            wordSpacing: 0,
            fontSize: arabicSize(context, 30),
            height: 1.6,
            color: AppColors.of(context).ink,
          ),
        ),
        Text(
          root.transliteration,
          textAlign: align,
          style: TextStyle(
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: AppColors.of(context).body,
          ),
        ),
        if (root.meaning != null)
          Text(
            root.meaning!,
            textAlign: align,
            style: TextStyle(fontSize: 15, color: AppColors.of(context).ink),
          ),
      ],
    );
  }
}

/// Everything about one root: its forms, where it occurs most, and every verse.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key, required this.root});

  final String root;

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  Future<(QuranRoot?, QuranData)>? _future;
  int _shown = 25;
  bool _allForms = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final data = QuranScope.maybeOf(context) ?? QuranData();
    _future ??= () async {
      final r = await data.root(widget.root);
      if (r != null && r.occurrences.isNotEmpty) {
        await data.verse('1:1'); // loads all verses
      }
      return (r, data);
    }();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).page(_indigoBase, _tintBase),
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(_indigoBase),
        foregroundColor: Colors.white,
        // The root itself is the first thing on the page: Arabic never shares a line
        // with English.
        title: const Text(
          'Root',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<(QuranRoot?, QuranData)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (r, data) = snap.data!;
          if (r == null) {
            return const Center(child: Text('This root is not in the data.'));
          }
          return _content(r, data);
        },
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.of(context).card,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: AppColors.of(context).readable(_indigoBase, _tintBase),
      ),
    ),
  );

  Widget _content(QuranRoot r, QuranData data) {
    final bySura = r.bySura();
    final top = bySura.take(5).toList();
    final maxCount = top.isEmpty ? 1 : top.first.$2;
    final forms = _allForms ? r.forms : r.forms.take(6).toList();
    final occ = r.occurrences.take(_shown).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card([_RootLines(root: r, center: true)]),
        if (r.occurrences.isEmpty)
          _card(const [
            Text(
              'No word from this root occurs in the Quran.',
              style: TextStyle(fontSize: 15),
            ),
          ])
        else ...[
          Row(
            children: [
              for (final (n, label) in [
                (r.occurrences.length, 'times'),
                (r.suraCount, r.suraCount == 1 ? 'sura' : 'suras'),
                (r.forms.length, r.forms.length == 1 ? 'form' : 'forms'),
              ])
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(
                      right: label == 'forms' || label == 'form' ? 0 : 8,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.of(context).card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        OneLine(
                          '$n',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.of(context)
                                .readable(_indigoBase, _tintBase),
                          ),
                        ),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.of(context).muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _card([
            _heading('Word forms'),
            for (final f in forms)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.of(context).line),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            f.arabic,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: 'NotoNaskhArabic',
                              // Arabic letters join, so the spacing setting never applies.
                              letterSpacing: 0,
                              wordSpacing: 0,
                              fontSize: arabicSize(context, 20),
                              height: 1.6,
                              color: AppColors.of(context).ink,
                            ),
                          ),
                          Text(
                            f.transliteration,
                            style: TextStyle(
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              color: AppColors.of(context).body,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '×${f.count}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.of(context)
                            .readable(_indigoBase, _tintBase),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            if (r.forms.length > 6)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _allForms = !_allForms),
                  child: Text(
                    _allForms
                        ? 'Show fewer'
                        : 'Show all ${r.forms.length} forms',
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Each form is shown as one place in the Quran writes it, without attached '
              'words such as "and" or "the". The general sense above is for the root as a whole.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.of(context).muted,
              ),
            ),
          ]),
          _card([
            _heading('Where it occurs most'),
            for (final (sura, n) in top)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(
                        '$sura ${suraNames[sura]}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.of(context).ink,
                        ),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) => Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: c.maxWidth * n / maxCount,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.of(context)
                                  .readable(_indigoBase, _tintBase),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: OneLine(
                        '$n',
                        alignment: Alignment.centerRight,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.of(context).ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (bySura.length > top.length)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'and ${bySura.length - top.length} other suras',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.of(context).muted,
                  ),
                ),
              ),
          ]),
          _card([
            _heading('Every verse (${r.occurrences.length})'),
            for (final o in occ) _OccurrenceTile(occurrence: o, data: data),
            if (_shown < r.occurrences.length)
              TextButton(
                onPressed: () => setState(() => _shown += 50),
                child: Text(
                  'Show more (${r.occurrences.length - _shown} left)',
                ),
              ),
          ]),
          Text(
            'Source: ${data.source}',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.of(context).muted,
            ),
          ),
        ],
      ],
    );
  }
}

/// One verse, with the word from the root in colour.
class _OccurrenceTile extends StatelessWidget {
  const _OccurrenceTile({required this.occurrence, required this.data});

  final Occurrence occurrence;
  final QuranData data;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: data.verse(occurrence.ref),
      builder: (context, snap) {
        final text = snap.data ?? '';
        final words = text.split(' ');
        final i = occurrence.word - 1;
        final base = TextStyle(
          fontFamily: 'NotoNaskhArabic',
          // Arabic letters join, so the spacing setting never applies.
          letterSpacing: 0,
          wordSpacing: 0,
          fontSize: arabicSize(context, 19),
          height: 1.9,
          color: AppColors.of(context).ink,
        );
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.of(context).line),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${suraNames[occurrence.sura]} ${occurrence.ref}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.of(context).muted,
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    for (final (j, w) in words.indexed)
                      TextSpan(
                        text: j == words.length - 1 ? w : '$w ',
                        style: j == i
                            ? TextStyle(
                                color: AppColors.of(context)
                                    .readable(_indigoBase, _tintBase),
                                fontWeight: FontWeight.w700,
                              )
                            : null,
                      ),
                  ],
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: base,
              ),
            ],
          ),
        );
      },
    );
  }
}
