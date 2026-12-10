import 'package:material_ui/material_ui.dart';

import 'data/content_repository.dart';
import 'screens/home_screen.dart';
import 'state/track.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final content = ContentRepository();
  final track = Track();
  await Future.wait([content.load(), track.load()]);
  runApp(TeachingIslamApp(content: content, track: track));
}

class TeachingIslamApp extends StatelessWidget {
  const TeachingIslamApp({super.key, required this.content, required this.track});

  final ContentRepository content;
  final Track track;

  @override
  Widget build(BuildContext context) {
    return ContentScope(
      content: content,
      child: TrackScope(
        track: track,
        child: MaterialApp(
          title: 'Learn Islam',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF475569),
              surface: const Color(0xFFF8FAFC),
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          ),
          home: const HomeScreen(),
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
