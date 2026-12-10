import 'package:material_ui/material_ui.dart' show Color;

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
        family: json['family'] as String,
        color: parseHex(json['color'] as String),
        tint: parseHex(json['tint'] as String),
        description: json['description'] as String,
        modules: (json['modules'] as List)
            .map((m) => Module.fromJson(m as Map<String, dynamic>))
            .toList(),
      );

  final String id;
  final int order;
  final String title;
  final String short;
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
  });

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
  final List<String> terms;

  bool get isPlaceholder => status == 'placeholder';
}
