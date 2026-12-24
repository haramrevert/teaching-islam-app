import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../memorize/mushaf.dart';
import 'rules.dart';

/// One place in a verse where a rule applies.
class TajweedMark {
  const TajweedMark(this.rule, this.start, this.end);

  final TajweedRule rule;

  /// Where the letter begins and ends in the verse's Arabic text.
  final int start;
  final int end;
}

/// One word of a verse, with the marks that begin in it.
class MarkedWord {
  const MarkedWord(this.text, this.start, this.marks);

  final String text;

  /// Where the word begins in the verse's Arabic text.
  final int start;
  final List<TajweedMark> marks;
}

/// A verse with its rules marked, read in one breath with a stop at the end.
class MarkedVerse {
  MarkedVerse(this.verse, this.marks) {
    var at = 0;
    for (final w in verse.words) {
      final end = at + w.length;
      words.add(
        MarkedWord(w, at, [
          for (final m in marks)
            if (m.start >= at && m.start < end) m,
        ]),
      );
      at = end + 1;
    }
  }

  final Verse verse;
  final List<TajweedMark> marks;
  final List<MarkedWord> words = [];

  int wordOf(TajweedMark mark) =>
      words.indexWhere((w) => w.marks.contains(mark));

  /// The letter that is heard after [mark], or null at the end of the verse.
  String? letterAfter(TajweedMark mark) {
    final text = verse.arabic;
    final skipAlif = text.substring(mark.start, mark.end).contains('\u064b');
    for (var i = mark.end; i < text.length; i++) {
      final c = text[i];
      if (!_isLetter(c)) continue;
      if (skipAlif && i <= mark.end + 1 && 'اى'.contains(c)) continue;
      if (i + 1 < text.length && text[i + 1] == '\u06df') continue; // not said
      return 'أإؤئ'.contains(c) ? 'ء' : c;
    }
    return null;
  }

  static bool _isLetter(String c) {
    final u = c.codeUnitAt(0);
    return u >= 0x621 && u <= 0x64a && u != 0x640;
  }
}

/// The rules of every verse. Loaded the first time the trainer opens.
class TajweedData {
  TajweedData({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle,
      mushaf = Mushaf(bundle: bundle);

  /// Shared by the trainer's screens, so that the text is read only once.
  static final TajweedData shared = TajweedData();

  final AssetBundle _bundle;
  final Mushaf mushaf;
  final Map<String, String> _marks = {};
  Future<void>? _loading;
  bool isLoaded = false;

  /// The verses in which each rule occurs, by reference.
  final Map<TajweedRule, List<String>> versesWith = {
    for (final r in TajweedRule.values) r: [],
  };

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    await mushaf.load();
    final file = await _bundle.loadString(
      'assets/quran/tajweed.txt',
      cache: false,
    );
    for (final line in file.split('\n')) {
      if (line.isEmpty) continue;
      final [s, a, marks] = line.split('|');
      final ref = '$s:$a';
      _marks[ref] = marks;
      for (final rule in TajweedRule.values) {
        if (marks.contains(rule.code)) versesWith[rule]!.add(ref);
      }
    }
    isLoaded = true;
  }

  static final _mark = RegExp(r'([A-Za-z])(\d+)(?:\.(\d+))?');

  MarkedVerse verse(String ref) => MarkedVerse(mushaf.verse(ref), [
    for (final m in _mark.allMatches(_marks[ref]!))
      TajweedMark(
        TajweedRule.byCode[m[1]]!,
        int.parse(m[2]!),
        int.parse(m[2]!) + int.parse(m[3] ?? '2'),
      ),
  ]);
}
