import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/backup/backup_screen.dart';
import 'package:teaching_islam/features/cards/deck.dart';
import 'package:teaching_islam/features/cards/deck_screen.dart';
import 'package:teaching_islam/features/cards/flash_card_screen.dart';
import 'package:teaching_islam/features/cards/flash_pile.dart';
import 'package:teaching_islam/features/experiments/experiment.dart';
import 'package:teaching_islam/features/experiments/experiments_screen.dart';
import 'package:teaching_islam/features/feedback/feedback_screen.dart';
import 'package:teaching_islam/features/feedback/feedback_store.dart';
import 'package:teaching_islam/features/game/game_screen.dart';
import 'package:teaching_islam/features/game/profile_screen.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';
import 'package:teaching_islam/features/game/trees_screen.dart';
import 'package:teaching_islam/features/glossary/glossary_screen.dart';
import 'package:teaching_islam/features/icons/app_icon_screen.dart';
import 'package:teaching_islam/features/leagues/league_screen.dart';
import 'package:teaching_islam/features/leagues/league_store.dart';
import 'package:teaching_islam/features/library/library.dart';
import 'package:teaching_islam/features/library/timeline.dart';
import 'package:teaching_islam/features/memorize/learn_screen.dart';
import 'package:teaching_islam/features/memorize/memorize_screen.dart';
import 'package:teaching_islam/features/memorize/mushaf.dart';
import 'package:teaching_islam/features/memorize/revise_screen.dart';
import 'package:teaching_islam/features/memorize/sura_screen.dart';
import 'package:teaching_islam/features/people/people_quiz.dart';
import 'package:teaching_islam/features/people/people_screen.dart';
import 'package:teaching_islam/features/people/person_sheet.dart';
import 'package:teaching_islam/features/presentation/presentation_screen.dart';
import 'package:teaching_islam/features/progress/progress_screen.dart';
import 'package:teaching_islam/features/quran/root_screen.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/features/reading/reading_screen.dart';
import 'package:teaching_islam/features/skills/skills_screen.dart';
import 'package:teaching_islam/features/tracing/trace_screen.dart';
import 'package:teaching_islam/features/typing/phone_keyboard.dart';
import 'package:teaching_islam/features/report/report_screen.dart';
import 'package:teaching_islam/features/saved/saved_screen.dart';
import 'package:teaching_islam/features/saved/saved_store.dart';
import 'package:teaching_islam/features/search/search_screen.dart';
import 'package:teaching_islam/features/tajweed/marked_sura_screen.dart';
import 'package:teaching_islam/features/tajweed/rule_screen.dart';
import 'package:teaching_islam/features/tajweed/rules.dart';
import 'package:teaching_islam/features/tajweed/tajweed_data.dart';
import 'package:teaching_islam/features/tajweed/tajweed_store.dart';
import 'package:teaching_islam/features/tajweed/trainer_screen.dart';
import 'package:teaching_islam/features/web/web_index.dart';
import 'package:teaching_islam/features/web/web_screen.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/screens/about_screen.dart';
import 'package:teaching_islam/screens/choice_screen.dart';
import 'package:teaching_islam/screens/lesson_screen.dart';
import 'package:teaching_islam/screens/section_screen.dart';
import 'package:teaching_islam/screens/onboarding_screen.dart';
import 'package:teaching_islam/screens/settings_screen.dart';
import 'package:teaching_islam/screens/word_screen.dart';
import 'package:teaching_islam/state/choices.dart';

import '../support/app_driver.dart';
import '../support/fake_league_server.dart';
import '../support/screen_checker.dart';

