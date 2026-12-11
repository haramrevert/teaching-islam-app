import 'package:material_ui/material_ui.dart';

import '../features/quran/root_screen.dart';

/// Word study page. The glossary and Quran word data are not bundled yet,
/// so this shows the layout every word page will follow.
class WordScreen extends StatelessWidget {
  const WordScreen({super.key, required this.termId});

  final String termId;

  static const _parts = [
    ('Meaning', 'The word in Arabic, its transliteration and a literal translation, each on its own line.'),
    ('Root', 'The root letters and related forms built from them.'),
    ('Definitions', 'Meanings given in the classical Arabic dictionaries.'),
    ('How the schools read it', 'Where groups or madhabs understand the word differently, and why.'),
    ('In the Quran', 'How often the word and its root occur, with every verse listed.'),
  ];

  @override
  Widget build(BuildContext context) {
    const indigo = Color(0xFF4338CA);
    return Scaffold(
      backgroundColor: const Color(0xFFE8EDFF),
      appBar: AppBar(backgroundColor: indigo, foregroundColor: Colors.white, title: Text(termId)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('This word page is not filled in yet.',
              style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
          const SizedBox(height: 12),
          QuranRootSection(termId: termId),
          for (final (title, body) in _parts)
            Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: indigo)),
                subtitle: Text(body),
              ),
            ),
        ],
      ),
    );
  }
}
