import '../../data/content_repository.dart';
import '../library/library.dart' show bookUses;

/// What the web is made of.
enum WebKind {
  topic('Topic'),
  person('Person'),
  book('Book'),
  word('Word');

  const WebKind(this.label);

  final String label;
}

typedef WebKey = (WebKind kind, String id);

/// One end of a connection: what it leads to, and in what way.
class WebLink {
  const WebLink(this.to, this.words);

  final WebKey to;

  /// What [to] is for the one it is listed at. It stands under the name of [to].
  final String words;
}

class WebItem {
  WebItem(this.key, this.title, {this.about = ''});

  final WebKey key;
  final String title;
  final String about;

  /// The closest first: see [WebIndex].
  List<WebLink> links = const [];

  WebKind get kind => key.$1;
  String get id => key.$2;
}

/// Topics, people, books and words, joined wherever the lessons join them. Nothing is guessed:
/// every connection comes from a content file.
class WebIndex {
  WebIndex._(this.items);

  /// Made once for each content, because it reads every lesson.
  factory WebIndex.of(ContentRepository content) =>
      _made[content] ??= WebIndex._build(content);

  static final _made = Expando<WebIndex>();

  factory WebIndex._build(ContentRepository content) {
    final items = <WebKey, WebItem>{};
    void add(WebItem i) => items[i.key] = i;
    final lessons = [
      for (final s in content.sections)
        for (final m in s.modules)
          for (final id in m.lessonIds)
            if (content.lessonNow(id) case final l
                when !l.isPlaceholder && l.status != 'broken')
              l,
    ];
    for (final l in lessons) {
      add(WebItem((WebKind.topic, l.id), l.title, about: l.summary));
    }
    for (final p in content.people.byId.values) {
      add(
        WebItem((WebKind.person, p.id), p.name, about: '${p.role}. ${p.why}'),
      );
    }
    for (final b in content.books.values) {
      add(WebItem((WebKind.book, b.id), b.title, about: 'By ${b.author}.'));
    }
    for (final t in content.terms.values) {
      add(
        WebItem((WebKind.word, t.id), t.transliteration, about: t.translation),
      );
    }

    // For each item its links in groups, the most telling group first.
    final groups = <WebKey, Map<int, List<WebLink>>>{};
    final joined = <(WebKey, WebKey)>{};
    void join(
      WebKey a,
      WebKey b,
      String fromA,
      String fromB, {
      required int groupA,
      required int groupB,
    }) {
      if (a == b || !items.containsKey(a) || !items.containsKey(b)) return;
      if (!joined.add((a, b)) || !joined.add((b, a))) return;
      ((groups[a] ??= {})[groupA] ??= []).add(WebLink(b, fromA));
      ((groups[b] ??= {})[groupB] ??= []).add(WebLink(a, fromB));
    }

    for (final l in content.people.links) {
      join(
        (WebKind.person, l.from),
        (WebKind.person, l.to),
        // Each text speaks about its own person, so it stands under that one's name.
        l.toText,
        l.fromText,
        groupA: 0,
        groupB: 0,
      );
    }
    for (final p in content.people.byId.values) {
      for (final b in content.people.booksBy(p, content.books.values)) {
        join(
          (WebKind.person, p.id),
          (WebKind.book, b.id),
          'A book of theirs',
          'Wrote this book',
          groupA: 2,
          groupB: 0,
        );
      }
    }
    for (final l in lessons) {
      final me = (WebKind.topic, l.id);
      for (final id in content.prerequisitesOf(l.id)) {
        join(
          me,
          (WebKind.topic, id),
          'Comes before this topic',
          'Builds on this topic',
          groupA: 0,
          groupB: 1,
        );
      }
      for (final p in content.people.toKnowIn(l.id)) {
        join(
          me,
          (WebKind.person, p.id),
          'A person to know in this topic',
          'A topic to know them by',
          groupA: 2,
          groupB: 1,
        );
      }
      // The words to learn first are the closest.
      for (final id in {...content.keyWordsOf(l), ...l.terms}) {
        join(
          me,
          (WebKind.word, id),
          'A word of this topic',
          'A topic with this word',
          groupA: 4,
          groupB: 0,
        );
      }
    }
    for (final MapEntry(key: book, value: uses) in bookUses(content).entries) {
      // Where it is quoted most, it is closest.
      for (final u in [...uses]..sort((a, b) => b.quotes.compareTo(a.quotes))) {
        join(
          (WebKind.topic, u.lessonId),
          (WebKind.book, book),
          'Quoted in this topic',
          'A topic that quotes it',
          groupA: 3,
          groupB: 1,
        );
      }
    }

    // Two of each group in turn, so that the few that fit on the picture show every kind.
    for (final MapEntry(:key, :value) in groups.entries) {
      final lists = [for (final g in value.keys.toList()..sort()) value[g]!];
      final longest = lists
          .map((l) => l.length)
          .fold(0, (a, b) => a > b ? a : b);
      items[key]!.links = [
        for (var i = 0; i < longest; i += 2)
          for (final l in lists) ...l.skip(i).take(2),
      ];
    }
    return WebIndex._(items);
  }

  final Map<WebKey, WebItem> items;

  WebItem? operator [](WebKey key) => items[key];
}
