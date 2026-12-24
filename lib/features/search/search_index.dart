import 'dart:math' as math;

import '../../data/content_repository.dart';
import '../../models/content.dart';

/// Folds a word so that common spellings meet: case, Latin diacritics, ʿ ʾ and
/// apostrophes, doubled letters, dh/d, th/t, long-vowel spellings (aa, ee, oo, ou);
/// and in Arabic the vowel marks, the forms of alif, ta marbuta and alif maqsura.
/// "wudhu", "Wuḍūʾ" and "wudu" all become "wudu"; "وُضُوء" and "وضوء" match.
String fold(String input) {
  var s = input.toLowerCase();
  const latin = {
    'ā': 'a',
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ī': 'i',
    'í': 'i',
    'î': 'i',
    'ū': 'u',
    'ú': 'u',
    'û': 'u',
    'ḥ': 'h',
    'ṣ': 's',
    'ḍ': 'd',
    'ṭ': 't',
    'ẓ': 'z',
    'ġ': 'g',
    'ḏ': 'd',
    'ṯ': 't',
    'š': 's',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    if ('ʿʾ\'’‘`ʼ'.contains(ch)) continue;
    // Arabic vowel marks, shadda, sukun, dagger alif, tatweel.
    final c = ch.codeUnitAt(0);
    if ((c >= 0x064B && c <= 0x065F) ||
        c == 0x0670 ||
        c == 0x0640 ||
        c == 0x06E1) {
      continue;
    }
    b.write(latin[ch] ?? ch);
  }
  s = b.toString();
  s = s
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('dh', 'd')
      .replaceAll('th', 't')
      .replaceAll('aa', 'a')
      .replaceAll('ee', 'i')
      .replaceAll('oo', 'u')
      .replaceAll('ou', 'u')
      .replaceAll(RegExp(r'[^a-z0-9ء-ي ]+'), ' ');
  // Doubled letters count once: tayammum, tayamum.
  final out = StringBuffer();
  String? prev;
  for (final ch in s.split('')) {
    if (ch == prev && RegExp('[a-z]').hasMatch(ch)) continue;
    out.write(ch);
    prev = ch;
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

enum HitKind { lesson, word }

class SearchHit {
  const SearchHit({
    required this.kind,
    required this.id,
    required this.score,
    this.snippet = const [],
  });

  final HitKind kind;

  /// A lesson id or a term id.
  final String id;
  final int score;

  /// For lessons: a few words around the match in the lesson text. One line for ordinary
  /// text; for a phrase its Arabic, transliteration and English, each on its own line.
  final List<String> snippet;
}

class _Doc {
  _Doc(
    this.kind,
    this.id,
    this.title,
    this.extra, [
    this.passages = const [],
    this.folded = const [],
  ]);

  final HitKind kind;
  final String id;
  final String title;
  final String extra;

  /// The text of a lesson, passage by passage. A phrase is one passage of up to three
  /// lines: Arabic, transliteration and English.
  final List<List<String>> passages;

  /// [passages] as [fold] leaves them, each on one line, to find a word quickly.
  final List<String> folded;
}

/// A small search index over lessons and glossary terms, built on the phone.
class SearchIndex {
  SearchIndex(this.content);

  final ContentRepository content;
  final List<_Doc> _docs = [];

  /// The glossary (assets/content/terms.json), shared with the rest of the app.
  Map<String, Term> get terms => content.terms;

  /// Whether everything can be found yet.
  bool get ready => _ready;
  bool _ready = false;
  Future<void>? _loading;

  /// Prepares the search. It reads every lesson, which takes a moment on a phone, so it is
  /// done in small pieces after the first screen is there, and never twice.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final busy = Stopwatch()..start();
    Future<void> breathe() async {
      if (busy.elapsedMilliseconds < 6) return;
      await Future<void>.delayed(Duration.zero);
      busy.reset();
    }

    for (final s in content.sections) {
      for (final m in s.modules) {
        for (final id in m.lessonIds) {
          final lesson = content.lessonNow(id);
          termIds.addAll(lesson.terms);
          final passages = lesson.isPlaceholder
              ? const <List<String>>[]
              : _passages(lesson);
          final folded = <String>[];
          for (final p in passages) {
            final text = fold(p.join(' '));
            folded.add(text);
            for (final w in text.split(' ')) {
              final counts = _vocabulary[w] ??= {};
              counts[_docs.length] = (counts[_docs.length] ?? 0) + 1;
            }
            await breathe();
          }
          _docs.add(
            _Doc(
              HitKind.lesson,
              id,
              fold(lesson.title),
              fold('${lesson.summary} ${s.title} ${m.title}'),
              passages,
              folded,
            ),
          );
        }
      }
    }
    for (final id in termIds) {
      // A word is listed only once the glossary gives its Arabic and meaning:
      // a bare transliteration is never shown as a word.
      final t = terms[id];
      if (t == null) continue;
      _docs.add(
        _Doc(
          HitKind.word,
          id,
          fold('${t.transliteration} ${id.replaceAll('-', ' ')}'),
          fold('${t.arabic} ${t.translation}'),
        ),
      );
      await breathe();
    }
    _ready = true;
  }

  /// Every term id used by a lesson.
  final Set<String> termIds = {};

  static List<List<String>> _passages(Lesson lesson) {
    final passages = <List<String>>[];
    void add(Iterable<Object?> lines) {
      final texts = [
        for (final line in lines.whereType<String>())
          line.replaceAll('*', '').replaceAll('## ', ''),
      ];
      if (texts.isNotEmpty) passages.add(texts);
    }

    void phrase(Object? p) {
      if (p is Map) {
        add([p['arabic'], p['transliteration'], p['translation']]);
      }
    }

    for (final b in lesson.blocks) {
      for (final k in ['markdown', 'question', 'comment', 'claim']) {
        add([b[k]]);
      }
      phrase(b['phrase']);
      phrase(b['text']);
      for (final w in (b['words'] as List?) ?? const []) {
        phrase(w);
      }
      for (final p in (b['positions'] as List?) ?? const []) {
        final m = p as Map<String, dynamic>;
        add([m['position']]);
        add([m['reasoning']]);
      }
    }
    return passages;
  }

  List<SearchHit> search(String query, {int limit = 40}) {
    final words = _wordsOf(query);
    if (words.isEmpty || !_ready) return const [];
    final naming = [for (final w in words) _naming(w)];
    final found = <(_Doc, int, int)>[];
    for (final (place, d) in _docs.indexed) {
      var score = 0;
      var all = true;
      for (final (i, w) in words.indexed) {
        final inTitle = _hasWord(d.title, w);
        final inExtra = _hasWord(d.extra, w);
        final named = naming[i][place] ?? 0;
        if (!inTitle && !inExtra && named == 0) {
          all = false;
          break;
        }
        // A lesson that keeps coming back to a word is more about it than one that names
        // it once.
        score += inTitle ? 10 : (inExtra ? 4 : 0) + math.min(3, named);
      }
      if (!all) continue;
      if (d.kind == HitKind.word &&
          d.title.split(' ').contains(words.join(' '))) {
        score += 20;
      }
      found.add((d, score, place));
    }
    // Equally good hits stay in the order of the sections.
    found.sort((a, b) => a.$2 == b.$2 ? a.$3 - b.$3 : b.$2 - a.$2);
    // Finding the passage is the slow part, so only for the hits that are shown.
    return [
      for (final (d, score, _) in found.take(limit))
        SearchHit(
          kind: d.kind,
          id: d.id,
          score: score,
          snippet: _snippet(d, words.first),
        ),
    ];
  }

  /// The words to look for. The article in names such as al-Kafi is left out, because
  /// nearly every lesson has it, unless it is all there is.
  static List<String> _wordsOf(String query) {
    final words = [
      for (final w in fold(query).split(' '))
        if (w.length > 1 || _isArabic(w)) w,
    ];
    final telling = words.where((w) => w != 'al').toList();
    return telling.isEmpty ? words : telling;
  }

  static bool _isArabic(String w) => RegExp('[ء-ي]').hasMatch(w);

  /// Every different word of the lessons, with how often each lesson (by its place in
  /// [_docs]) has it. Reading this
  /// list is much quicker than reading every lesson for every letter typed.
  final Map<String, Map<int, int>> _vocabulary = {};

  /// How often each lesson has a word with [w] in it.
  Map<int, int> _naming(String w) {
    final found = <int, int>{};
    for (final MapEntry(:key, :value) in _vocabulary.entries) {
      if (!key.contains(w)) continue;
      value.forEach((place, n) => found[place] = (found[place] ?? 0) + n);
    }
    return found;
  }

  /// Whether a word of [text] starts with [w].
  static bool _hasWord(String text, String w) =>
      text.startsWith(w) || text.contains(' $w');

  /// The first passage with [first], the first word looked for: about a dozen words around it,
  /// and as many from the start of the other lines of a phrase.
  static List<String> _snippet(_Doc doc, String first) {
    for (final (i, passage) in doc.passages.indexed) {
      if (!doc.folded[i].contains(first)) continue;
      final lines = [for (final line in passage) line.split(RegExp(r'\s+'))];
      final places = [
        for (final words in lines)
          words.indexWhere((w) => fold(w).contains(first)),
      ];
      if (places.every((place) => place < 0)) continue;
      return [
        for (final (i, words) in lines.indexed) _around(words, places[i]),
      ];
    }
    return const [];
  }

  static String _around(List<String> words, int place) {
    final from = (place - 5).clamp(0, words.length);
    final to = (from + 13).clamp(0, words.length);
    return '${from > 0 ? '… ' : ''}${words.sublist(from, to).join(' ')}'
        '${to < words.length ? ' …' : ''}';
  }
}
