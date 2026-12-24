import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:shared_preferences/shared_preferences.dart';

import 'mushaf.dart';

/// How well a whole sura is known.
enum SuraState { unfinished, known, settled }

/// What the app remembers about one memorized verse.
class _Memory {
  _Memory(this.card, {this.dailyUntil, this.lastDay});

  /// When the verse comes back once it is old revision (FSRS, as in the daily review).
  fsrs.Card card;

  /// The last day on which the verse is recited every day. Null once it is old revision.
  int? dailyUntil;

  /// The day it was last recited or learned.
  int? lastDay;
}

/// The verses the learner has memorized, and when each comes back. It keeps the three
/// parts of a traditional day apart: the new portion, recent revision (every day, for
/// verses learned in the last week) and old revision (everything else, in turn).
/// Kept on the device, apart from the lesson questions.
class MemorizeStore extends ChangeNotifier {
  MemorizeStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// A new verse is recited on each of this many days after it is learned.
  static const recentDays = 7;

  /// A verse that slipped is recited daily again for this many days.
  static const relearnDays = 3;

  /// No verse waits longer than this. Someone who knows the whole Quran then recites
  /// about a thirtieth of it a day, the traditional pace of finishing it in a month.
  static const longestGap = 30;

  /// How many old verses one day asks for at most. More may be due after a break; they
  /// come on the next days, the longest-waiting first.
  static const maxOldPerDay = 250;

  static const newPerDayChoices = [1, 2, 3, 5, 10];

  static const _key = 'memorize.v1';
  static const _placeKey = 'memorize.place.v1';

  final fsrs.Scheduler _scheduler = fsrs.Scheduler(
    learningSteps: const [],
    relearningSteps: const [],
    maximumInterval: longestGap,
    enableFuzzing: false,
  );

  final Map<String, _Memory> _verses = {};
  int _nextCardId = 1;

  /// How many verses a new portion has at most.
  int newPerDay = 3;

  /// The sura the learner is working on, or null before the first choice.
  int? sura;

  /// Whether new suras follow from the end of the Quran, where the short ones are, or
  /// from its beginning.
  bool shortFirst = true;

  bool showTransliteration = true;
  bool showEnglish = true;

  /// Whether a recital from memory can be recorded and played back.
  bool offerRecording = true;

  /// The portion being learned and how many of its steps are done, with the day.
  ({String portion, int step, int day})? _unfinished;

  /// The day of the last new portion, so that one a day is suggested.
  int? _lastNewDay;

  /// The learner's calendar day as a number, so that days can be counted.
  int get today => _dayOf(_clock());

  static int _dayOf(DateTime t) =>
      DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  /// The calendar day a verse of old revision comes back on, where the learner is.
  int _dueDay(_Memory m) =>
      _dayOf(_clock().isUtc ? m.card.due : m.card.due.toLocal());

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    _clear();
    if (raw != null) {
      try {
        _read(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Keep the unreadable copy: memorized verses are months of work.
        _clear();
        await p.setString('$_key.damaged', raw);
      }
    }
    if (p.getStringList(_placeKey) case [
      final portion,
      final step,
      final day,
    ]) {
      _unfinished = (
        portion: portion,
        step: int.tryParse(step) ?? 0,
        day: int.tryParse(day) ?? 0,
      );
    }
    notifyListeners();
  }

  void _clear() {
    _verses.clear();
    _nextCardId = 1;
    newPerDay = 3;
    sura = null;
    shortFirst = true;
    showTransliteration = true;
    showEnglish = true;
    offerRecording = true;
    _lastNewDay = null;
    _unfinished = null;
  }

