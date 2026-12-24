import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../review/review_store.dart';
import 'rhythm.dart';

/// How much XP each kind of work is worth. Recalling something days later is worth the most
/// over time, because that is what makes it stay; see docs/gamification-research.md.
abstract final class Xp {
  static const read = 10;
  static const passed = 20;
  static const rooted = 25;
  static const branchTest = 40;

  /// A Quran verse learned by heart.
  static const verse = 5;

  /// A question that was due but not remembered: trying to recall it still helps.
  static const tried = 1;

  /// A due question remembered after [days] days.
  static int recalled(int days) => days >= 30
      ? 12
      : days >= 7
      ? 8
      : 4;
}

/// Something worth a moment's attention, from small to big. When several happen together
/// only the biggest is shown.
enum MomentKind {
  goalReached,
  topicPassed,
  topicRooted,
  branchPassed,
  levelGained,
  treeFinished,
}

class GameMoment {
  const GameMoment(this.kind, {this.tree, this.topic});

  final MomentKind kind;

  /// The tree it happened in, and the topic, or for a branch its `TreeDef.branchKey`.
  final String? tree;
  final String? topic;
}

/// XP, levels, passed topics and study days. Everything stays on the device.
///
/// XP is only ever added. It never depends on which tradition or school a learner chose.
class GameStore extends ChangeNotifier {
  GameStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  static const _key = 'game.v1';

  bool _on = true;
  int _xp = 0;
  bool _migrated = false;
  bool _goalChosen = false;
  String? _plan;
  final Map<String, int> _bySection = {};
  final Set<String> _awarded = {};
  final Set<String> _passed = {};
  final Set<String> _rooted = {};
  final Set<String> _recalledLater = {};
  final Set<String> _days = {};
  final Map<String, int> _goals = {};

  /// XP by week, under the Monday, and the part of it that came from recalling things on a
  /// later day. Credit for work done before the game layer is in neither.
  final Map<String, int> _weekXp = {};
  final Map<String, int> _weekRecallXp = {};
  final Map<String, String> _look = {};

  /// Rewards the learner has been told about. Null until the first look, so that what was
  /// earned before rewards existed is not announced all at once.
  Set<String>? _told;
  final List<GameMoment> _moments = [];

  void signal(GameMoment moment) => _moments.add(moment);

  /// The biggest thing that happened since this was last asked, or null.
  GameMoment? takeMoment() {
    if (_moments.isEmpty) return null;
    final biggest = _moments.reduce(
      (a, b) => b.kind.index > a.kind.index ? b : a,
    );
    _moments.clear();
    return biggest;
  }

  /// Whether the learner wants to see the game layer. Progress is kept either way.
  bool get on => _on;
  int get xp => _xp;
  int get level => levelFor(_xp);

  /// Whether the learner has done anything that counts yet.
  bool get started => _xp > 0 || _days.isNotEmpty;

  /// Whether the learner studied on a day before this one.
  bool get studiedBefore {
    final today = dayKey(_clock());
    return _days.any((d) => d != today);
  }

  /// XP earned in the current level, and how much the level needs.
  int get xpInLevel => _xp - xpForLevel(level);
  int get xpOfLevel => xpForLevel(level + 1) - xpForLevel(level);
  int xpIn(String section) => _bySection[section] ?? 0;

  /// XP earned in the week of [day], which starts on Monday.
  int xpInWeekOf(DateTime day) => _weekXp[dayKey(mondayOf(day))] ?? 0;

  /// The part of [xpInWeekOf] for things recalled a day or more later.
  int recallXpInWeekOf(DateTime day) =>
      _weekRecallXp[dayKey(mondayOf(day))] ?? 0;

  /// Topics whose knowledge check was passed.
  Set<String> get passed => Set.of(_passed);

  /// Passed topics that were also recalled on a later day.
  Set<String> get rooted => Set.of(_rooted);

