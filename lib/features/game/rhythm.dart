/// The learner's week: study days, the goal they chose, and the weeks they kept it.
///
/// Weeks kept only ever goes up. A missed day never resets anything, and a week that falls
/// a little short is covered by a spare day when there is one.
class Rhythm {
  const Rhythm({
    required this.goal,
    required this.weekDays,
    required this.weeksKept,
    required this.spares,
    required this.keptThisWeek,
    this.filledIn = 0,
  });

  /// [studied] and the keys of [goals] are days written by [dayKey]; [goals] holds the goal
  /// of each week by its Monday. Weeks without one use [defaultGoal].
  factory Rhythm.from({
    required Set<String> studied,
    required Map<String, int> goals,
    required DateTime today,
  }) {
    final thisMonday = mondayOf(today);
    final first = studied.isEmpty
        ? thisMonday
        : mondayOf(
            parseDay(studied.reduce((a, b) => a.compareTo(b) < 0 ? a : b)),
          );
    var kept = 0;
    var spares = 1;
    var keptThisWeek = false;
    var filledIn = 0;
    final lastMonday = addDays(thisMonday, -7);
    // A goal chosen before the first study day still counts.
    var goal = defaultGoal;
    final earlier = [
      for (final k in goals.keys)
        if (k.compareTo(dayKey(first)) < 0) k,
    ];
    if (earlier.isNotEmpty) {
      goal = goals[earlier.reduce((a, b) => a.compareTo(b) > 0 ? a : b)]!;
    }
    for (
      var monday = first;
      !monday.isAfter(thisMonday);
      monday = addDays(monday, 7)
    ) {
      goal = goals[dayKey(monday)] ?? goal;
      final days = _daysOf(monday).where((d) => studied.contains(dayKey(d)));
      final short = goal - days.length;
      if (short <= 0) {
        kept++;
        if (spares < maxSpares) spares++;
        keptThisWeek = monday == thisMonday;
      } else if (monday != thisMonday && days.isNotEmpty && short <= spares) {
        kept++;
        spares -= short;
        if (monday == lastMonday) filledIn = short;
      }
    }
    return Rhythm(
      goal: goal,
      weekDays: [
        for (final d in _daysOf(thisMonday)) studied.contains(dayKey(d)),
      ],
      weeksKept: kept,
      spares: spares,
      keptThisWeek: keptThisWeek,
      filledIn: filledIn,
    );
  }

  static const defaultGoal = 3;
  static const maxSpares = 2;

  /// Study days wanted this week.
  final int goal;

  /// Monday to Sunday of this week: whether the learner studied.
  final List<bool> weekDays;
  final int weeksKept;
  final int spares;
  final bool keptThisWeek;

  /// Spare days that filled in for days missing last week.
  final int filledIn;

  int get daysThisWeek => weekDays.where((d) => d).length;

  static List<DateTime> _daysOf(DateTime monday) => [
    for (var i = 0; i < 7; i++) addDays(monday, i),
  ];
}

/// A calendar day as `2026-12-24`, in the phone's own time zone.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// Calendar days, not 24-hour steps: a clock change must not skip or repeat a day.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

DateTime mondayOf(DateTime d) => addDays(d, 1 - d.weekday);
