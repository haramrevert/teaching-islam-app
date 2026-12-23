import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/features/review/review_widgets.dart';
import 'package:teaching_islam/features/search/search_index.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/state/track.dart';

/// The whole app with its real lessons, wired together as in `main()`.
class RunningApp {
  RunningApp(this.track, this.review, this.game);

  final Track track;
  final ReviewStore review;
  final GameStore game;
}

/// Starts the whole app for an integration test. [profile] answers the starting
/// questions; without it the app opens on the first question, as on a new phone.
/// What the test saves goes to an in-memory store that starts empty.
Future<RunningApp> startApp(
  WidgetTester tester, {
  void Function(Track track)? profile,
}) async {
  SharedPreferences.setMockInitialValues({});
  final content = ContentRepository();
  final track = Track();
  final review = ReviewStore();
  final game = GameStore();
  final bank = QuestionBank(content);
  final grids = GridBank();
  final search = SearchIndex(content);
  late final ReviewSync sync;
  late final GameSync gameSync;
  late final SkillTrees trees;
  await tester.runAsync(() async {
    await content.load();
    await Future.wait([bank.load(), grids.load(), search.load()]);
    trees = await SkillTrees.load(content);
    profile?.call(track);
    await track.save();
    sync = ReviewSync(track: track, bank: bank, store: review);
    await sync.sync();
    gameSync = GameSync(track: track, bank: bank, review: review, game: game);
    await gameSync.sync();
  });
  addTearDown(sync.dispose);
  addTearDown(gameSync.dispose);
  await tester.pumpWidget(
    TeachingIslamApp(
      content: content,
      track: track,
      review: review,
      game: game,
      trees: trees,
      bank: bank,
      grids: grids,
      search: search,
    ),
  );
  await tester.pumpAndSettle();
  return RunningApp(track, review, game);
}

/// Taps [finder] after scrolling it into view, then waits for saving and animations.
Future<void> tapAndWait(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}
