import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'features/game/game_store.dart';
import 'features/game/game_sync.dart';
import 'features/game/skill_tree.dart';
import 'features/game/trees_screen.dart';
import 'features/grid/rulings_grid.dart';
import 'features/practice/practice_screen.dart';
import 'features/quran/quran_data.dart';
import 'features/quran/root_screen.dart';
import 'features/practice/question.dart';
import 'features/presentation/presentation_prefs.dart';
import 'features/reading/reading_prefs.dart';
import 'features/saved/saved_screen.dart';
import 'features/saved/saved_store.dart';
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
  final presentation = PresentationPrefs();
  final review = ReviewStore();
  final saved = SavedStore();
  final game = GameStore();
  await Future.wait([
    content.load(),
    track.load(),
    reading.load(),
    presentation.load(),
    review.load(),
    saved.load(),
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
      presentation: presentation,
      review: review,
      saved: saved,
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
    this.presentation,
    this.review,
    this.saved,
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
  final PresentationPrefs? presentation;
  final ReviewStore? review;
  final SavedStore? saved;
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
  late final PresentationPrefs _presentation =
      widget.presentation ?? PresentationPrefs();
  late final ReviewStore _review = widget.review ?? ReviewStore();
  late final SavedStore _saved = widget.saved ?? SavedStore();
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
          final prefs = ReadingScope.of(context);
          final scale = prefs.textScale;
          if (scale == null && !prefs.calmMotion) return child!;
          var data = MediaQuery.of(context);
          if (scale != null) {
            data = data.copyWith(textScaler: TextScaler.linear(scale));
          }
          if (prefs.calmMotion) data = data.copyWith(disableAnimations: true);
          return MediaQuery(data: data, child: child!);
        },
        title: 'Learn Islam',
        debugShowCheckedModeBanner: false,
        theme: appTheme(
          AppColors.light,
          spacing: _reading.spacing,
          calmMotion: _reading.calmMotion,
        ),
        darkTheme: appTheme(
          AppColors.dark,
          spacing: _reading.spacing,
          calmMotion: _reading.calmMotion,
        ),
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
          child: PresentationScope(
            prefs: _presentation,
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
                        child: SearchScope(
                          index: _search,
                          child: SavedScope(store: _saved, child: app),
                        ),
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
            tooltip: 'Saved',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SavedScreen()),
            ),
          ),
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
/// The app's theme. [spacing] widens Latin text (see [ReadingPrefs.spacingFor]);
/// [calmMotion] makes screens change without sliding or zooming.
ThemeData appTheme(AppColors c, {int spacing = 0, bool calmMotion = false}) {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF475569),
      brightness: c.isDark ? Brightness.dark : Brightness.light,
      surface: c.canvas,
    ),
    scaffoldBackgroundColor: c.canvas,
    cardColor: c.card,
    dividerColor: c.line,
    extensions: [c],
    pageTransitionsTheme: calmMotion
        ? PageTransitionsTheme(
            builders: {
              for (final p in TargetPlatform.values)
                p: const _NoTransitionBuilder(),
            },
          )
        : null,
  );
  final gap = ReadingPrefs.spacingFor(spacing);
  if (gap.letter == 0 && gap.word == 0) return base;
  TextStyle? wide(TextStyle? s) =>
      s?.copyWith(letterSpacing: gap.letter, wordSpacing: gap.word);
  final t = base.textTheme;
  return base.copyWith(
    textTheme: t.copyWith(
      displayLarge: wide(t.displayLarge),
      displayMedium: wide(t.displayMedium),
      displaySmall: wide(t.displaySmall),
      headlineLarge: wide(t.headlineLarge),
      headlineMedium: wide(t.headlineMedium),
      headlineSmall: wide(t.headlineSmall),
      titleLarge: wide(t.titleLarge),
      titleMedium: wide(t.titleMedium),
      titleSmall: wide(t.titleSmall),
      bodyLarge: wide(t.bodyLarge),
      bodyMedium: wide(t.bodyMedium),
      bodySmall: wide(t.bodySmall),
      labelLarge: wide(t.labelLarge),
      labelMedium: wide(t.labelMedium),
      labelSmall: wide(t.labelSmall),
    ),
  );
}

/// Shows the next screen at once, for the calmer-motion setting.
class _NoTransitionBuilder extends PageTransitionsBuilder {
  const _NoTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
