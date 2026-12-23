import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/game_sync.dart';
import 'package:teaching_islam/features/grid/rulings_grid.dart';
import 'package:teaching_islam/features/practice/question.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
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
/// [reading] sets text sizes and light or dark mode.
/// What the test saves goes to an in-memory store that starts empty.
Future<RunningApp> startApp(
  WidgetTester tester, {
  void Function(Track track)? profile,
  void Function(ReadingPrefs reading)? reading,
}) async {
  SharedPreferences.setMockInitialValues({});
  final content = ContentRepository();
  final track = Track();
  final review = ReviewStore();
  final game = GameStore();
  final prefs = ReadingPrefs();
  reading?.call(prefs);
  final bank = QuestionBank(content);
  final grids = GridBank();
  final search = SearchIndex(content);
  late final ReviewSync sync;
  late final GameSync gameSync;
  await tester.runAsync(() async {
    await content.load();
    await Future.wait([bank.load(), grids.load(), search.load()]);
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
      reading: prefs,
      review: review,
      game: game,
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

/// Scrolls the first scroll view to its very end. Parts near the end (the lesson's note,
/// for one) load when they come into view and make the page longer, so it looks again
/// until the end stays where it is.
Future<void> scrollToEnd(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  for (var i = 0; i < 50; i++) {
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    if (position.pixels >= position.maxScrollExtent) return;
  }
  fail('The page keeps getting longer.');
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
}