  void _read(Map<String, dynamic> json) {
    newPerDay = json['newPerDay'] as int? ?? 3;
    sura = json['sura'] as int?;
    shortFirst = json['shortFirst'] as bool? ?? true;
    showTransliteration = json['transliteration'] as bool? ?? true;
    showEnglish = json['english'] as bool? ?? true;
    offerRecording = json['recording'] as bool? ?? true;
    _lastNewDay = json['lastNewDay'] as int?;
    for (final e in (json['verses'] as Map<String, dynamic>).entries) {
      final m = Map<String, dynamic>.from(e.value as Map);
      for (final k in ['stability', 'difficulty']) {
        if (m[k] is num) m[k] = (m[k] as num).toDouble();
      }
      final card = fsrs.Card.fromMap(m);
      _verses[e.key] = _Memory(
        card,
        dailyUntil: m['dailyUntil'] as int?,
        lastDay: m['lastDay'] as int?,
      );
      if (card.cardId >= _nextCardId) _nextCardId = card.cardId + 1;
    }
  }

  Future<void> _save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        'newPerDay': newPerDay,
        'sura': sura,
        'shortFirst': shortFirst,
        'transliteration': showTransliteration,
        'english': showEnglish,
        'recording': offerRecording,
        'lastNewDay': _lastNewDay,
        'verses': {
          for (final e in _verses.entries)
            e.key: {
              ...e.value.card.toMap(),
              'dailyUntil': e.value.dailyUntil,
              'lastDay': e.value.lastDay,
            },
        },
      }),
    );
  }

  bool knows(String ref) => _verses.containsKey(ref);

  /// Days since this verse was last recited or learned.
  int daysSince(String ref) => today - (_verses[ref]?.lastDay ?? today);

  int get total => _verses.length;

  bool get started => sura != null || _verses.isNotEmpty;

  int knownIn(int sura) {
    var n = 0;
    for (var a = 1; a <= suraLengths[sura]; a++) {
      if (knows('$sura:$a')) n++;
    }
    return n;
  }

  /// A sura counts as settled when none of its verses waits less than this.
  static const settledDays = 7;

  /// Known: every verse was said from memory, not only marked as known. Settled: every
  /// verse is also past its daily days and comes back a week or more after the last time.
  SuraState stateOf(int sura) {
    var settled = true;
    for (var a = 1; a <= suraLengths[sura]; a++) {
      final m = _verses['$sura:$a'];
      if (m == null || m.card.lastReview == null) return SuraState.unfinished;
      settled =
          settled &&
          m.dailyUntil == null &&
          _dueDay(m) - (m.lastDay ?? today) >= settledDays;
    }
    return settled ? SuraState.settled : SuraState.known;
  }

  /// Suras of which every verse is memorized.
  int get wholeSuras => [
    for (var s = 1; s <= 114; s++)
      if (_verses.isNotEmpty && knownIn(s) == suraLengths[s]) s,
  ].length;

  bool get learnedToday => _lastNewDay == today;

  /// Verses learned or repaired in the last days that have not been recited today,
  /// in the order of the Quran.
  List<String> recentDue() => _ordered([
    for (final e in _verses.entries)
      if (e.value.dailyUntil != null && (e.value.lastDay ?? 0) < today) e.key,
  ]);

  /// Older verses whose turn it is, in the order of the Quran.
  List<String> oldDue() {
    final doneToday = _verses.values
        .where((m) => m.dailyUntil == null && m.lastDay == today)
        .length;
    final due = [
      for (final e in _verses.entries)
        if (e.value.dailyUntil == null &&
            (e.value.lastDay ?? 0) < today &&
            _dueDay(e.value) <= today)
          e.key,
    ]..sort((a, b) => _verses[a]!.card.due.compareTo(_verses[b]!.card.due));
    final room = maxOldPerDay - doneToday;
    return _ordered(due.take(room < 0 ? 0 : room).toList());
  }

  static List<String> _ordered(List<String> refs) =>
      refs..sort((a, b) => _place(a).compareTo(_place(b)));

  static int _place(String ref) {
    final [s, a] = ref.split(':');
    return int.parse(s) * 1000 + int.parse(a);
  }

  /// How many steps of this portion were done before the learner left it, today or
  /// yesterday. After a longer break it starts from its first step.
  int stepsDone(Iterable<String> portion) => switch (_unfinished) {
    final p? when p.portion == portion.join(' ') && p.day >= today - 1 =>
      p.step,
    _ => 0,
  };

  Future<void> keepPlace(Iterable<String> portion, int step) async {
    _unfinished = (portion: portion.join(' '), step: step, day: today);
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_placeKey, [_unfinished!.portion, '$step', '$today']);
  }

  /// Puts a new portion among the recent verses, to be recited from tomorrow on.
  Future<void> learned(Iterable<String> refs) async {
    for (final ref in refs) {
      _verses[ref] = _Memory(
        _reviewed(
          fsrs.Card(cardId: _nextCardId++, due: _clock().toUtc()),
          true,
        ),
        dailyUntil: today + recentDays,
        lastDay: today,
      );
    }
    _lastNewDay = today;
    _unfinished = null;
    await _save();
    await (await SharedPreferences.getInstance()).remove(_placeKey);
  }

  /// Takes in verses the learner already knew. They come up for old revision over the
  /// next days, ten verses a day, so that they are tested without flooding one day.
  Future<void> alreadyKnown(Iterable<String> refs) async {
    var i = 0;
    for (final ref in refs) {
      if (knows(ref)) continue;
      final day = Duration(days: 1 + i++ ~/ 10);
      _verses[ref] = _Memory(
        fsrs.Card(cardId: _nextCardId++, due: _clock().toUtc().add(day)),
        lastDay: today,
      );
    }
    await _save();
  }

  Future<void> forget(Iterable<String> refs) async {
    refs.forEach(_verses.remove);
    await _save();
  }

  /// Records how the recital of some verses went: true where it was right.
  Future<void> recited(Map<String, bool> results) async {
    for (final e in results.entries) {
      final m = _verses[e.key];
      if (m == null) continue;
      m
        ..card = _reviewed(m.card, e.value)
        ..lastDay = today;
      final until = m.dailyUntil;
      if (!e.value) {
        final again = today + relearnDays;
        m.dailyUntil = until == null || until < again ? again : until;
      } else if (until != null && today >= until) {
        m.dailyUntil = null;
      }
    }
    await _save();
  }

  fsrs.Card _reviewed(fsrs.Card card, bool right) => _scheduler
      .reviewCard(
        card,
        right ? fsrs.Rating.good : fsrs.Rating.again,
        reviewDateTime: _clock().toUtc(),
      )
      .card;

  Future<void> choose({
    int? sura,
    int? newPerDay,
    bool? shortFirst,
    bool? showTransliteration,
    bool? showEnglish,
    bool? offerRecording,
  }) async {
    this.sura = sura ?? this.sura;
    this.newPerDay = newPerDay ?? this.newPerDay;
    this.shortFirst = shortFirst ?? this.shortFirst;
    this.showTransliteration = showTransliteration ?? this.showTransliteration;
    this.showEnglish = showEnglish ?? this.showEnglish;
    this.offerRecording = offerRecording ?? this.offerRecording;
    await _save();
  }

  /// The sura the next new portion comes from: the chosen one until it is finished, then
  /// the next unfinished one in the chosen direction. Null when nothing is left.
  int? nextSura() {
    final start = sura ?? 1;
    bool open(int s) => knownIn(s) < suraLengths[s];
    if (open(start)) return start;
    // Al-Fatiha comes first in both directions; from it the short suras start at 114.
    final order = shortFirst
        ? [1, for (var s = 114; s > 1; s--) s]
        : [for (var s = 1; s <= 114; s++) s];
    final at = order.indexOf(start);
    for (var i = 1; i < order.length; i++) {
      final s = order[(at + i) % order.length];
      if (open(s)) return s;
    }
    return null;
  }

  Future<void> reset() async {
    _clear();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
    await p.remove(_placeKey);
  }
}

class MemorizeScope extends InheritedNotifier<MemorizeStore> {
  const MemorizeScope({
    super.key,
    required MemorizeStore store,
    required super.child,
  }) : super(notifier: store);

  static MemorizeStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MemorizeScope>()!.notifier!;
}
