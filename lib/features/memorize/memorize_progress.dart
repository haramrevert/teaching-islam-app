import 'package:material_ui/material_ui.dart';

import '../game/game_store.dart';
import '../game/skill_tree.dart';
import '../quran/quran_data.dart' show suraNames;
import 'memorize_store.dart';
import 'sura_screen.dart';
import 'verse_view.dart' show memorizeColor;

/// Memorizing on the knowledge map and in the XP by subject.
const memorizeTreeId = 'hafiz';

String _topicOf(int sura) => '$memorizeTreeId:$sura';

/// Each sura is a topic. None waits for another: the learner picks the order.
TreeDef memorizeTree() {
  TreeBranch chapter(String title, List<int> suras) => TreeBranch(
    id: 's${suras.last}',
    title: title,
    topics: [
      for (final s in suras)
        TreeTopic(
          id: _topicOf(s),
          title: suraNames[s],
          open: (context) => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => MemorizeSura(sura: s)),
          ),
        ),
    ],
  );
  List<int> down(int from, int to) => [for (var s = from; s >= to; s--) s];
  return TreeDef(
    id: memorizeTreeId,
    title: 'Memorizing the Quran',
    color: memorizeColor,
    branches: [
      chapter('al-Fatiha and suras 114 to 78', [1, ...down(114, 78)]),
      chapter('Suras 77 to 58', down(77, 58)),
      chapter('Suras 57 to 36', down(57, 36)),
      chapter('Suras 35 to 18', down(35, 18)),
      chapter('Suras 17 to 2', down(17, 2)),
    ],
  );
}

/// Brings the map up to date after a session: a sura is passed when every verse was said
/// from memory, and remembered when all of them have settled into old revision. [studied]
/// is false for what was memorized before the map existed.
Future<void> syncSuras(
  GameStore game,
  MemorizeStore store, {
  bool studied = true,
}) async {
  for (var s = 1; s <= 114; s++) {
    final state = store.stateOf(s);
    if (state == SuraState.unfinished) continue;
    final id = _topicOf(s);
    if (!game.passed.contains(id)) {
      await game.passTopic(id, section: memorizeTreeId, studied: studied);
    }
    if (state == SuraState.settled && !game.rooted.contains(id)) {
      await game.rootTopic(id, section: memorizeTreeId, studied: studied);
    }
  }
}
