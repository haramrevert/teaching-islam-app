import 'package:material_ui/material_ui.dart';

import '../game/game_store.dart';
import '../game/game_widgets.dart';
import '../game/rhythm.dart';
import 'rules.dart';

/// XP for the first finished round of the day by eye, and for the first one aloud. More
/// rounds of the same kind on one day earn no more.
const roundXp = 5;

/// Counts a finished round towards XP and the weekly goal, and the first time each of
/// [known] is known. Rating oneself aloud never makes a rule known.
Future<void> awardRound(
  BuildContext context,
  String kind, {
  Iterable<TajweedRule> known = const [],
}) async {
  final game = GameScope.maybeOf(context);
  if (game == null) return;
  final xp = game.xp, level = game.level;
  await game.awardOnce(
    'tajweed:$kind:${dayKey(DateTime.now())}',
    xp: roundXp,
    section: 'quranic-sciences',
  );
  for (final rule in known) {
    await game.awardOnce(
      'tajweed:known:${rule.name}',
      xp: Xp.passed,
      section: 'quranic-sciences',
    );
  }
  if (context.mounted && game.xp > xp) {
    showXpEarned(context, game, game.xp - xp, level);
  }
}
