import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart';

/// One verse of the Quran: the Arabic as Tanzil publishes it, how it sounds, and
/// Pickthall's English.
class Verse {
  Verse(
    this.sura,
    this.number,
    this.arabic,
    this.transliteration,
    this.english,
  );

  final int sura;
  final int number;
  final String arabic;
  final String transliteration;
  final String english;

  /// For example 112:1.
  String get ref => '$sura:$number';

  /// The Arabic words as printed. A pause sign stays with the word before it, and the
  /// sign that opens a quarter with the word after it.
  late final List<String> words = _words();

  /// How each word sounds, one entry for each of [words].
  late final List<String> spoken = transliteration.split(' ');

  List<String> _words() {
    final out = <String>[];
    var opening = '';
    for (final part in arabic.split(' ')) {
      if (part == '\u06de') {
        opening = '$part ';
      } else if (part.length == 1 && _signs.contains(part) && out.isNotEmpty) {
        out.last = '${out.last} $part';
      } else {
        out.add('$opening$part');
        opening = '';
      }
    }
    return out;
  }

  /// Pause signs, the mark of a prostration, and the small s of a short silence.
  static const _signs = '\u06d6\u06d7\u06d8\u06d9\u06da\u06db\u06dc\u06e9';
}

/// The whole Quran, verse by verse. Loaded the first time it is needed, because most
/// days in the app don't need it. tool/check_quran.py checks the three files.
class Mushaf {
  Mushaf({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<void>? _loading;
  List<List<Verse>>? _suras;

  bool get isLoaded => _suras != null;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    const dir = 'assets/quran/mushaf';
    final files = await Future.wait([
      for (final name in ['tanzil-uthmani', 'transliteration', 'pickthall'])
        _bundle.loadString('$dir/$name.txt', cache: false),
    ]);
    final [arabic, spoken, english] = files.map(_lines).toList();
    final suras = List.generate(115, (_) => <Verse>[]);
    for (var i = 0; i < arabic.length; i++) {
      final [s, a, text] = arabic[i].split('|');
      final sura = int.parse(s);
      final verse = int.parse(a);
      suras[sura].add(
        Verse(
          sura,
          verse,
          text,
          _textOf(spoken[i], '$s|$a|'),
          _textOf(english[i], '$s|$a|'),
        ),
      );
    }
    _suras = suras;
  }

  static List<String> _lines(String file) => [
    for (final line in file.split('\n'))
      if (line.isNotEmpty && !line.startsWith('#')) line,
  ];

  static String _textOf(String line, String start) {
    if (!line.startsWith(start)) {
      throw FormatException('Expected verse $start', line);
    }
    return line.substring(start.length);
  }

  /// The verses of a sura (1 to 114), in order.
  List<Verse> sura(int number) => _suras![number];

  /// A verse by reference, for example 112:1.
  Verse verse(String ref) {
    final [s, a] = ref.split(':');
    return _suras![int.parse(s)][int.parse(a) - 1];
  }
}

/// How many verses each sura has, so that lists can show it before the text is loaded.
const suraLengths = [
  0,
  7,
  286,
  200,
  176,
  120,
  165,
  206,
  75,
  129,
  109,
  123,
  111,
  43,
  52,
  99,
  128, //
  111,
  110,
  98,
  135,
  112,
  78,
  118,
  64,
  77,
  227,
  93,
  88,
  69,
  60,
  34,
  30,
  73,
  54, //
  45,
  83,
  182,
  88,
  75,
  85,
  54,
  53,
  89,
  59,
  37,
  35,
  38,
  29,
  18,
  45,
  60,
  49,
  62, //
  55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, //
  20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, //
  21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
];

class MushafScope extends InheritedWidget {
  const MushafScope({super.key, required this.mushaf, required super.child});

  final Mushaf mushaf;

  static Mushaf of(BuildContext context) => maybeOf(context)!;

  static Mushaf? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MushafScope>()?.mushaf;

  @override
  bool updateShouldNotify(MushafScope oldWidget) => mushaf != oldWidget.mushaf;
}