  /// Branches whose mixed test was passed, by `TreeDef.branchKey`.
  bool passedBranch(String key) => _awarded.contains('branch:$key');
  int get branchTests => _awarded.where((k) => k.startsWith('branch:')).length;
  int branchTestsIn(String section) =>
      _awarded.where((k) => k.startsWith('branch:$section/')).length;
  bool isRecalledLater(String questionId) =>
      _recalledLater.contains(questionId);

  bool wasAwarded(String key) => _awarded.contains(key);

  /// Whether credit for work done before the game layer existed was given.
  bool get migrated => _migrated;

  bool get goalChosen => _goalChosen;

  /// When the learner plans to study, in their own words.
  String? get plan => _plan;

  Rhythm get rhythm =>
      Rhythm.from(studied: _days, goals: _goals, today: _clock());

  /// Total XP at which [level] starts: 0, 50, 150, 300, 500...
  static int xpForLevel(int level) => 25 * level * (level - 1);

  static int levelFor(int xp) {
    var level = 1;
    while (xpForLevel(level + 1) <= xp) {
      level++;
    }
    return level;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    _clear();
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        Set<String> strings(String k) =>
            ((j[k] as List?) ?? const []).cast<String>().toSet();
        Map<String, int> numbers(String k) =>
            ((j[k] as Map<String, dynamic>?) ?? const {}).cast<String, int>();
        // Everything is read before anything is kept, so a damaged file is all or nothing.
        final sections = Map.of(numbers('bySection'));
        final goals = Map.of(numbers('goals'));
        final weekXp = Map.of(numbers('weekXp'));
        final weekRecallXp = Map.of(numbers('weekRecallXp'));
        final days = strings('days')..forEach(parseDay);
        final xp = j['xp'] as int;
        final on = j['on'] as bool? ?? true;
        final migrated = j['migrated'] as bool? ?? false;
        final goalChosen = j['goalChosen'] as bool? ?? false;
        final plan = j['plan'] as String?;
        final look = ((j['look'] as Map<String, dynamic>?) ?? const {})
            .cast<String, String>();
        final told = j['told'] == null ? null : strings('told');
        _look.addAll(Map.of(look));
        _awarded.addAll(strings('awarded'));
        _passed.addAll(strings('passed'));
        _rooted.addAll(strings('rooted'));
        _recalledLater.addAll(strings('later'));
        _bySection.addAll(sections);
        _goals.addAll(goals);
        _weekXp.addAll(weekXp);
        _weekRecallXp.addAll(weekRecallXp);
        _days.addAll(days);
        _xp = xp;
        _on = on;
        _migrated = migrated;
        _goalChosen = goalChosen;
        _plan = plan;
        _told = told;
      } catch (_) {
        // A damaged store must not stop the app; credit is given again from the lessons
        // and reviews, which are saved separately.
        _clear();
      }
    }
    notifyListeners();
  }

  void _clear() {
    _on = true;
    _xp = 0;
    _migrated = false;
    _goalChosen = false;
    _plan = null;
    for (final c in [_awarded, _passed, _rooted, _recalledLater, _days]) {
      c.clear();
    }
    _bySection.clear();
    _goals.clear();
    _weekXp.clear();
    _weekRecallXp.clear();
    _look.clear();
    _told = null;
    _moments.clear();
  }

  Future<void> _save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        'on': _on,
        'xp': _xp,
        'migrated': _migrated,
        'goalChosen': _goalChosen,
        'plan': _plan,
        'bySection': _bySection,
        'awarded': _awarded.toList(),
        'passed': _passed.toList(),
        'rooted': _rooted.toList(),
        'later': _recalledLater.toList(),
        'days': _days.toList(),
        'goals': _goals,
        'weekXp': _weekXp,
        'weekRecallXp': _weekRecallXp,
        'look': _look,
        'told': _told?.toList(),
      }),
    );
  }

  void _add(
    int xp,
    String? section, {
    bool studied = true,
    bool recalled = false,
  }) {
    final before = level;
    _xp += xp;
    if (studied) {
      final week = dayKey(mondayOf(_clock()));
      _weekXp[week] = (_weekXp[week] ?? 0) + xp;
      if (recalled) _weekRecallXp[week] = (_weekRecallXp[week] ?? 0) + xp;
    }
    if (studied && level > before) {
      signal(GameMoment(MomentKind.levelGained, tree: section));
    }
    if (section != null) {
      _bySection[section] = (_bySection[section] ?? 0) + xp;
    }
  }

  bool _touchDay() {
    final today = dayKey(_clock());
    if (_days.contains(today)) return false;
    final kept = rhythm.keptThisWeek;
    _days.add(today);
    if (_goalChosen && !kept && rhythm.keptThisWeek) {
      signal(const GameMoment(MomentKind.goalReached));
    }
    return true;
  }

  /// Gives [xp] for [key], once: a second call with the same key gives nothing. Returns
  /// whether it was given. For work that can be repeated on later days, put the date in the
  /// key. [studied] is false for credit that is not today's work.
  Future<bool> awardOnce(
    String key, {
    required int xp,
    String? section,
    bool studied = true,
  }) async {
    final isNew = _awarded.add(key);
    if (isNew) {
      _add(xp, section, studied: studied, recalled: key.startsWith('root:'));
    }
    final newDay = studied && _touchDay();
    if (isNew || newDay) await _save();
    return isNew;
  }

  /// Gives [xp] for today's work without a key, for work whose own schedule already stops
  /// it from being repeated on the same day. [recalled] is true for something remembered
  /// on a later day.
  Future<void> earn(int xp, {String? section, bool recalled = false}) async {
    _add(xp, section, recalled: recalled);
    _touchDay();
    await _save();
  }

  /// Marks a topic's check as passed and gives its XP the first time.
  Future<bool> passTopic(
    String topicId, {
    String? section,
    bool studied = true,
  }) {
    final tree = section ?? _sectionOf(topicId);
    if (_passed.add(topicId) && studied) {
      signal(GameMoment(MomentKind.topicPassed, tree: tree, topic: topicId));
    }
    return awardOnce(
      'pass:$topicId',
      xp: Xp.passed,
      section: tree,
      studied: studied,
    );
  }

  /// Marks a passed topic as remembered over time and gives its XP the first time.
  Future<bool> rootTopic(
    String topicId, {
    String? section,
    bool studied = true,
  }) {
    final tree = section ?? _sectionOf(topicId);
    if (_rooted.add(topicId) && studied) {
      signal(GameMoment(MomentKind.topicRooted, tree: tree, topic: topicId));
    }
    return awardOnce(
      'root:$topicId',
      xp: Xp.rooted,
      section: tree,
      studied: studied,
    );
  }

  /// Marks a branch's mixed test as passed and gives its XP the first time.
  Future<bool> passBranch(String key, {required String section}) {
    if (!passedBranch(key)) {
      signal(GameMoment(MomentKind.branchPassed, tree: section, topic: key));
    }
    return awardOnce('branch:$key', xp: Xp.branchTest, section: section);
  }

  /// Counts one answered question. Only a question that was due for review earns XP, so
  /// answering the same questions again on one day earns nothing. The first time counts as
  /// one day later, because a lesson's questions wait until the day after it.
  Future<void> answered(ReviewAnswer a) async {
    _touchDay();
    final days = a.daysSinceLast;
    if (days != null && days >= 1 && a.remembered) _recalledLater.add(a.id);
    if (a.wasDue && a.waited) {
      _add(
        a.remembered ? Xp.recalled(days ?? 1) : Xp.tried,
        _sectionOf(lessonOfQuestionId(a.id) ?? ''),
        recalled: a.remembered,
      );
    }
    await _save();
  }

  /// Gives credit for what was learned before the game layer existed. Runs once.
  Future<void> migrate({
    required Map<String, int> recalls,
    required Set<String> knownTopics,
  }) async {
    if (_migrated) return;
    _migrated = true;
    for (final e in recalls.entries) {
      if (e.value < 1) continue;
      // The first right answer was the lesson's own check; later ones were recall.
      _add(
        Xp.recalled(1) * (e.value - 1).clamp(0, 3),
        _sectionOf(lessonOfQuestionId(e.key) ?? ''),
        studied: false,
      );
      if (e.value >= 2) _recalledLater.add(e.key);
    }
    // Saved first: if the app is closed halfway, recalls must not be credited twice.
    await _save();
    for (final id in knownTopics) {
      await passTopic(id, studied: false);
    }
  }

  Future<void> setOn(bool value) {
    _on = value;
    return _save();
  }

  /// The goal the learner chose last. It can start next week; see [setGoal].
  int get chosenGoal => _goals.isEmpty
      ? Rhythm.defaultGoal
      : _goals[_goals.keys.reduce((a, b) => a.compareTo(b) > 0 ? a : b)]!;

  /// Whether the chosen goal starts next week.
  bool get goalStartsNextWeek => _goals.containsKey(_nextMonday);

  String get _nextMonday => dayKey(addDays(mondayOf(_clock()), 7));

  /// Sets the goal from this week on; earlier weeks keep the goal they had. When this
  /// week's goal was already reached, a higher one starts next week, so that raising it
  /// never takes a kept week away.
  Future<void> setGoal(int daysPerWeek) {
    final goal = daysPerWeek.clamp(1, 7);
    final week = rhythm;
    _goals.remove(_nextMonday);
    if (week.keptThisWeek && goal > week.goal) {
      _goals[_nextMonday] = goal;
    } else {
      _goals[dayKey(mondayOf(_clock()))] = goal;
    }
    _goalChosen = true;
    return _save();
  }

  Future<void> setPlan(String? text) {
    final t = text?.trim() ?? '';
    _plan = t.isEmpty ? null : t;
    return _save();
  }

  /// A choice for the learner's profile: name, title, pattern, frame or color.
  String? look(String kind) => _look[kind];

  Future<void> setLook(String kind, String value) {
    final v = value.trim();
    v.isEmpty ? _look.remove(kind) : _look[kind] = v;
    return _save();
  }

  /// Whether the learner's rewards were never looked at.
  bool get rewardsUntold => _told == null;

  /// Which of the [earned] rewards the learner has not been told about yet.
  Set<String> takeNewRewards(Set<String> earned) {
    final told = _told;
    final fresh = told == null ? <String>{} : earned.difference(told);
    if (told == null || fresh.isNotEmpty) {
      _told = {...?told, ...earned};
      // Not while a screen is being built.
      Future<void>.microtask(_save);
    }
    return fresh;
  }

  /// Clears all progress. The choice to see the game layer or not is kept.
  /// Clears everything but the switch. Topics whose id starts with [keep] stay on the map,
  /// without XP, and do not earn it again: what they stand for is kept as well.
  Future<void> reset({String? keep}) {
    final keepOn = _on;
    Set<String> kept(Set<String> ids) => {
      for (final id in ids)
        if (keep != null &&
            id.replaceFirst(RegExp('^(pass|root):'), '').startsWith(keep))
          id,
    };
    final (awarded, passed, rooted) = (
      kept(_awarded),
      kept(_passed),
      kept(_rooted),
    );
    _clear();
    _awarded.addAll(awarded);
    _passed.addAll(passed);
    _rooted.addAll(rooted);
    _on = keepOn;
    _migrated = true;
    return _save();
  }

  static String? _sectionOf(String topicId) {
    final s = topicId.split(RegExp('[.:]')).first;
    return s.isEmpty ? null : s;
  }
}

/// The lesson inside a question id (`q:<lesson>:<n>` or `p:<lesson>:<n>`).
String? lessonOfQuestionId(String id) {
  final parts = id.split(':');
  return parts.length >= 3 ? parts[1] : null;
}

/// Makes the game layer available to every screen.
class GameScope extends InheritedNotifier<GameStore> {
  const GameScope({super.key, required GameStore store, required super.child})
    : super(notifier: store);

  /// The store, or null outside the app (for example when a test builds one screen alone).
  static GameStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameScope>()?.notifier;

  /// The store when the learner has the game layer switched on, else null. Use this for
  /// anything that is only shown as part of the game.
  static GameStore? shownOf(BuildContext context) {
    final game = maybeOf(context);
    return game != null && game.on ? game : null;
  }
}
