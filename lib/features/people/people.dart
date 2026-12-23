import '../../models/content.dart';

/// A person the lessons name often: a short card on who they were and why they matter.
class Person {
  Person({
    required this.id,
    required this.name,
    required this.arabic,
    required this.transliteration,
    required this.role,
    required this.why,
    required this.sources,
    this.died,
    this.diedNote,
    this.also = const [],
    this.notWhen = const [],
    this.nameMeaning,
    this.notToConfuse,
  });

  factory Person.fromJson(Map<String, dynamic> json) => Person(
    id: json['id'] as String,
    name: json['name'] as String,
    arabic: json['arabic'] as String,
    transliteration: json['transliteration'] as String,
    role: json['role'] as String,
    why: json['why'] as String,
    sources: (json['sources'] as List).cast<Map<String, dynamic>>(),
    died: json['died'] as int?,
    diedNote: json['diedNote'] as String?,
    also: ((json['also'] as List?) ?? const []).cast<String>(),
    notWhen: ((json['notWhen'] as List?) ?? const []).cast<String>(),
    nameMeaning: json['nameMeaning'] as String?,
    notToConfuse: json['notToConfuse'] as String?,
  );

  final String id;

  /// The one short name the lessons use for this person.
  final String name;
  final String arabic;
  final String transliteration;

  /// Who this is, in a few words.
  final String role;

  /// Why the learner meets this person, in one or two sentences.
  final String why;
  final List<Map<String, dynamic>> sources;
  final int? died;

  /// A second date some books give, e.g. "or 966".
  final String? diedNote;

  /// Other spellings and longer forms that lessons use.
  final List<String> also;

  /// Phrases in which the name belongs to someone else, e.g. "al-Qadi Abu Bakr".
  final List<String> notWhen;
  final String? nameMeaning;

  /// Someone with a similar name.
  final String? notToConfuse;

  String? get dates => died == null
      ? null
      : 'Died $died AH${diedNote == null ? '' : ' ($diedNote)'}';
}

/// How two people are connected, worded for each of the two cards.
class PeopleLink {
  PeopleLink({
    required this.from,
    required this.to,
    required this.fromText,
    required this.toText,
    required this.sources,
  });

  factory PeopleLink.fromJson(Map<String, dynamic> json) => PeopleLink(
    from: json['from'] as String,
    to: json['to'] as String,
    fromText: json['fromText'] as String,
    toText: json['toText'] as String,
    sources: (json['sources'] as List).cast<Map<String, dynamic>>(),
  );

  final String from;
  final String to;
  final String fromText;
  final String toText;
  final List<Map<String, dynamic>> sources;

  /// The other person, seen from [id].
  String otherThan(String id) => id == from ? to : from;

  /// The wording for the card of [id].
  String textFor(String id) => id == from ? fromText : toText;
}

/// At most five people who belong together, learned as one group.
class PeopleCircle {
  PeopleCircle({
    required this.id,
    required this.title,
    required this.story,
    required this.section,
    required this.people,
  });

  factory PeopleCircle.fromJson(Map<String, dynamic> json) => PeopleCircle(
    id: json['id'] as String,
    title: json['title'] as String,
    story: json['story'] as String,
    section: json['section'] as String,
    people: (json['people'] as List).cast<String>(),
  );

  final String id;
  final String title;

  /// What ties them together, in two or three sentences.
  final String story;

  /// The section whose colour the circle takes.
  final String section;
  final List<String> people;
}

/// A piece of lesson text; [personId] is set when it is a name that has a card.
typedef NamedRun = ({String text, String? personId});

/// Everything in people.json and lesson_people.json, ready to look up.
class PeopleIndex {
  PeopleIndex({
    required this.circles,
    required List<Person> people,
    required this.links,
    this.lessonPeople = const {},
  }) : byId = {for (final p in people) p.id: p} {
    for (final p in people) {
      for (final n in [p.name, ...p.also]) {
        _idOfName[_key(n)] = p.id;
      }
    }
    final names = [
      for (final p in people) ...[p.name, ...p.also],
    ]..sort((a, b) => b.length.compareTo(a.length));
    _names = names.isEmpty
        ? null
        : RegExp(
            // Not inside a longer name: "Umar ibn Abd al-Aziz" is not Umar.
            r"(?<![\w'-])(?<!\b[Ii]bn )(?<!\bAbu )(?<!\bUmm )(?<!\bbint )"
            r'(?<!al-Din )(?<!Musa )(?:'
            '${names.map(_pattern).join('|')}'
            r")(?![\w-]|'[a-z]{2}| ibn\b| bint\b| al-)",
          );
  }

  factory PeopleIndex.fromJson(
    Map<String, dynamic> people,
    Map<String, dynamic> lessons,
  ) => PeopleIndex(
    circles: [
      for (final c in people['circles'] as List)
        PeopleCircle.fromJson(c as Map<String, dynamic>),
    ],
    people: [
      for (final p in people['people'] as List)
        Person.fromJson(p as Map<String, dynamic>),
    ],
    links: [
      for (final l in people['links'] as List)
        PeopleLink.fromJson(l as Map<String, dynamic>),
    ],
    lessonPeople: {
      for (final e in (lessons['lessons'] as Map<String, dynamic>).entries)
        e.key: (e.value as List).cast<String>(),
    },
  );

  static final empty = PeopleIndex(
    circles: const [],
    people: const [],
    links: const [],
  );

  final List<PeopleCircle> circles;
  final Map<String, Person> byId;
  final List<PeopleLink> links;

  /// The people each lesson turns on, at most three.
  final Map<String, List<String>> lessonPeople;

  final Map<String, String> _idOfName = {};
  late final RegExp? _names;

  static String _pattern(String name) => name.startsWith('al-')
      ? '[Aa]l-${RegExp.escape(name.substring(3))}'
      : RegExp.escape(name);

  static String _key(String name) =>
      name.startsWith('Al-') ? 'al-${name.substring(3)}' : name;

  List<Person> toKnowIn(String lessonId) => [
    for (final id in lessonPeople[lessonId] ?? const <String>[]) ?byId[id],
  ];

  List<PeopleLink> linksOf(String id) => [
    for (final l in links)
      if (l.from == id || l.to == id) l,
  ];

  /// Books in the Library by this person.
  List<Book> booksBy(Person p, Iterable<Book> books) {
    final names = {p.name, ...p.also};
    return [
      for (final b in books)
        if (names.contains(b.author.replaceFirst(RegExp(r' \(.*\)$'), ''))) b,
    ];
  }

  /// Whether the name found at [m] stands inside a phrase that names another person.
  static bool _isSomeoneElse(Person p, String text, RegExpMatch m) =>
      p.notWhen.any(
        (phrase) => phrase
            .allMatches(text)
            .any((o) => o.start <= m.start && o.end >= m.end),
      );

  /// Cuts [text] at the names it knows. Each person is marked once: ids already in
  /// [seen] stay plain text, and the ones marked here are added to it.
  List<NamedRun> split(String text, Set<String> seen) {
    final out = <NamedRun>[];
    var at = 0;
    for (final m in _names?.allMatches(text) ?? const <RegExpMatch>[]) {
      final id = _idOfName[_key(m[0]!)];
      if (id == null || _isSomeoneElse(byId[id]!, text, m)) continue;
      if (!seen.add(id)) continue;
      if (m.start > at) {
        out.add((text: text.substring(at, m.start), personId: null));
      }
      out.add((text: m[0]!, personId: id));
      at = m.end;
    }
    if (at < text.length) out.add((text: text.substring(at), personId: null));
    return out;
  }
}
