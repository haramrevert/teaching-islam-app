import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:shared_preferences/shared_preferences.dart';

/// One answered question, as it stood before the answer was recorded.
class ReviewAnswer {
  const ReviewAnswer({
    required this.id,
    required this.remembered,
    required this.wasDue,
    this.waited = false,
    this.daysSinceLast,
  });

  final String id;
  final bool remembered;

  /// Whether the question was due for review.
  final bool wasDue;

  /// Whether it was waiting in the review, rather than met in a check for the first time.
  final bool waited;

  /// Whole days since it was last answered, or null the first time.
  final int? daysSinceLast;
}

/// Spaced-repetition memory for every question the learner has met. Each card is
/// scheduled with FSRS (the algorithm Anki uses), and the whole history stays on the
/// device.
class ReviewStore extends ChangeNotifier {
  ReviewStore({DateTime Function()? clock, this._key = 'review.v1'})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  /// Where the cards are saved. Each pile of cards has its own key.
  final String _key;

  final DateTime Function() _clock;

  /// No learning steps: a card answered today comes back on a later day, never in a
  /// few minutes. Cards forgotten in a session are shown once more at its end instead.
  final fsrs.Scheduler _scheduler = fsrs.Scheduler(
    learningSteps: const [],
    relearningSteps: const [],
  );

  /// The same, without the random spread FSRS adds to intervals, for showing hints.
  final fsrs.Scheduler _preview = fsrs.Scheduler(
    learningSteps: const [],
    relearningSteps: const [],
    enableFuzzing: false,
  );

  final Map<String, fsrs.Card> _cards = {};

  /// How many times each card has been recalled correctly.
  final Map<String, int> _recalls = {};

  static const maxNewPerDay = 20;

  int _nextCardId = 1;

  /// Cards that stay out of [due] for now: tests the learner put off or switched off.
  bool Function(String id)? _skip;

  /// Whether a card stays out of the daily review for now.
  bool skips(String id) => _skip?.call(id) ?? false;

  void skipWhere(bool Function(String id) test) {
    _skip = test;
    notifyListeners();
  }

  /// Told about every recorded answer. The game layer uses it to give XP.
  Future<void> Function(ReviewAnswer answer)? onAnswer;

  /// How many times each question has been answered right.
  Map<String, int> get recalls => Map.unmodifiable(_recalls);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    _cards.clear();
    _recalls.clear();
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        for (final e in (json['cards'] as Map<String, dynamic>).entries) {
          final m = Map<String, dynamic>.from(e.value as Map);
          for (final k in ['stability', 'difficulty']) {
            if (m[k] is num) m[k] = (m[k] as num).toDouble();
          }
          _cards[e.key] = fsrs.Card.fromMap(m);
          _recalls[e.key] = (m['recalls'] as int?) ?? 0;
        }
      } catch (_) {
        // A damaged store is dropped rather than blocking the app.
        _cards.clear();
        _recalls.clear();
      }
    }
    _nextCardId =
        _cards.values.fold<int>(0, (a, c) => c.cardId > a ? c.cardId : a) + 1;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        'cards': {
          for (final e in _cards.entries)
            e.key: {...e.value.toMap(), 'recalls': _recalls[e.key] ?? 0},
        },
      }),
    );
  }

  Iterable<String> get ids => _cards.keys;

  bool has(String id) => _cards.containsKey(id);

  int get total => _cards.length;

  /// Cards recalled correctly on at least two days: what the learner can be said to know.
  int knownCount({bool Function(String id)? where}) => _recalls.entries
      .where((e) => e.value >= 2 && (where == null || where(e.key)))
      .length;

  /// Adds cards the learner has met (for example by finishing a lesson). They are due
  /// now, or with [tomorrow] from the next day on.
  Future<void> enroll(Iterable<String> ids, {bool tomorrow = false}) async {
    var added = false;
    final now = _clock();
    final day = now.toLocal();
    final due = tomorrow
        ? DateTime(day.year, day.month, day.day + 1).toUtc()
        : now;
    for (final id in ids) {
      if (_cards.containsKey(id)) continue;
      _cards[id] = fsrs.Card(cardId: _nextCardId++, due: due);
      added = true;
    }
    if (added) {
      notifyListeners();
      await _save();
    }
  }

  /// Whether a card was never answered, or is not in the store.
  bool isNew(String id) => _cards[id]?.lastReview == null;

  /// Ids due now, most overdue first. New cards (never reviewed) are capped at [maxNew]
  /// per session; null means all of them.
  List<String> due({int? maxNew = maxNewPerDay}) {
    final now = _clock();
    final seen = <String>[];
    final fresh = <String>[];
    for (final e in _cards.entries) {
      if (e.value.due.isAfter(now) || skips(e.key)) continue;
      (e.value.lastReview == null ? fresh : seen).add(e.key);
    }
    seen.sort((a, b) => _cards[a]!.due.compareTo(_cards[b]!.due));
    fresh.sort((a, b) => _cards[a]!.cardId.compareTo(_cards[b]!.cardId));
    return [...seen, ...fresh.take(maxNew ?? fresh.length)];
  }

  int get dueCount => due().length;

  /// When a card comes back next, or null if it isn't in the store.
  DateTime? nextDue(String id) => _cards[id]?.due;

  /// Days between the last answer to a question and the next time it is due.
  int intervalDays(String id) {
    final card = _cards[id];
    final last = card?.lastReview;
    return last == null ? 0 : card!.due.difference(last).inDays;
  }

  static bool _sameDay(DateTime a, DateTime b) {
    final (x, y) = (a.toLocal(), b.toLocal());
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// Records one answer. A card not yet in the store is added first.
  Future<void> record(String id, {required bool remembered}) async {
    final waited = has(id);
    final card = _cards[id] ?? fsrs.Card(cardId: _nextCardId++, due: _clock());
    final now = _clock();
    final last = card.lastReview;
    final answer = ReviewAnswer(
      id: id,
      remembered: remembered,
      wasDue: !card.due.isAfter(now),
      waited: waited,
      daysSinceLast: last == null ? null : now.difference(last).inDays,
    );
    final result = _scheduler.reviewCard(
      card,
      remembered ? fsrs.Rating.good : fsrs.Rating.again,
      reviewDateTime: now,
    );
    _cards[id] = result.card;
    // Once a day: taking a check again at once shows no lasting knowledge.
    if (remembered && (last == null || !_sameDay(last, now))) {
      _recalls[id] = (_recalls[id] ?? 0) + 1;
    }
    notifyListeners();
    await _save();
    await onAnswer?.call(answer);
  }

  /// Days until a card answered now would come back, for the buttons' hints.
  int previewDays(String id, {required bool remembered}) {
    final card = _cards[id] ?? fsrs.Card(cardId: 0, due: _clock());
    final r = _preview.reviewCard(
      card,
      remembered ? fsrs.Rating.good : fsrs.Rating.again,
      reviewDateTime: _clock(),
    );
    final days = r.card.due.difference(_clock()).inHours / 24;
    return days < 1 ? 1 : days.round();
  }

  Future<void> reset() async {
    _cards.clear();
    _recalls.clear();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}

class ReviewScope extends InheritedNotifier<ReviewStore> {
  const ReviewScope({
    super.key,
    required ReviewStore store,
    required super.child,
  }) : super(notifier: store);

  static ReviewStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReviewScope>()?.notifier;

  static ReviewStore of(BuildContext context) => maybeOf(context)!;
}
