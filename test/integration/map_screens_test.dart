import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/feedback/feedback_store.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/game/skill_tree_view.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/map/main_map.dart';
import 'package:teaching_islam/features/map/map_plan.dart';
import 'package:teaching_islam/features/map/map_view.dart';
import 'package:teaching_islam/features/map/subject_map.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/theme/app_colors.dart';

import '../support/app_driver.dart';

Future<RunningApp> _openMap(
  WidgetTester tester, {
  List<String> done = const [],
}) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = await startApp(
    tester,
    profile: (t) => t
      ..muslim = 'no'
      ..done.addAll(done),
  );
  await tester.tap(find.text('Map'));
  await tester.pumpAndSettle();
  return app;
}

double _zoom(WidgetTester tester) =>
    tester.state<MapViewState>(find.byType(MapView).last).camera.zoom;

void main() {
  testWidgets('on a phone lying on its side the map starts large enough', (
    tester,
  ) async {
    await _openMap(tester);
    final upright = _zoom(tester);
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    expect(_zoom(tester), greaterThan(upright * 0.8));
    // All of it is still one tap away.
    await tester.tap(find.byTooltip('Show all of it'));
    await tester.pumpAndSettle();
    expect(_zoom(tester), lessThan(upright * 0.6));
  });

  testWidgets('a subject on the main map says what it builds on and opens', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _openMap(tester);
    expect(find.byType(MainMap), findsOne);
    // As a screen reader does it: by the subject's name, not by its place.
    tester.semantics.tap(find.semantics.byLabel('Hadith grading'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Leads to: '), findsOne);
    await tester.tap(find.text('Open its map'));
    await tester.pumpAndSettle();
    expect(find.byType(SubjectMap), findsOne);
    expect(find.text('Chains and numbers'), findsOne);
    // The Arabic word and its transliteration, each on its own line.
    expect(find.text('عُلُومُ ٱلْحَدِيث'), findsOne);
    expect(find.text('ʿulūm al-ḥadīth'), findsOne);

    await tester.tap(find.text('Whole map'));
    await tester.pumpAndSettle();
    expect(find.byType(SubjectMap), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Open its map'), findsNothing);
    semantics.dispose();
  });

  testWidgets('quick jumps go from subject to subject and back once', (
    tester,
  ) async {
    await _openMap(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'Arabic'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Basics'));
    await tester.pumpAndSettle();
    expect(find.text('Next: The shahada: the declaration of faith'), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TreeScreen), findsNothing);
    expect(find.byType(MainMap), findsOne);
  });

  testWidgets('a lesson that was read but not checked says so on the map', (
    tester,
  ) async {
    await _openMap(
      tester,
      done: ['foundations.core-beliefs.1', 'foundations.core-beliefs.2'],
    );
    await tester.tap(find.widgetWithText(ActionChip, 'Basics'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Read, not checked yet')),
      findsWidgets,
    );
  });

  testWidgets('the map zooms with buttons and fingers, and never gets lost', (
    tester,
  ) async {
    await _openMap(tester);
    final start = _zoom(tester);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(_zoom(tester), greaterThan(start));
    await tester.tap(find.byTooltip('Show all of it'));
    await tester.pumpAndSettle();
    // Back to the same zoom, give or take rounding in the last digit.
    expect(_zoom(tester), closeTo(start, 1e-9));

    final middle = tester.getCenter(find.byType(MainMap));
    final a = await tester.startGesture(middle - const Offset(20, 0));
    final b = await tester.startGesture(middle + const Offset(20, 0));
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-8, 0));
      await b.moveBy(const Offset(8, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(_zoom(tester), greaterThan(start * 1.5));

    await tester.fling(find.byType(MainMap), const Offset(-3000, -3000), 4000);
    await tester.pumpAndSettle();
    final camera = tester.state<MapViewState>(find.byType(MapView)).camera;
    expect(camera.center.distance, lessThan(1100));
  });

  testWidgets('a topic on the map opens its lesson, a locked one says why', (
    tester,
  ) async {
    await _openMap(tester);
    await tester.tap(find.text('What’s next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The five pillars'));
    await tester.pumpAndSettle();
    expect(find.text('Opens after you pass:'), findsOne);
    await tester.tapAt(const Offset(200, 80));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The shahada: the declaration of faith'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOne);
  });

  testWidgets('a dot on the enlarged main map says which topic it is', (
    tester,
  ) async {
    await _openMap(tester);
    Future<void> tapFirstBasic() async {
      final camera = tester
          .state<MapViewState>(find.byType(MapView).last)
          .camera;
      await tester.tapAt(
        tester.getTopLeft(find.byType(MapView).last) +
            camera.toScreen(const Offset(0, -78)),
      );
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    await tapFirstBasic();
    expect(find.text('Topic: The shahada: the declaration of faith'), findsOne);
    expect(find.text('The other subjects build on it.'), findsOne);
  });

  testWidgets('the next topic of Law is the one of the learner\'s own school', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'yes'
        ..family = 'shia'
        ..tradition = 'twelver',
    );
    // The path has this one first for everybody.
    await tester.runAsync(() => app.game.passTopic('fiqh.akhlaq.1'));
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel('Law'));
    await tester.pumpAndSettle();
    // Law and Sects each build on the other.
    expect(find.textContaining('Goes hand in hand with: Sects'), findsOne);
    // The card stands clear of the circle it is about.
    final view = tester.getTopLeft(find.byType(MapView));
    final camera = tester.state<MapViewState>(find.byType(MapView)).camera;
    final card = find.ancestor(
      of: find.text('Open its map'),
      matching: find.byType(Material),
    );
    final law = MainPlan(tester.widget<MainMap>(find.byType(MainMap)).subjects)
        .hubs
        .firstWhere((h) => h.subject.id == 'fiqh');
    expect(
      tester.getRect(card.at(1)).contains(view + camera.toScreen(law.at)),
      isFalse,
    );
    await tester.tap(find.text('Open its map'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Next: The Ja'fari"), findsOne);
    semantics.dispose();
  });

  testWidgets(
    'a passed topic plays the chosen reward once, a test a bigger one',
    (tester) async {
      const channel = MethodChannel('org.teachingislam/feedback');
      final sounds = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        sounds.add((call.arguments as Map)['sound']);
        return 'played';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final feedback = FeedbackStore();
      await tester.runAsync(() => feedback.setSoundOn(true));
      addTearDown(feedback.dispose);

      Widget map(TopicState topic, BranchTestState test) => FeedbackScope(
        store: feedback,
        child: MaterialApp(
          theme: appTheme(AppColors.light),
          home: Scaffold(
            body: SubjectMap(
              color: Colors.teal,
              branches: [
                BranchLook(
                  title: 'One',
                  topics: [
                    TopicLook(
                      id: 'a',
                      title: 'A',
                      state: topic,
                      buildsOn: const [],
                    ),
                  ],
                  test: test,
                  topicsLeft: 0,
                ),
              ],
              onTopic: (_) {},
              onBranchTest: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpWidget(map(TopicState.open, BranchTestState.locked));
      await tester.pumpAndSettle();
      expect(sounds, isEmpty);
      await tester.pumpWidget(map(TopicState.passed, BranchTestState.ready));
      await tester.pumpAndSettle();
      expect(sounds.single, contains('topic_passed'));
      await tester.pumpWidget(map(TopicState.passed, BranchTestState.passed));
      await tester.pumpAndSettle();
      expect(sounds, hasLength(2));
      expect(sounds.last, contains('branch_passed'));
    },
  );

  testWidgets('light runs on the map once, after the learner comes back', (
    tester,
  ) async {
    final app = await _openMap(tester);
    await tester.tap(find.text('What’s next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The shahada: the declaration of faith'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => app.game.passTopic('foundations.core-beliefs.1'),
    );
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.textContaining('Next: The shahada'), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(find.text('The five pillars'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOne);
  });

  testWidgets('nothing moves by itself when the phone asks for less movement', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final app = await _openMap(tester);
    await tester.tap(find.text('What’s next'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => app.game.passTopic('foundations.core-beliefs.1'),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the choice of map or list is kept', (tester) async {
    await _openMap(tester);
    await tester.tap(find.byTooltip('Show as a list'));
    await tester.pumpAndSettle();
    expect(find.byType(MainMap), findsNothing);
    await tapAndWait(tester, find.text('Basics'));
    expect(find.byType(SubjectMap), findsNothing);
    await tester.tap(find.byTooltip('Show as a map'));
    await tester.pumpAndSettle();
    expect(find.byType(SubjectMap), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MainMap), findsOne);
  });

  testWidgets('a locked chapter test on the map says when it opens', (
    tester,
  ) async {
    await _openMap(tester);
    await tester.tap(find.text('What’s next'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Whole map'));
    tester
        .state<MapViewState>(find.byType(MapView).last)
        .goTo(const Offset(0, 700), 1, animate: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chapter test').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.textContaining('This optional test opens when'), findsOne);
  });
}
