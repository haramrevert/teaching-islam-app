import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'features/feedback/feedback_store.dart';
import 'features/game/game_store.dart';
import 'features/game/game_sync.dart';
import 'features/grid/rulings_grid.dart';
import 'features/people/people_store.dart';
import 'features/practice/practice_screen.dart';
import 'features/memorize/memorize_store.dart';
import 'features/memorize/mushaf.dart';
import 'features/quran/quran_data.dart';
import 'features/quran/root_screen.dart';
import 'features/practice/question.dart';
import 'features/presentation/presentation_prefs.dart';
import 'features/reading/reading_prefs.dart';
import 'features/saved/saved_screen.dart';
import 'features/saved/saved_store.dart';
import 'features/report/report_screen.dart';
import 'features/search/search_index.dart';
import 'features/search/search_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_look.dart';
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
  final memorize = MemorizeStore();
  final feedback = FeedbackStore();
  final game = GameStore();
  final people = PeopleStore();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Commissioner, Libre Franklin, Lexend, Source Serif 4, EB Garamond, Work Sans',
    ], await rootBundle.loadString('assets/fonts/looks/OFL.txt'));
  });
  await Future.wait([
    content.load(),
    track.load(),
    reading.load(),
    presentation.load(),
    review.load(),
    saved.load(),
    memorize.load(),
    feedback.load(),
    game.load(),
    people.load(),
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
      presentation: presentation,
      review: review,
      saved: saved,
      memorize: memorize,
      game: game,
      bank: bank,
      grids: grids,
      search: search,
      feedback: feedback,
      people: people,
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
    this.memorize,
    this.game,
    this.bank,
    this.grids,
    this.search,
    this.feedback,
    this.people,
  });

  final ContentRepository content;
  final Track track;

  /// Reading preferences, review memory and questions. Tests may leave these out and
  /// get empty ones.
  final ReadingPrefs? reading;
  final PresentationPrefs? presentation;
  final ReviewStore? review;
  final SavedStore? saved;
  final MemorizeStore? memorize;
  final GameStore? game;
  final QuestionBank? bank;
  final GridBank? grids;
  final SearchIndex? search;
  final FeedbackStore? feedback;
  final PeopleStore? people;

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
  late final QuestionBank _bank = widget.bank ?? QuestionBank(widget.content);
  late final FeedbackStore _feedback = widget.feedback ?? FeedbackStore();
  late final GridBank _grids = widget.grids ?? GridBank();
  late final MemorizeStore _memorize = widget.memorize ?? MemorizeStore();
  final Mushaf _mushaf = Mushaf();
  late final PeopleStore _people = widget.people ?? PeopleStore();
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
          _reading.look.light,
          look: _reading.look,
          spacing: _reading.spacing,
          calmMotion: _reading.calmMotion,
        ),
        darkTheme: appTheme(
          _reading.darkColors,
          look: _reading.look,
          spacing: _reading.spacing,
          calmMotion: _reading.calmMotion,
        ),
        themeMode: _reading.themeMode,
        home: const AppShell(),
      ),
    );
    // What every screen can reach, one line each so that new ones are easy to add.
    final scopes = <Widget Function(Widget child)>[
      (child) => ContentScope(content: widget.content, child: child),
      (child) => TrackScope(track: widget.track, child: child),
      (child) => ReadingScope(prefs: _reading, child: child),
      (child) => PresentationScope(prefs: _presentation, child: child),
      (child) => ReviewScope(store: _review, child: child),
      (child) => GameScope(store: _game, child: child),
      (child) => BankScope(bank: _bank, child: child),
      (child) => GridScope(bank: _grids, child: child),
      (child) => QuranScope(data: _quran, child: child),
      (child) => MushafScope(mushaf: _mushaf, child: child),
      (child) => MemorizeScope(store: _memorize, child: child),
      (child) => SearchScope(index: _search, child: child),
      (child) => SavedScope(store: _saved, child: child),
      (child) => FeedbackScope(store: _feedback, child: child),
      (child) => PeopleScope(store: _people, child: child),
    ];
    return scopes.reversed.fold<Widget>(app, (child, scope) => scope(child));
  }
}

class ContentScope extends InheritedWidget {
  const ContentScope({super.key, required this.content, required super.child});

  final ContentRepository content;

  static ContentRepository of(BuildContext context) => maybeOf(context)!;

  /// The content, or null in a widget test that builds one block on its own.
  static ContentRepository? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ContentScope>()?.content;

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
      if (mounted) unawaited(syncReports(context));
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
          style: AppLook.of(context) == AppLook.standard
              ? const TextStyle(fontWeight: FontWeight.w700)
              : null,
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

/// The app theme for light or dark mode, with the app's own colours and [look] attached.
/// [spacing] widens Latin text (see [ReadingPrefs.spacingFor]);
/// [calmMotion] makes screens change without sliding or zooming.
ThemeData appTheme(
  AppColors c, {
  AppLook look = AppLook.standard,
  int spacing = 0,
  bool calmMotion = false,
}) {
  var base = _lookTheme(c, look);
  if (calmMotion) {
    base = base.copyWith(
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const _NoTransitionBuilder(),
        },
      ),
    );
  }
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

ThemeData _lookTheme(AppColors c, AppLook look) {
  final brightness = c.isDark ? Brightness.dark : Brightness.light;
  if (look == AppLook.standard) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF475569),
        brightness: brightness,
        surface: c.canvas,
        // The tab bar, menus and dialogs. Null keeps the shades Flutter derives.
        surfaceContainer: c.isBlack ? c.canvas : null,
        surfaceContainerLow: c.isBlack ? c.card : null,
        surfaceContainerHigh: c.isBlack ? c.subtle : null,
        surfaceContainerHighest: c.isBlack ? c.subtle : null,
      ),
      scaffoldBackgroundColor: c.canvas,
      cardColor: c.card,
      dividerColor: c.line,
      extensions: [c, look],
    );
  }
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: look.round(0)),
    ),
  );
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      secondaryContainer: c.accentPanel,
      onSecondaryContainer: c.ink,
      surface: c.canvas,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      outline: c.muted,
      outlineVariant: c.line,
      surfaceContainer: c.canvas,
      surfaceContainerLow: c.card,
      surfaceContainerHigh: c.card,
      surfaceContainerHighest: c.subtle,
      surfaceTint: Colors.transparent,
    ),
    fontFamily: look.bodyFont,
    scaffoldBackgroundColor: c.canvas,
    cardColor: c.card,
    dividerColor: c.line,
    // The bars' titles. Without a colour, so that each bar sets one that shows on it.
    textTheme: TextTheme(titleLarge: look.title(const TextStyle(fontSize: 20))),
    cardTheme: CardThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: look.round(0),
        side: BorderSide(color: c.line),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: look.round(0)),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button),
    extensions: [c, look],
  );
}
