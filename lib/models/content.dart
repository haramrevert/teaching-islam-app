import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color, Colors, HSLColor;

Color parseHex(String hex) {
  final value = int.parse(hex.replaceFirst('#', ''), radix: 16);
  return Color(0xFF000000 | value);
}

class Family {
  Family({required this.id, required this.name});

  factory Family.fromJson(Map<String, dynamic> json) =>
      Family(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;
}

class Module {
  Module({required this.id, required this.title, required this.lessonIds});

  factory Module.fromJson(Map<String, dynamic> json) => Module(
    id: json['id'] as String,
    title: json['title'] as String,
    lessonIds: (json['lessons'] as List).cast<String>(),
  );

  final String id;
  final String title;
  final List<String> lessonIds;
}

class Section {
  Section({
    required this.id,
    required this.order,
    required this.title,
    required this.short,
    this.arabic,
    this.transliteration,
    required this.family,
    required this.color,
    required this.tint,
    required this.description,
    required this.modules,
  });

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    id: json['id'] as String,
    order: json['order'] as int,
    title: json['title'] as String,
    short: json['short'] as String,
    arabic: json['arabic'] as String?,
    transliteration: json['transliteration'] as String?,
    family: json['family'] as String,
    color: parseHex(json['color'] as String),
    tint: parseHex(json['tint'] as String),
    description: json['description'] as String,
    modules: (json['modules'] as List)
        .map((m) => Module.fromJson(m as Map<String, dynamic>))
        .toList(),
  );

  /// The section colour, darkened where needed so that text in it stays readable
  /// (WCAG AA, 4.5:1) on the section's tint and on its 14% wash over white.
  late final Color ink = readableOn([
    tint,
    Color.alphaBlend(color.withValues(alpha: 0.14), Colors.white),
  ], color);

  final String id;
  final int order;
  final String title;

  /// A plain English name of one to three words, for labels and the knowledge map.
  final String short;

  /// The tradition's own word for the subject, where there is one to learn.
  final String? arabic;
  final String? transliteration;
  final String family;
  final Color color;
  final Color tint;
  final String description;
  final List<Module> modules;
}

/// Who holds a position, or who a block is shown to. A null field means "any".
class Group {
  const Group({this.tradition, this.madhab, this.aqeedah, this.label});

  factory Group.fromJson(Map<String, dynamic> json) => Group(
    tradition: json['tradition'] as String?,
    madhab: json['madhab'] as String?,
    aqeedah: json['aqeedah'] as String?,
    label: json['label'] as String?,
  );

  final String? tradition;
  final String? madhab;
  final String? aqeedah;
  final String? label;
}

class Lesson {
  Lesson({
    required this.id,
    required this.section,
    required this.module,
    required this.order,
    required this.stage,
    required this.title,
    required this.summary,
    required this.blocks,
    required this.status,
    required this.terms,
    this.openIssues = const [],
  });

  /// Stands in for a lesson file that is missing or malformed, so one bad file
  /// cannot stop the app from starting.
  factory Lesson.broken(
    String id, {
    required String section,
    required String module,
    required int order,
  }) => Lesson(
    id: id,
    section: section,
    module: module,
    order: order,
    stage: 'specialist',
    title: 'Lesson could not be loaded',
    summary: 'This lesson\'s file could not be read.',
    blocks: const [
      {
        'type': 'text',
        'markdown':
            'This lesson could not be loaded. It will be repaired in an update; '
            'the rest of the app works as usual.',
      },
    ],
    status: 'broken',
    terms: const [],
  );

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
    id: json['id'] as String,
    section: json['section'] as String,
    module: json['module'] as String,
    order: json['order'] as int,
    stage: json['stage'] as String,
    title: json['title'] as String,
    summary: json['summary'] as String,
    blocks: (json['blocks'] as List).cast<Map<String, dynamic>>(),
    status: (json['review'] as Map<String, dynamic>)['status'] as String,
    terms: ((json['terms'] as List?) ?? const []).cast<String>(),
    openIssues:
        (((json['review'] as Map<String, dynamic>)['openIssues'] as List?) ??
                const [])
            .cast<String>(),
  );

  final String id;
  final String section;
  final String module;
  final int order;
  final String stage;
  final String title;
  final String summary;

  /// Raw blocks; rendered by type in the lesson screen.
  final List<Map<String, dynamic>> blocks;
  final String status;

  /// What is still unchecked in this lesson; shown to the learner at the end.
  final List<String> openIssues;
  final List<String> terms;

  bool get isPlaceholder => status == 'placeholder';
}

class RoadmapStep {
  RoadmapStep({this.lessonId, this.choice, this.when});

  factory RoadmapStep.fromJson(Map<String, dynamic> json) => RoadmapStep(
    lessonId: json['lesson'] as String?,
    choice: json['choice'] as String?,
    when: json['when'] as Map<String, dynamic>?,
  );

  final String? lessonId;
  final String? choice;
  final Map<String, dynamic>? when;
}

class RoadmapStage {
  RoadmapStage({
    required this.id,
    required this.title,
    required this.summary,
    required this.steps,
    this.when,
    this.optionalFor = const [],
  });

  factory RoadmapStage.fromJson(Map<String, dynamic> json) => RoadmapStage(
    id: json['id'] as String,
    title: json['title'] as String,
    summary: json['summary'] as String,
    when: json['when'] as Map<String, dynamic>?,
    optionalFor: ((json['optionalFor'] as List?) ?? const []).cast<String>(),
    steps: (json['steps'] as List)
        .map((s) => RoadmapStep.fromJson(s as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String title;
  final String summary;
  final Map<String, dynamic>? when;

  /// Knowledge levels for which this stage is marked optional.
  final List<String> optionalFor;
  final List<RoadmapStep> steps;
}

/// A short book record, used to format citations until full Library profiles exist.
class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    this.died,
    this.school,
    this.edition,
    this.url,
  });

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    died: json['died'] as int?,
    school: json['school'] as String?,
    edition: json['edition'] as String?,
    url: json['url'] as String?,
  );

  final String id;
  final String title;
  final String author;
  final int? died;
  final String? school;
  final String? edition;
  final String? url;
}

/// The display form of a term listed under "Words in this lesson".
class Term {
  const Term({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.translation,
  });

  factory Term.fromJson(Map<String, dynamic> json) => Term(
    id: json['id'] as String,
    arabic: json['arabic'] as String,
    transliteration: json['transliteration'] as String,
    translation: json['translation'] as String,
  );

  final String id;
  final String arabic;
  final String transliteration;
  final String translation;
}

/// A readable name for an id such as `al-bukhari` ("al-Bukhari") or `ibn-kathir` ("Ibn Kathir").
String displayName(String id) {
  final out = StringBuffer();
  final words = id.split('-').where((w) => w.isNotEmpty).toList();
  for (final (i, w) in words.indexed) {
    final article = w == 'al' && i < words.length - 1;
    out.write(article ? 'al' : w[0].toUpperCase() + w.substring(1));
    if (i < words.length - 1) out.write(article ? '-' : ' ');
  }
  return out.toString();
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// [color], darkened step by step until it reaches 4.5:1 contrast on every background.
Color readableOn(List<Color> backgrounds, Color color, {double ratio = 4.6}) {
  var hsl = HSLColor.fromColor(color);
  var c = color;
  while (backgrounds.any((b) => _contrast(c, b) < ratio) &&
      hsl.lightness > 0.02) {
    hsl = hsl.withLightness(math.max(0, hsl.lightness - 0.02));
    c = hsl.toColor();
  }
  return c;
}
