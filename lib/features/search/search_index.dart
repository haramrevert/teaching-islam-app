import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, AssetManifest, rootBundle;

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
    if ((c >= 0x064B && c <= 0x065F) || c == 0x0670 || c == 0x0640 || c == 0x06E1) continue;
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

class Term {
  const Term({required this.id, this.arabic, this.transliteration, this.translation});

  final String id;
  final String? arabic;
  final String? transliteration;
  final String? translation;
}

enum HitKind { lesson, word }

class SearchHit {
  const SearchHit({required this.kind, required this.id, required this.score, this.snippet});

  final HitKind kind;

  /// A lesson id or a term id.
  final String id;
  final int score;

  /// For lessons: a few words around the match in the lesson text.
  final String? snippet;
}

class _Doc {
  _Doc(this.kind, this.id, this.title, this.extra, this.body, this.rawBody);

  final HitKind kind;
  final String id;
  final String title;
  final String extra;
  final String body;
  final String rawBody;
}

/// A small search index over lessons and glossary terms, built on the phone at start-up.
class SearchIndex {
  SearchIndex(this.content, {AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final ContentRepository content;
  final AssetBundle _bundle;
  final List<_Doc> _docs = [];
  final Map<String, Term> terms = {};

  Future<void> load() async {
    await _loadTerms();
    for (final s in content.sections) {
      for (final m in s.modules) {
        for (final id in m.lessonIds) {
          final lesson = content.lessonNow(id);
          termIds.addAll(lesson.terms);
          final raw = lesson.isPlaceholder ? '' : _text(lesson);
          _docs.add(
            _Doc(
              HitKind.lesson,
              id,
              fold(lesson.title),
              fold('${lesson.summary} ${s.title} ${m.title}'),
              fold(raw),
              raw,
            ),
          );
        }
      }
    }
    for (final id in termIds) {
      // A word is listed only once the glossary gives its Arabic and meaning:
      // a bare transliteration is never shown as a word.
      final t = terms[id];
      if (t == null || t.arabic == null || t.translation == null) continue;
      _docs.add(
        _Doc(
          HitKind.word,
          id,
          fold('${t.transliteration ?? id} ${id.replaceAll('-', ' ')}'),
          fold('${t.arabic ?? ''} ${t.translation ?? ''}'),
          '',
          '',
        ),
      );
    }
  }

  /// Every term id used by a lesson.
  final Set<String> termIds = {};

  Future<void> _loadTerms() async {
    // The glossary file is optional: without it, search finds lessons only.
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    const path = 'assets/content/terms.json';
    if (!manifest.listAssets().contains(path)) return;
    final raw = jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>;
    for (final t in (raw['terms'] as List).cast<Map<String, dynamic>>()) {
      final id = t['id'] as String;
      terms[id] = Term(
        id: id,
        arabic: t['arabic'] as String?,
        transliteration: t['transliteration'] as String?,
        translation: t['translation'] as String?,
      );
    }
  }

  static String _text(Lesson lesson) {
    final parts = <String>[];
    void phrase(Object? p) {
      if (p is Map) {
        parts.addAll([p['arabic'], p['transliteration'], p['translation']].whereType<String>());
      }
    }

    for (final b in lesson.blocks) {
      for (final k in ['markdown', 'question', 'comment']) {
        if (b[k] is String) parts.add(b[k] as String);
      }
      phrase(b['phrase']);
      phrase(b['text']);
      for (final p in (b['positions'] as List?) ?? const []) {
        final m = p as Map<String, dynamic>;
        parts.addAll([m['position'], m['reasoning']].whereType<String>());
      }
    }
    return parts.join(' ').replaceAll('**', '').replaceAll('*', '').replaceAll('## ', '');
  }

  List<SearchHit> search(String query, {int limit = 40}) {
    final words = fold(query).split(' ').where((w) => w.length > 1 || _isArabic(w)).toList();
    if (words.isEmpty) return const [];
    final hits = <SearchHit>[];
    for (final d in _docs) {
      var score = 0;
      var all = true;
      for (final w in words) {
        final inTitle = _hasWord(d.title, w);
        final inExtra = _hasWord(d.extra, w);
        final inBody = d.body.contains(w);
        if (!inTitle && !inExtra && !inBody) {
          all = false;
          break;
        }
        score += inTitle ? 10 : (inExtra ? 4 : 1);
      }
      if (!all) continue;
      if (d.kind == HitKind.word && d.title.split(' ').contains(words.join(' '))) score += 20;
      hits.add(
        SearchHit(
          kind: d.kind,
          id: d.id,
          score: score,
          snippet: d.kind == HitKind.lesson ? _snippet(d.rawBody, query) : null,
        ),
      );
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }

  static bool _isArabic(String w) => RegExp('[ء-ي]').hasMatch(w);

  /// Whether a word of [text] starts with [w].
  static bool _hasWord(String text, String w) => text.startsWith(w) || text.contains(' $w');

  /// About a dozen words of the lesson around the first word of the query.
  static String? _snippet(String raw, String query) {
    if (raw.isEmpty) return null;
    final first = fold(query).split(' ').first;
    final words = raw.split(RegExp(r'\s+'));
    for (var i = 0; i < words.length; i++) {
      if (fold(words[i]).contains(first)) {
        final from = (i - 5).clamp(0, words.length);
        final to = (i + 8).clamp(0, words.length);
        return '${from > 0 ? '… ' : ''}${words.sublist(from, to).join(' ')}${to < words.length ? ' …' : ''}';
      }
    }
    return null;
  }
}
