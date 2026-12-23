import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'features/game/game_store.dart';
import 'features/game/game_sync.dart';
import 'features/game/skill_tree.dart';
import 'features/game/trees_screen.dart';
import 'features/grid/rulings_grid.dart';
import 'features/leagues/league_store.dart';
import 'features/practice/practice_screen.dart';
import 'features/quran/quran_data.dart';
import 'features/quran/root_screen.dart';
import 'features/practice/question.dart';
import 'features/reading/reading_prefs.dart';
import 'features/search/search_index.dart';
import 'features/search/search_screen.dart';
import 'theme/app_colors.dart';
import 'widgets/one_line.dart';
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
  final game = GameStore();
  await Future.wait([
    content.load(),
    track.load(),
    reading.load(),
    review.load(),
    game.load(),
  ]);
  final bank = QuestionBank(content);
  final grids = GridBank();
  final search = SearchIndex(content);
  await Future.wait([bank.load(), grids.load(), search.load()]);
  final trees = await SkillTrees.load(content);
  final sync = ReviewSync(track: track, bank: bank, store: review);
  await sync.sync();
  await GameSync(track: track, bank: bank, review: review, game: game).sync();
  runApp(
    TeachingIslamApp(
      content: content,
      track: track,
      reading: reading,
      review: review,
      game: game,
      trees: trees,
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
    this.game,
    this.trees,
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
  final GameStore? game;
  final SkillTrees? trees;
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
  late final SkillTrees _trees = widget.trees ?? SkillTrees.of(widget.content);
  late final QuestionBank _bank = widget.bank ?? QuestionBank(widget.content);
  late final GridBank _grids = widget.grids ?? GridBank();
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
              child: TreesScope(
                trees: _trees,
                child: BankScope(
                  bank: _bank,
                  child: GridScope(
                    bank: _grids,
                    child: QuranScope(
                      data: _quran,
                      child: SearchScope(index: _search, child: app),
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

/// The tabs: the learner's path, the skill trees (when the game layer is on), and
/// everything else. Shows the starting questions first.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  _Tab _tab = _Tab.path;

  @override
  void initState() {
    super.initState();
    // Looks for a newer version at launch, at most every 4 hours (Settings > Check for updates).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(offerUpdateIfAny(context));
      // This week's points, if the learner joined a league and shows the game layer.
      final game = mounted ? GameScope.shownOf(context) : null;
      if (game != null) unawaited(leagueStore.sync(game));
    });
  }

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    if (!track.onboarded) {
      return OnboardingScreen(onDone: () => setState(() => _tab = _Tab.path));
    }
    final tabs = [
      _Tab.path,
      if (GameScope.shownOf(context) != null) _Tab.trees,
      _Tab.explore,
    ];
    final tab = tabs.contains(_tab) ? _tab : _Tab.path;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.of(context).canvas,
        title: OneLine(
          tab.title,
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
        index: tabs.indexOf(tab),
        children: [
          for (final t in tabs) KeyedSubtree(key: ValueKey(t), child: t.screen),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.indexOf(tab),
        onDestinationSelected: (i) => setState(() => _tab = tabs[i]),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

enum _Tab {
  path('My path', Icons.route_outlined, Icons.route, RoadmapScreen()),
  trees('Map', Icons.hub_outlined, Icons.hub, TreesScreen()),
  explore('Explore', Icons.explore_outlined, Icons.explore, ExploreScreen());

  const _Tab(this.label, this.icon, this.selectedIcon, this.screen);

  /// The short name on the tab bar.
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;

  String get title => this == trees ? 'Knowledge map' : label;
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
