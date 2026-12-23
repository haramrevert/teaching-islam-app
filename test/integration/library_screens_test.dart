import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/library/library.dart';
import 'package:teaching_islam/features/library/timeline.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pick two books and see them side by side', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Tall enough to show every Hanafi book at once.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final content = ContentRepository();
    await tester.runAsync(content.load);
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: TrackScope(
          track: Track()..muslim = 'yes',
          child: const MaterialApp(home: LibraryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hanafi').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    final hidaya = content.books['al-hidaya']!.title;
    final mabsut = content.books.values
        .firstWhere((b) => b.author.contains('Sarakhsi'))
        .title;
    await tester.tap(find.text(hidaya));
    await tester.pump();
    await tester.tap(find.text(mabsut));
    await tester.pumpAndSettle();
    expect(find.text('Compare books'), findsOneWidget);
    expect(find.text('Lessons that quote both'), findsOneWidget);
  });

  testWidgets('the timeline filters by field', (tester) async {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final content = ContentRepository();
    await tester.runAsync(content.load);
    await tester.pumpWidget(
      ContentScope(
        content: content,
        child: const MaterialApp(home: TimelineScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final all = buildTimeline(content).length;
    expect(find.textContaining('$all scholars'), findsOneWidget);
    await tester.tap(find.text(content.section('fiqh').short));
    await tester.pumpAndSettle();
    final fiqh = buildTimeline(content)
        .where((e) => e.sectionQuotes.containsKey('fiqh'))
        .length;
    expect(fiqh, lessThan(all));
    expect(find.textContaining('$fiqh scholars'), findsOneWidget);
  });
}
