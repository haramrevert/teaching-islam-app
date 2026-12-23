import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart';

import '../../data/content_repository.dart';

/// One step of a skill tree. For a lesson the id is the lesson's id.
class TreeTopic {
  const TreeTopic({
    required this.id,
    required this.title,
    this.requires = const [],
    this.links = const [],
    this.written = true,
    this.open,
  });

  final String id;
  final String title;

  /// Topics of the same tree that must be passed before this one opens.
  final List<String> requires;

  /// Written topics of other trees that this one builds on. They never lock it.
  final List<String> links;

  /// False for a lesson that is not written yet. It is shown, but never stands in the way.
  final bool written;

  /// Opens the topic's own screen. Null for lessons, which the tree opens itself.
  final void Function(BuildContext context)? open;
}

/// A group of topics. Its mixed test at the end is optional.
class TreeBranch {
  const TreeBranch({
    required this.id,
    required this.title,
    required this.topics,
  });

  final String id;
  final String title;
  final List<TreeTopic> topics;

  List<TreeTopic> get written => [
    for (final t in topics)
      if (t.written) t,
  ];
}

class TreeDef {
  TreeDef({
    required this.id,
    required this.title,
    required this.color,
    required this.branches,
  });

  final String id;
  final String title;
  final Color color;
  final List<TreeBranch> branches;

  late final Map<String, TreeTopic> _byId = {
    for (final b in branches)
      for (final t in b.topics) t.id: t,
  };

  List<TreeTopic> get written => [for (final b in branches) ...b.written];

  TreeTopic? topic(String id) => _byId[id];

  /// The key under which a branch's mixed test is saved.
  String branchKey(TreeBranch b) => '$id/${b.id}';

  /// The written topics directly before [topicId]. A topic that is not written yet is
  /// replaced by the ones before it.
  Set<String> before(String topicId) {
    final out = <String>{};
    final seen = <String>{};
    void add(String id) {
      for (final r in _byId[id]?.requires ?? const <String>[]) {
        final t = _byId[r];
        if (t == null || !seen.add(r)) continue;
        if (t.written) {
          out.add(r);
        } else {
          add(r);
        }
      }
    }

    add(topicId);
    return out..remove(topicId);
  }

  /// Every written topic that must be passed to reach [topicId] and is not in [met],
  /// earliest first.
  List<String> missingFor(String topicId, bool Function(String id) met) {
    final out = <String>[];
    final seen = <String>{};
    void visit(String id) {
      for (final r in before(id)) {
        if (met(r) || !seen.add(r)) continue;
        visit(r);
        out.add(r);
      }
    }

    visit(topicId);
    return out;
  }
}

enum TopicState { planned, locked, open, passed, rooted }

/// Trees that are not made of lessons, such as memorizing. Added once at start-up.
final List<TreeDef> _extraTrees = [];

/// Adds a tree beside the subjects' own, or replaces the one with the same id.
void registerTree(TreeDef tree) {
  _extraTrees
    ..removeWhere((t) => t.id == tree.id)
    ..add(tree);
}

/// Every tree of the app: one per section, then the registered ones.
class SkillTrees {
  SkillTrees._(this._sections);

  /// Makes a tree of each section. Branches come from `trees.json`; a module it does not
  /// name becomes a branch of its own.
  factory SkillTrees.of(
    ContentRepository content, [
    Map<String, dynamic> groups = const {},
  ]) => SkillTrees._([
    for (final s in content.sections)
      () {
        final modules = {for (final m in s.modules) m.id: m};
        TreeBranch branch(String id, String title, List<String> moduleIds) =>
            TreeBranch(
              id: id,
              title: title,
              topics: [
                for (final m in moduleIds)
                  for (final l in modules.remove(m)?.lessonIds ?? const [])
                    TreeTopic(
                      id: l,
                      title: content.lessonNow(l).title,
                      written:
                          !content.lessonNow(l).isPlaceholder &&
                          content.lessonNow(l).status != 'broken',
                      requires: [
                        for (final p in content.prerequisitesOf(l))
                          if (content.sectionOfLesson(p).id == s.id) p,
                      ],
                      links: [
                        for (final p in content.prerequisitesOf(l))
                          if (content.sectionOfLesson(p).id != s.id &&
                              !content.lessonNow(p).isPlaceholder)
                            p,
                      ],
                    ),
              ],
            );
        final grouped = [
          for (final g
              in ((groups[s.id] as List?) ?? const [])
                  .cast<Map<String, dynamic>>())
            branch(
              g['id'] as String,
              g['title'] as String,
              (g['modules'] as List).cast<String>(),
            ),
        ];
        return TreeDef(
          id: s.id,
          title: s.title,
          color: s.color,
          branches: [
            for (final b in [
              ...grouped,
              for (final m in modules.values.toList())
                branch('m-${m.id}', m.title, [m.id]),
            ])
              if (b.topics.isNotEmpty) b,
          ],
        );
      }(),
  ]);

  static Future<SkillTrees> load(
    ContentRepository content, {
    AssetBundle? bundle,
  }) async {
    var groups = const <String, dynamic>{};
    try {
      final raw = jsonDecode(
        await (bundle ?? rootBundle).loadString('assets/content/trees.json'),
      ) as Map<String, dynamic>;
      groups = raw['trees'] as Map<String, dynamic>;
    } catch (e) {
      // Without the grouping every module is its own branch; the trees still work.
      debugPrint('Could not load tree branches: $e');
    }
    return SkillTrees.of(content, groups);
  }

  final List<TreeDef> _sections;

  List<TreeDef> get all => [..._sections, ..._extraTrees];

  TreeDef? byId(String id) => all.where((t) => t.id == id).firstOrNull;
}

/// Makes the trees available to every screen.
class TreesScope extends InheritedWidget {
  const TreesScope({super.key, required this.trees, required super.child});

  final SkillTrees trees;

  static SkillTrees? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TreesScope>()?.trees;

  @override
  bool updateShouldNotify(TreesScope oldWidget) => trees != oldWidget.trees;
}
