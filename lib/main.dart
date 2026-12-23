import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'features/game/game_store.dart';
import 'features/game/game_sync.dart';
import 'features/grid/rulings_grid.dart';
import 'features/practice/practice_screen.dart';
import 'features/memorize/memorize_store.dart';
import 'features/memorize/mushaf.dart';
import 'features/quran/quran_data.dart';
import 'features/quran/root_screen.dart';
import 'features/practice/question.dart';
import 'features/reading/reading_prefs.dart';
import 'features/search/search_index.dart';
import 'features/search/search_screen.dart';
import 'theme/app_colors.dart';
import 'features/review/review_store.dart';
import 'features/review/review_widgets.dart';
import 'features/update/update_widgets.dart';
import 'screens/explore_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/roadmap_screen.dart';
import 'screens/settings_screen.dart';
import 'state/track.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final content = ContentRepository();
  final track = Track();
  final reading = ReadingPrefs();
  final review = ReviewStore();
  final memorize = MemorizeStore();
  final game = GameStore();
  await Future.wait([
    content.load(),
    track.load(),
    reading.load(),
    review.load(),
    memorize.load(),
    game.load(),
  ]);
  final bank = QuestionBank(content);
  final grids = GridBank();
  final search = SearchIndex(content);
  await Future.wait([bank.load(), grids.load(), search.load()]);
  final sync = ReviewSync(track: track, bank: bank, store: review);
  await sync.sync();
  await GameSync(track: track, bank: bank, review: review, game: game).sync();
  runApp(
    TeachingIslamApp(
      content: content,
      track: track,
      reading: reading,
      review: review,
      memorize: memorize,
      game: game,
      bank: bank,
      grids: grids,
      search: search,
    ),
  );
}

class TeachingIslamApp extends StatefulWidget {
  const TeachingIslamApp({
    super.key,
    required this.content,
    required this.track,
    this.reading,
    this.review,
    this.memorize,
    this.game,
    this.bank,
    this.grids,
    this.search,
  });

  final ContentRepository content;
  final Track track;

  /// Reading preferences, review memory and questions. Tests may leave these out and
  /// get empty ones.
  final ReadingPrefs? reading;
  final ReviewStore? review;
  final MemorizeStore? memorize;
  final GameStore? game;
  final QuestionBank? bank;
  final GridBank? grids;
  final SearchIndex? search;

  @override
  State<TeachingIslamApp> createState() => _TeachingIslamAppState();
}

class _TeachingIslamAppState extends State<TeachingIslamApp> {
  late final ReadingPrefs _reading = widget.reading ?? ReadingPrefs();
  late final ReviewStore _review = widget.review ?? ReviewStore();
  late final GameStore _game = widget.game ?? GameStore();
  late final QuestionBank _bank = widget.bank ?? QuestionBank(widget.content);
  late final GridBank _grids = widget.grids ?? GridBank();
  late final MemorizeStore _memorize = widget.memorize ?? MemorizeStore();
  final Mushaf _mushaf = Mushaf();
  final QuranData _quran = QuranData();
  late final SearchIndex _search = widget.search ?? SearchIndex(widget.content);

  @override
  Widget build(BuildContext context) {
    final app = ListenableBuilder(
      listenable: _reading,
      builder: (context, _) => MaterialApp(
        builder: (context, child) {
          final scale = ReadingScope.of(context).textScale;
          if (scale == null) return child!;
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          );
        },
        title: 'Learn Islam',
        debugShowCheckedModeBanner: false,
        theme: appTheme(AppColors.light),
        darkTheme: appTheme(AppColors.dark),
        themeMode: _reading.themeMode,
        home: const AppShell(),
      ),
    );
    return ContentScope(
      content: widget.content,
      child: TrackScope(
        track: widget.track,
        child: ReadingScope(
          prefs: _reading,
          child: ReviewScope(
            store: _review,
            child: GameScope(
              store: _game,
              child: BankScope(
                bank: _bank,
                child: GridScope(
                  bank: _grids,
                  child: QuranScope(
                    data: _quran,
                    child: MushafScope(
                      mushaf: _mushaf,
                      child: MemorizeScope(
                        store: _memorize,
                        child: SearchScope(index: _search, child: app),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ContentScope extends InheritedWidget {
  const ContentScope({super.key, required this.content, required super.child});

  final ContentRepository content;

  static ContentRepository of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ContentScope>()!.content;

  @override
  bool updateShouldNotify(ContentScope oldWidget) =>
      content != oldWidget.content;
}

/// Two tabs: the learner's path, and everything else. Shows the starting questions first.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Looks for a newer version at launch, at most every 4 hours (Settings > Check for updates).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(offerUpdateIfAny(context));
    });
  }

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    if (!track.onboarded) {
      return OnboardingScreen(onDone: () => setState(() => _tab = 0));
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).canvas,
        title: Text(
          _tab == 0 ? 'My path' : 'Explore',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [RoadmapScreen(), ExploreScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'My path',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
        ],
      ),
    );
  }
}

/// The app theme for light or dark mode, with the app's own colours attached.
ThemeData appTheme(AppColors c) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF475569),
    brightness: c.isDark ? Brightness.dark : Brightness.light,
    surface: c.canvas,
  ),
  scaffoldBackgroundColor: c.canvas,
  cardColor: c.card,
  dividerColor: c.line,
  extensions: [c],
);
