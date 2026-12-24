import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/cards/flash_pile.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/memorize/memorize_progress.dart';
import 'package:teaching_islam/features/memorize/memorize_store.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/features/review/review_store.dart';
import 'package:teaching_islam/features/review/review_widgets.dart';
import 'package:teaching_islam/features/search/search_index.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/state/track.dart';

/// The whole app with its real lessons, wired together as in `main()`.
class RunningApp {
  RunningApp(this.track, this.review, this.game, this.memorize, this.skills);

  final Track track;
  final ReviewStore review;
  final SkillStore skills;
  final GameStore game;
  final MemorizeStore memorize;
}

/// Starts the whole app for an integration test. [profile] answers the starting
/// questions; without it the app opens on the first question, as on a new phone.
/// [reading] sets text sizes and light or dark mode.
/// [clock] is the time for everything that comes back on a later day.
/// What the test saves goes to an in-memory store that starts empty.
Future<RunningApp> startApp(
  WidgetTester tester, {
  void Function(Track track)? profile,
  MemorizeStore? memorize,
  void Function(ReadingPrefs reading)? reading,
  DateTime Function()? clock,
}) async {
  SharedPreferences.setMockInitialValues({});
  final content = ContentRepository();
  final track = Track();
  final utc = clock == null ? null : () => clock().toUtc();
  final review = ReviewStore(clock: utc);
  final skills = SkillStore();
  memorize ??= MemorizeStore(clock: clock);
  final game = GameStore(clock: clock);
  final prefs = ReadingPrefs();
  reading?.call(prefs);
  final bank = QuestionBank(content);
  final grids = GridBank();
  final search = SearchIndex(content);
  late final ReviewSync sync;
  late final SkillReviewLink link;
  late final GameSync gameSync;
  late final SkillTrees trees;
  late final FlashPile flashes;
  await tester.runAsync(() async {
    await content.load();
    await Future.wait([bank.load(), grids.load(), search.load()]);
    trees = await SkillTrees.load(content);
    profile?.call(track);
    await track.save();
    sync = ReviewSync(track: track, bank: bank, store: review);
    await sync.sync();
    link = SkillReviewLink(skills: skills, bank: bank, store: review);
    gameSync = GameSync(track: track, bank: bank, review: review, game: game);
    await gameSync.sync();
    await syncSuras(game, memorize!, studied: false);
    flashes = FlashPile(
      track: track,
      content: content,
      store: ReviewStore(clock: utc, key: 'flashcards.v1'),
      clock: clock,
    );
    await flashes.sync();
  });
  addTearDown(sync.dispose);
  addTearDown(link.dispose);
  addTearDown(gameSync.dispose);
  addTearDown(flashes.dispose);
  await tester.pumpWidget(
    TeachingIslamApp(
      content: content,
      track: track,
      reading: prefs,
      review: review,
      skills: skills,
      memorize: memorize,
      game: game,
      trees: trees,
      bank: bank,
      grids: grids,
      search: search,
      flashes: flashes,
    ),
  );
  await tester.pumpAndSettle();
  return RunningApp(track, review, game, memorize, skills);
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

/// Puts the app in the background and opens it again.
Future<void> leaveAndReturn(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

/// Loads the fonts a phone uses. Without them every letter in a test is a wide square,
/// and text that fits on a phone seems not to.
Future<void> loadRealFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final flutter = Platform.environment['FLUTTER_ROOT']!;
  final fonts = '$flutter/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold', 'Italic']) {
    roboto.addFont(read('$fonts/Roboto-$weight.ttf'));
  }
  await roboto.load();
  await (FontLoader(
    'NotoNaskhArabic',
  )..addFont(read('assets/fonts/NotoNaskhArabic.ttf'))).load();
  await (FontLoader(
    'AmiriQuran',
  )..addFont(read('assets/fonts/AmiriQuran.ttf'))).load();
  // The typefaces of the looks: <family>-<weight>.ttf.
  final looks = <String, FontLoader>{};
  for (final file in Directory('assets/fonts/looks').listSync()) {
    final name = file.uri.pathSegments.last;
    if (!name.endsWith('.ttf')) continue;
    final family = name.split('-').first;
    looks
        .putIfAbsent(family, () => FontLoader(family))
        .addFont(read(file.path));
  }
  for (final loader in looks.values) {
    await loader.load();
  }
}
