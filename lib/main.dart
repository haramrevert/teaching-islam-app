import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'features/reading/reading_prefs.dart';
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
  await Future.wait([content.load(), track.load(), reading.load()]);
  runApp(TeachingIslamApp(content: content, track: track, reading: reading));
}

class TeachingIslamApp extends StatelessWidget {
  const TeachingIslamApp({super.key, required this.content, required this.track, this.reading});

  final ContentRepository content;
  final Track track;

  /// Reading preferences; tests may leave this out and get the defaults.
  final ReadingPrefs? reading;

  @override
  Widget build(BuildContext context) {
    return ContentScope(
      content: content,
      child: TrackScope(
        track: track,
        child: ReadingScope(
          prefs: reading ?? ReadingPrefs(),
          child: MaterialApp(
            builder: (context, child) {
              final scale = ReadingScope.of(context).textScale;
              if (scale == null) return child!;
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              );
            },
            title: 'Learn Islam',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF475569),
                surface: const Color(0xFFF8FAFC),
              ),
              scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            ),
            home: const AppShell(),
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
  bool updateShouldNotify(ContentScope oldWidget) => content != oldWidget.content;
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
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    if (!track.onboarded) {
      return OnboardingScreen(onDone: () => setState(() => _tab = 0));
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        title: Text(_tab == 0 ? 'My path' : 'Explore',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: const [RoadmapScreen(), ExploreScreen()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.route_outlined), selectedIcon: Icon(Icons.route), label: 'My path'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explore'),
        ],
      ),
    );
  }
}
