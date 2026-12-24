import 'package:material_ui/material_ui.dart';

import '../features/quran/root_screen.dart';
import '../features/saved/saved_screen.dart';
import '../features/saved/saved_store.dart';
import '../main.dart';
import '../models/content.dart';
import '../widgets/blocks.dart';
import '../features/web/web_index.dart';
import '../features/web/web_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/one_line.dart';

/// Word study page. Shows the word in Arabic, transliteration and English
/// (from assets/content/terms.json), its root and its place in the Quran;
/// the other parts are not bundled yet.
class WordScreen extends StatelessWidget {
  const WordScreen({super.key, required this.termId});

  final String termId;

  static const _parts = [
    ('Root', 'The root letters and related forms built from them.'),
    ('Definitions', 'Meanings given in the classical Arabic dictionaries.'),
    (
      'How the schools read it',
      'Where groups or madhabs understand the word differently, and why.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    const indigo = Color(0xFF4338CA);
    final term = ContentScope.of(context).terms[termId];
    return Scaffold(
      backgroundColor: AppColors.of(context)
          .page(indigo, const Color(0xFFE8EDFF)),
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bar(indigo),
        foregroundColor: Colors.white,
        title: OneLine(term?.transliteration ?? displayName(termId)),
        actions: [
          if (term != null) SaveButton(kind: SavedKind.word, id: termId),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (term != null)
            Card(
              elevation: 0,
              color: AppColors.of(context).card,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ArabicTriad(
                  phrase: {
                    'arabic': term.arabic,
                    'transliteration': term.transliteration,
                    'translation': term.translation,
                  },
                ),
              ),
            ),
          ConnectionsButton(kind: WebKind.word, id: termId),
          const SizedBox(height: 8),
          QuranRootSection(termId: termId),
          Text(
            'The rest of this word page is not filled in yet.',
            style: TextStyle(fontSize: 14, color: AppColors.of(context).muted),
          ),
          const SizedBox(height: 12),
          for (final (title, body) in _parts)
            Card(
              elevation: 0,
              color: AppColors.of(context).card,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.of(context)
                        .readable(indigo, const Color(0xFFE8EDFF)),
                  ),
                ),
                subtitle: Text(body),
              ),
            ),
        ],
      ),
    );
  }
}
