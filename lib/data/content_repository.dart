import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../features/people/people.dart';
import '../models/content.dart';

/// Loads the bundled content. Everything ships inside the app, so it works offline.
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, Lesson> _lessons = {};

  late final List<Family> families;
  late final List<Section> sections;
  late final List<RoadmapStage> roadmap;
  late final Map<String, Book> books;
  late final Map<String, Term> terms;

  /// Direct prerequisites of each lesson (assets/content/prerequisites.json).
  /// They advise only: no lesson is ever locked.
  Map<String, List<String>> prerequisites = const {};

  /// Short cards on the people the lessons name (people.json, lesson_people.json).
  PeopleIndex people = PeopleIndex.empty;

  Future<void> load() async {
    final raw = jsonDecode(
      await _bundle.loadString('assets/content/sections.json'),
    ) as Map<String, dynamic>;
    families = (raw['families'] as List)
        .map((f) => Family.fromJson(f as Map<String, dynamic>))
        .toList();
    sections =
        (raw['sections'] as List)
            .map((s) => Section.fromJson(s as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final road = jsonDecode(
      await _bundle.loadString('assets/content/roadmap.json'),
    ) as Map<String, dynamic>;
    roadmap = (road['stages'] as List)
        .map((s) => RoadmapStage.fromJson(s as Map<String, dynamic>))
        .toList();
    final bookRaw = jsonDecode(
      await _bundle.loadString('assets/content/books.json'),
    ) as Map<String, dynamic>;
    books = {
      for (final b in bookRaw['books'] as List)
        (b as Map<String, dynamic>)['id'] as String: Book.fromJson(b),
    };
    final termRaw = jsonDecode(
      await _bundle.loadString('assets/content/terms.json'),
    ) as Map<String, dynamic>;
    terms = {
      for (final t in termRaw['terms'] as List)
        (t as Map<String, dynamic>)['id'] as String: Term.fromJson(t),
    };
    try {
      final pre = jsonDecode(
        await _bundle.loadString('assets/content/prerequisites.json'),
      ) as Map<String, dynamic>;
      prerequisites = {
        for (final e in (pre['lessons'] as Map<String, dynamic>).entries)
          e.key: (e.value as List).cast<String>(),
      };
    } catch (e) {
      // Without the graph the app still works; lessons just show no "Builds on" links.
      debugPrint('Could not load prerequisites: $e');
    }
    try {
      Future<Map<String, dynamic>> read(String name) async =>
          jsonDecode(await _bundle.loadString('assets/content/$name'))
              as Map<String, dynamic>;
      people = PeopleIndex.fromJson(
        await read('people.json'),
        await read('lesson_people.json'),
      );
    } catch (e) {
      // Without the cards the lessons still read as before; names are plain text.
      debugPrint('Could not load people: $e');
    }
    await Future.wait([
      for (final s in sections)
        for (final m in s.modules)
          for (final id in m.lessonIds) lesson(id),
    ]);
  }

  /// The lessons [id] builds on, in the order listed.
  List<String> prerequisitesOf(String id) => [
    for (final p in prerequisites[id] ?? const <String>[])
      if (_lessons.containsKey(p)) p,
  ];

  /// The lessons that build on [id].
  List<String> leadsTo(String id) => [
    for (final e in prerequisites.entries)
      if (e.value.contains(id) && _lessons.containsKey(e.key)) e.key,
  ];

  /// Whether [id] is a lesson listed in this version of the app.
  bool hasLesson(String id) =>
      _lessons.containsKey(id) &&
      sections.any((s) => s.modules.any((m) => m.lessonIds.contains(id)));

  /// A lesson already loaded at start-up.
  Lesson lessonNow(String id) => _lessons[id]!;

  Section sectionOfLesson(String lessonId) =>
      section(lessonId.split('.').first);

  Section section(String id) => sections.firstWhere((s) => s.id == id);

  /// Lessons whose file could not be read, with the reason. Empty in a good build.
  final Map<String, String> brokenLessons = {};

  Future<Lesson> lesson(String id) async {
    final cached = _lessons[id];
    if (cached != null) return cached;
    try {
      final raw = jsonDecode(
        await _bundle.loadString('assets/content/lessons/$id.json'),
      ) as Map<String, dynamic>;
      return _lessons[id] = Lesson.fromJson(raw);
    } catch (e) {
      // One bad file must not blank the whole app: show a stand-in lesson instead.
      debugPrint('Could not load lesson $id: $e');
      brokenLessons[id] = '$e';
      final section = sections.firstWhere(
        (s) => s.modules.any((m) => m.lessonIds.contains(id)),
        orElse: () => sections.first,
      );
      final module = section.modules.firstWhere(
        (m) => m.lessonIds.contains(id),
        orElse: () => section.modules.first,
      );
      return _lessons[id] = Lesson.broken(
        id,
        section: section.id,
        module: module.id,
        order: module.lessonIds.indexOf(id) + 1,
      );
    }
  }
}
