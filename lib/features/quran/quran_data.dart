import 'dart:convert';

import 'package:flutter/services.dart'
    show AssetBundle, AssetManifest, rootBundle;

/// One word form built from a root, e.g. ṭahhara, with how often it occurs.
class RootForm {
  const RootForm(this.arabic, this.transliteration, this.count);

  final String arabic;
  final String transliteration;
  final int count;
}

/// Where a word occurs: sura, verse, and the word's position in the verse (from 1).
class Occurrence {
  const Occurrence(this.sura, this.verse, this.word);

  final int sura;
  final int verse;
  final int word;

  String get ref => '$sura:$verse';
}

class QuranRoot {
  QuranRoot({
    required this.root,
    required this.transliteration,
    required this.meaning,
    required this.forms,
    required this.occurrences,
  });

  /// The root letters as the corpus writes them, e.g. طهر.
  final String root;

  /// e.g. ṭ-h-r
  final String transliteration;

  /// A short general sense of the root, where the app has one.
  final String? meaning;
  final List<RootForm> forms;
  final List<Occurrence> occurrences;

  int get suraCount => occurrences.map((o) => o.sura).toSet().length;

  /// Occurrences per sura, most first.
  List<(int, int)> bySura() {
    final counts = <int, int>{};
    for (final o in occurrences) {
      counts[o.sura] = (counts[o.sura] ?? 0) + 1;
    }
    final list = counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort(
        (a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1),
      );
    return list;
  }
}

/// The Quran word data, loaded the first time a word page needs it.
///
/// The data files are optional: build them with tool/build_quran.py from a dataset whose
/// licence allows bundling (see assets/quran/README.md). Without them, word pages simply
/// leave out the root card.
class QuranData {
  QuranData({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Map<String, dynamic>? _roots;
  Map<String, String>? _termRoots;
  Map<String, String>? _verses;
  String source = '';

  Future<void> _loadRoots() async {
    if (_roots != null) return;
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    if (!manifest.listAssets().contains('assets/quran/roots.json')) {
      _roots = const {};
      _termRoots = const {};
      return;
    }
    final raw = jsonDecode(
      await _bundle.loadString('assets/quran/roots.json'),
    ) as Map<String, dynamic>;
    source = raw['source'] as String? ?? '';
    _roots = raw['roots'] as Map<String, dynamic>;
    final terms = jsonDecode(
      await _bundle.loadString('assets/quran/term_roots.json'),
    ) as Map<String, dynamic>;
    _termRoots = (terms['roots'] as Map<String, dynamic>)
        .cast<String, String>();
  }

  /// The root a glossary term is built on, if the app knows it.
  Future<String?> rootOfTerm(String termId) async {
    await _loadRoots();
    return _termRoots![termId];
  }

  Future<QuranRoot?> root(String root) async {
    await _loadRoots();
    final r = _roots![root] as Map<String, dynamic>?;
    if (r == null) return null;
    final occ = (r['occ'] as String).isEmpty
        ? const <Occurrence>[]
        : [
            for (final o in (r['occ'] as String).split(' '))
              if (o.split(':') case [final s, final a, final w])
                Occurrence(int.parse(s), int.parse(a), int.parse(w)),
          ];
    return QuranRoot(
      root: root,
      transliteration: r['t'] as String,
      meaning: r['m'] as String?,
      forms: [
        for (final f in (r['forms'] as List).cast<List>())
          RootForm(f[0] as String, f[1] as String, f[2] as int),
      ],
      occurrences: occ,
    );
  }

  /// The Arabic text of a verse, e.g. verse('2:222').
  Future<String?> verse(String ref) async {
    if (_verses == null) {
      await _loadRoots();
      if (_roots!.isEmpty) return null;
      final raw = await _bundle.loadString('assets/quran/verses.tsv');
      _verses = {
        for (final line in const LineSplitter().convert(raw))
          if (line.split('\t') case [final s, final a, final text])
            '$s:$a': text,
      };
    }
    return _verses![ref];
  }
}

/// Sura names, in the transliteration the app uses, by number.
const suraNames = [
  '',
  'al-Fatiha',
  'al-Baqara',
  "Al 'Imran",
  "al-Nisa'",
  "al-Ma'ida",
  "al-An'am",
  "al-A'raf",
  'al-Anfal',
  'al-Tawba',
  'Yunus',
  'Hud',
  'Yusuf',
  "al-Ra'd",
  'Ibrahim',
  'al-Hijr',
  'al-Nahl',
  "al-Isra'",
  'al-Kahf',
  'Maryam',
  'Ta Ha',
  "al-Anbiya'",
  'al-Hajj',
  "al-Mu'minun",
  'al-Nur',
  'al-Furqan',
  "al-Shu'ara'",
  'al-Naml',
  'al-Qasas',
  "al-'Ankabut",
  'al-Rum',
  'Luqman',
  'al-Sajda',
  'al-Ahzab',
  "Saba'",
  'Fatir',
  'Ya Sin',
  'al-Saffat',
  'Sad',
  'al-Zumar',
  'Ghafir',
  'Fussilat',
  'al-Shura',
  'al-Zukhruf',
  'al-Dukhan',
  'al-Jathiya',
  'al-Ahqaf',
  'Muhammad',
  'al-Fath',
  'al-Hujurat',
  'Qaf',
  'al-Dhariyat',
  'al-Tur',
  'al-Najm',
  'al-Qamar',
  'al-Rahman',
  "al-Waqi'a",
  'al-Hadid',
  'al-Mujadila',
  'al-Hashr',
  'al-Mumtahana',
  'al-Saff',
  "al-Jumu'a",
  'al-Munafiqun',
  'al-Taghabun',
  'al-Talaq',
  'al-Tahrim',
  'al-Mulk',
  'al-Qalam',
  'al-Haqqa',
  "al-Ma'arij",
  'Nuh',
  'al-Jinn',
  'al-Muzzammil',
  'al-Muddaththir',
  'al-Qiyama',
  'al-Insan',
  'al-Mursalat',
  "al-Naba'",
  "al-Nazi'at",
  "'Abasa",
  'al-Takwir',
  'al-Infitar',
  'al-Mutaffifin',
  'al-Inshiqaq',
  'al-Buruj',
  'al-Tariq',
  "al-A'la",
  'al-Ghashiya',
  'al-Fajr',
  'al-Balad',
  'al-Shams',
  'al-Layl',
  'al-Duha',
  'al-Sharh',
  'al-Tin',
  "al-'Alaq",
  'al-Qadr',
  'al-Bayyina',
  'al-Zalzala',
  "al-'Adiyat",
  "al-Qari'a",
  'al-Takathur',
  "al-'Asr",
  'al-Humaza',
  'al-Fil',
  'Quraysh',
  "al-Ma'un",
  'al-Kawthar',
  'al-Kafirun',
  'al-Nasr',
  'al-Masad',
  'al-Ikhlas',
  'al-Falaq',
  'al-Nas',
];
