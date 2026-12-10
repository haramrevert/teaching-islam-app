import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/content.dart';

/// Loads the bundled content. Everything ships inside the app, so it works offline.
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, Lesson> _lessons = {};

  late final List<Family> families;
  late final List<Section> sections;

  Future<void> load() async {
    final raw = jsonDecode(await _bundle.loadString('assets/content/sections.json'))
        as Map<String, dynamic>;
    families = (raw['families'] as List)
        .map((f) => Family.fromJson(f as Map<String, dynamic>))
        .toList();
    sections = (raw['sections'] as List)
        .map((s) => Section.fromJson(s as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  Section section(String id) => sections.firstWhere((s) => s.id == id);

  Future<Lesson> lesson(String id) async {
    final cached = _lessons[id];
    if (cached != null) return cached;
    final raw = jsonDecode(await _bundle.loadString('assets/content/lessons/$id.json'))
        as Map<String, dynamic>;
    return _lessons[id] = Lesson.fromJson(raw);
  }
}
