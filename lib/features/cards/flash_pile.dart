import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/track.dart';
import '../review/review_store.dart';
import 'flash.dart';

/// The learner's flash cards: the words and views of every lesson they finished. Each card
/// comes back on a later day, sooner when it was forgotten. Kept apart from the questions
/// of the daily review, because here learners judge themselves; for the same reason these
/// cards earn no XP.
class FlashPile {
  FlashPile({
    required this.track,
    required this.content,
    ReviewStore? store,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       store = store ?? ReviewStore(key: 'flashcards.v1') {
    track.addListener(_changed);
  }

  final Track track;
  final ContentRepository content;
  final ReviewStore store;
  final DateTime Function() _clock;

  static const _newKey = 'flashcards.new';

  /// A word remembered this often is asked the other way round: from meaning to Arabic.
  static const turnAfter = 3;

  /// New cards on one day. Each new card brings about ten reviews later, so more than
  /// this would soon pile up into long sittings.
  static const newPerDay = 10;

  String _newDay = '';
  int _newCount = 0;

  late final Map<String, Flash> _byId = {
    for (final s in content.sections)
      for (final id in s.modules.expand((m) => m.lessonIds))
        for (final f in flashesOf(content.lessonNow(id), content.terms))
          f.id: f,
  };

  Future<void> load() async {
    await store.load();
    final saved = (await SharedPreferences.getInstance()).getString(_newKey);
    final parts = saved?.split('=') ?? const [];
    if (parts.length == 2) {
      _newDay = parts[0];
      _newCount = int.tryParse(parts[1]) ?? 0;
    }
  }

  /// Adds the cards of every finished lesson. Cards already there are kept as they are.
  /// With [tomorrow] new ones wait until the next day, as for a lesson just finished.
  Future<void> sync({bool tomorrow = false}) => store.enroll([
    for (final id in track.done.toList()..sort())
      if (content.hasLesson(id))
        for (final f in flashesOf(content.lessonNow(id), content.terms)) f.id,
  ], tomorrow: tomorrow);

  Future<void> _changed() => sync(tomorrow: true);

  /// The cards to look at now: those due again first, then what is left of today's new
  /// ones. Views the learner has chosen not to see stay away.
  List<Flash> due() {
    final again = <Flash>[];
    final fresh = <Flash>[];
    for (final id in store.due(maxNew: null)) {
      final flash = _byId[id];
      if (flash == null || !_wanted(flash)) continue;
      (store.isNew(id) ? fresh : again).add(flash);
    }
    final left = newPerDay - (_newDay == _today ? _newCount : 0);
    return [...again, ...fresh.take(left < 0 ? 0 : left)];
  }

  bool _wanted(Flash flash) {
    if (flash is! ViewFlash || !track.onlyMine) return true;
    return [
      for (final g in flash.view['heldBy'] as List)
        track.matchScore(Group.fromJson(g as Map<String, dynamic>)),
    ].any((score) => score >= 2);
  }

  /// Whether a card is asked the other way round. Only words are.
  bool turned(Flash flash) =>
      flash is WordFlash && (store.recalls[flash.id] ?? 0) >= turnAfter;

  Future<void> record(Flash flash, {required bool knew}) async {
    if (store.isNew(flash.id)) {
      if (_newDay != _today) _newCount = 0;
      _newDay = _today;
      _newCount++;
      final p = await SharedPreferences.getInstance();
      await p.setString(_newKey, '$_newDay=$_newCount');
    }
    await store.record(flash.id, remembered: knew);
  }

  String get _today {
    final now = _clock();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> reset() async {
    _newDay = '';
    _newCount = 0;
    await (await SharedPreferences.getInstance()).remove(_newKey);
    await store.reset();
  }

  void dispose() => track.removeListener(_changed);
}

/// Makes the learner's flash cards available to every screen.
class FlashPileScope extends InheritedNotifier<ReviewStore> {
  FlashPileScope({super.key, required this.pile, required super.child})
    : super(notifier: pile.store);

  final FlashPile pile;

  static FlashPile? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FlashPileScope>()?.pile;
}
