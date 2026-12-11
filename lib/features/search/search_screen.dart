import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../models/content.dart';
import '../../screens/lesson_screen.dart';
import '../../screens/word_screen.dart';
import '../../widgets/blocks.dart';
import 'search_index.dart';

class SearchScope extends InheritedWidget {
  const SearchScope({super.key, required this.index, required super.child});

  final SearchIndex index;

  static SearchIndex? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchScope>()?.index;

  @override
  bool updateShouldNotify(SearchScope oldWidget) => index != oldWidget.index;
}

/// One search box over every lesson and word. Spelling does not have to match:
/// wudu, wudhu, wuḍūʾ and وضوء all find the same things.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = SearchScope.maybeOf(context);
    final content = ContentScope.of(context);
    final hits = index == null ? const <SearchHit>[] : index.search(_query);
    final lessons = hits.where((h) => h.kind == HitKind.lesson).toList();
    final words = hits.where((h) => h.kind == HitKind.word).toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(
            hintText: 'Search lessons and words',
            border: InputBorder.none,
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      _controller.clear();
                      _query = '';
                    }),
                  ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_query.trim().isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text(
                'Type a word in English, in transliteration or in Arabic. '
                'Spelling does not have to match: wudu, wudhu and وضوء find the same lessons.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Color(0xFF475569),
                ),
              ),
            )
          else if (hits.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text(
                'Nothing found.',
                style: TextStyle(fontSize: 15, color: Color(0xFF475569)),
              ),
            ),
          if (words.isNotEmpty) ...[
            const _Heading('Words'),
            for (final h in words) _WordTile(term: index!.terms[h.id]!),
          ],
          if (lessons.isNotEmpty) ...[
            const _Heading('Lessons'),
            for (final h in lessons)
              Builder(
                builder: (context) {
                  final lesson = content.lessonNow(h.id);
                  final section = content.sectionOfLesson(h.id);
                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LessonScreen(section: section, lesson: lesson),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: section.tint,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                section.short,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: section.color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              lesson.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (lesson.isPlaceholder)
                              const Text(
                                'Not written yet',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                ),
                              )
                            else if (h.snippet != null)
                              Text(
                                h.snippet!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Color(0xFF475569),
      ),
    ),
  );
}

/// A glossary word: Arabic, transliteration and English, each on its own line.
class _WordTile extends StatelessWidget {
  const _WordTile({required this.term});

  final Term term;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => WordScreen(termId: term.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ArabicText(term.arabic, fontSize: 20, height: 1.6),
              Text(
                term.transliteration,
                style: const TextStyle(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF334155),
                ),
              ),
              Text(term.translation, style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