/// Opens every lesson, section, word and other screen but the questions (they are in
/// every_question_test.dart) once on a small phone with the
/// largest text, in light and both dark modes. Fails on any layout error (text that does not
/// fit shows up as one), on text that is too pale to read, on words split over two
/// lines, on cut-off titles, on Arabic and English on one line, and on other languages
/// shown as Arabic.
void main() {
  setUpAll(loadRealFonts);

  for (final (name, mode, black) in screenModes) {
    testWidgets('every screen fits and is readable, $name mode', (
      tester,
    ) async {
      final checker = await ScreenChecker.start(
        tester,
        mode: mode,
        black: black,
      );
      final ScreenChecker(:app, :navigator, :problems, :check, :open) = checker;
      final ContentRepository content = ContentScope.of(
        tester.element(find.byType(AppShell)),
      );
      // Load the Quran data first: word pages and lessons do not wait for it.
      final mushaf = MushafScope.of(navigator.context);
      await tester.runAsync(mushaf.load);
      final quran = QuranScope.maybeOf(navigator.context)!;
      final roots = <String>{};
      await tester.runAsync(() async {
        for (final id in content.terms.keys) {
          final root = await quran.rootOfTerm(id);
          if (root != null) roots.add(root);
        }
        await quran.verse('1:1');
      });
      expect(roots.length, greaterThan(10));

      check('My path');
      await tester.tap(find.text('Explore'));
      await tester.pumpAndSettle();
      check('Explore');
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      check('Knowledge map');
      for (final tree in TreesScope.maybeOf(navigator.context)!.all) {
        await open('List of ${tree.id}', TreeScreen(treeId: tree.id));
      }
      // Large text starts with the list; the drawn map has to hold it too.
      await tester.tap(find.byTooltip('Show as a map'));
      await tester.pumpAndSettle();
      check('Drawn knowledge map');
      for (final tree in TreesScope.maybeOf(navigator.context)!.all) {
        await open('Map of ${tree.id}', TreeScreen(treeId: tree.id));
      }
      await open('Your progress', const GameScreen());
      await open('Your profile', const ProfileScreen());
      final leagues = leagueStore;
      final server = FakeLeagueServer()
        ..wide = true
        ..others = [
          ([12, 8, 88], 500, 4),
          ([13, 36, 99], 0, 3),
        ];
      leagueStore = LeagueStore(
        url: 'https://leagues.example',
        call: server.call,
      );
      await open(
        'Leagues',
        const LeagueScreen(),
        then: () async {
          await leagueStore.joinLeague(app.game);
          await leagueStore.createGroup(app.game);
        },
      );
      leagueStore = leagues;
      await open(
        'First question',
        OnboardingScreen(onDone: ({required presetApplied}) {}),
      );
      await open('Settings', const SettingsScreen());
      await open('Reading', const ReadingScreen());
      final feedback = FeedbackScope.read(navigator.context)!;
      await feedback.setSoundOn(true);
      await feedback.setVibrationOn(true);
      await open('Sounds and vibrations', const FeedbackScreen());
      await open('New options', const ExperimentsScreen());
      for (final e in (await tester.runAsync(loadExperiments))!) {
        await open('Experiment ${e.id}', ExperimentScreen(experiment: e));
      }
      await open('App icon', const AppIconScreen(branchTests: 0));
      await open('Progress file', const BackupScreen());
      await open('About', const AboutScreen());
      await open('Report a problem', const ReportScreen());
      await open('Your reading', const ProgressScreen());
      await open('Your Arabic', const SkillsScreen(color: Colors.indigo));
      await open('Phone keyboard', const PhoneKeyboardScreen());
      await open(
        'Trace a letter',
        const TraceScreen(
          letters: [
            {'letter': 'ص', 'name': 'ṣād'},
          ],
          color: Colors.indigo,
        ),
      );
      await open('Library', const LibraryScreen());
      await open('Timeline', const TimelineScreen());
      for (final key in const [
        (WebKind.topic, 'foundations.core-beliefs.1'),
        (WebKind.person, 'umar'),
        (WebKind.book, 'al-hidaya'),
        (WebKind.word, 'adl'),
      ]) {
        await open('Connections of ${key.$2}', WebScreen(start: key));
      }
      await open('Sounds and pictures', const PresentationScreen());
      await open('Glossary', const GlossaryScreen());
      final wudu = content.lessonNow('fiqh.purity.1');
      await open(
        'Lesson as cards',
        DeckScreen(
          section: content.section('fiqh'),
          lesson: wudu,
          cards: const [ReadCard('One card.')],
        ),
      );
      final pile = FlashPileScope.maybeOf(navigator.context)!;
      await open('Flash cards', FlashCardScreen(cards: pile.due()));
      await open('Nothing saved', const SavedScreen());
      final saved = SavedScope.maybeOf(navigator.context)!;
      await tester.runAsync(() async {
        await saved.toggle(SavedKind.lesson, 'fiqh.purity.1');
        await saved.toggle(SavedKind.word, content.terms.keys.first);
      });
      await open('Saved', const SavedScreen());
      await open("Who's who", const PeopleScreen());
      for (final circle in content.people.circles) {
        await open('Group ${circle.id}', CircleScreen(circle: circle));
        await open('Check ${circle.id}', PeopleQuizScreen(circle: circle));
      }
      for (final id in content.people.byId.keys) {
        await open('Person $id', Scaffold(body: PersonCard(id: id)));
      }
      for (final key in choices.keys) {
        await open('Choice $key', ChoiceScreen(choiceKey: key));
      }
      for (final section in content.sections) {
        await open('Section ${section.id}', SectionScreen(section: section));
        for (final id in section.modules.expand((m) => m.lessonIds)) {
          await open(
            'Lesson $id',
            LessonScreen(section: section, lesson: content.lessonNow(id)),
          );
        }
      }
      for (final id in content.terms.keys) {
        await open('Word $id', WordScreen(termId: id));
      }
      for (final root in roots) {
        await open('Root $root', RootScreen(root: root));
      }
      for (final query in ['pilgrim', 'wudu', 'prayer', 'رسول', 'imam']) {
        await open(
          'Search $query',
          const SearchScreen(),
          then: () => tester.enterText(find.byType(TextField), query),
        );
      }
      await tester.runAsync(() async {
        await TajweedData.shared.load();
        await TajweedStore.shared.load();
      });
      await open('Tajweed trainer', const TrainerScreen());
      await open('Marked sura', const MarkedSuraScreen());
      for (final group in RuleGroup.values) {
        await open('Tajweed rules ${group.name}', RuleScreen(group: group));
      }
      final books = content.books.keys.toList();
      for (final id in books) {
        await open('Book $id', BookScreen(bookId: id));
      }
      await open('Two books', CompareBooksScreen(a: books[0], b: books[1]));
      // The rulings grid with only the learner's own school.
      app.track.rulingsView = 'mine';
      await open(
        'Only my school',
        LessonScreen(
          section: content.section('fiqh'),
          lesson: content.lessonNow('fiqh.purity.1'),
        ),
      );

      // The first part of a lesson in steps.
      final reading = ReadingScope.of(navigator.context);
      await tester.runAsync(() => reading.setLessonSteps(true));
      await open(
        'Lesson in steps',
        LessonScreen(
          section: content.section('fiqh'),
          lesson: content.lessonNow('fiqh.purity.1'),
        ),
      );
      // Memorizing: a short and a long verse, through every kind of step.
      await tester.runAsync(
        () => app.memorize.alreadyKnown(['112:1', '112:2', '2:14']),
      );
      await open('Memorize', const MemorizeScreen());
      await open('Memorizing settings', const MemorizeSettings());
      for (final sura in [9, 112]) {
        await open('Sura $sura', MemorizeSura(sura: sura));
      }
      Future<void> press(String label) async {
        await tester.tap(find.textContaining(RegExp('^$label')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pumpAndSettle();
        check('Memorizing, after "$label"');
      }

      for (final ref in ['112:3', '2:14']) {
        final learn = LearnScreen(portion: [mushaf.verse(ref)], mushaf: mushaf);
        navigator.push(MaterialPageRoute<void>(builder: (_) => learn));
        await tester.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          await press('I read it aloud');
        }
        await press('I said it');
        await press('I said it');
        await press('Show only the first word');
        await press('Show the verse');
        navigator.pop();
        await tester.pumpAndSettle();
      }
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ReviseScreen(
            title: 'Recent revision',
            refs: const ['112:1', '112:2'],
            mushaf: mushaf,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await press('Show only the first word');
      await press('Show the verses');
      await press('Slip in verse 2');
      await press('1 with a slip');
      navigator.pop();
      await tester.pumpAndSettle();
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
