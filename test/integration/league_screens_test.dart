import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/leagues/league_panel.dart';
import 'package:teaching_islam/features/leagues/league_screen.dart';
import 'package:teaching_islam/features/leagues/league_store.dart';

import '../support/app_driver.dart';
import '../support/fake_league_server.dart';

void main() {
  late FakeLeagueServer server;
  final before = leagueStore;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeLeagueServer();
    leagueStore = LeagueStore(
      url: 'https://leagues.example',
      call: server.call,
    );
  });
  tearDown(() => leagueStore = before);

  Future<GameStore> open(WidgetTester tester, {int points = 30}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 3000);
    addTearDown(tester.view.reset);
    final game = GameStore();
    await game.awardOnce('root:a.1', xp: points);
    await tester.pumpWidget(
      GameScope(
        store: game,
        child: const MaterialApp(home: LeagueScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return game;
  }

  testWidgets('without joining, the learner only meets their own weeks', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Bronze league'), findsOne);
    expect(
      find.text(
        '30 points this week. With 20 more you are in the Silver league from Monday.',
      ),
      findsOne,
    );
    expect(find.text('This is your best week of the last six.'), findsOne);
    expect(find.text('Leave and delete my data'), findsNothing);
    expect(server.requests, isEmpty);
  });

  testWidgets('joining shows the neighbours first and the rest on request', (
    tester,
  ) async {
    server.others = [
      for (var i = 0; i < 9; i++) ([i, i, 1], 100 + i, 0),
      ([20, 20, 1], 5, 0),
    ];
    await open(tester);
    await tapAndWait(tester, find.text('Join the league'));
    expect(find.text('Bronze league this week'), findsOne);
    expect(find.text('${leagueStore.name} (you)'), findsOne);
    expect(find.text('Patient Lantern 1'), findsOne); // Just ahead.
    expect(find.text('Gentle Astrolabe 1'), findsNothing); // First place.
    await tapAndWait(tester, find.text('Show all 11'));
    expect(find.text('Gentle Astrolabe 1'), findsOne);

    await tapAndWait(tester, find.text('Another name'));
    expect(find.text('${leagueStore.name} (you)'), findsOne);

    await tapAndWait(tester, find.text('Leave and delete my data'));
    await tapAndWait(tester, find.text('Leave and delete'));
    expect(server.requests.last, ('DELETE', '/me', null));
    expect(find.text('Join the league'), findsOne);
  });

  testWidgets('says so when nobody else is there, or few are', (tester) async {
    final game = await open(tester);
    await tapAndWait(tester, find.text('Join the league'));
    expect(find.textContaining('Nobody else has joined yet'), findsOne);
    server
      ..others = [
        ([0, 0, 1], 90, 1),
      ]
      ..wide = true;
    await leagueStore.sync(game);
    await tester.pumpAndSettle();
    expect(find.textContaining('the other leagues are listed'), findsOne);
    expect(find.text('Patient Lantern 1 · Silver'), findsOne);
  });

  testWidgets('a private group needs its code', (tester) async {
    server.groups.add('MNPQRSTV');
    await open(tester);
    await tapAndWait(tester, find.text('Join a group with a code'));
    await tester.enterText(find.byType(TextField), 'bcdf-ghjk');
    await tapAndWait(tester, find.text('Join'));
    expect(find.text('There is no group with this code.'), findsOne);
    await tapAndWait(tester, find.text('Join a group with a code'));
    await tester.enterText(find.byType(TextField), 'mnpq-rstv');
    await tapAndWait(tester, find.text('Join'));
    expect(find.text('MNPQ-RSTV'), findsOne);
    expect(find.text('Bronze league this week'), findsNothing);
    await tapAndWait(tester, find.text('Leave group').first);
    await tapAndWait(tester, find.text('Leave group').last);
    expect(find.text('Private group'), findsNothing);
  });

  testWidgets('without internet, every button says what happened', (
    tester,
  ) async {
    await open(tester);
    const nothing =
        'No connection, so nothing has changed. Try again when there is internet.';
    server.down = true;
    await tapAndWait(tester, find.text('Start a private group'));
    expect(find.text(nothing), findsOne);
    expect(find.text('Private group'), findsNothing);

    server.down = false;
    await tapAndWait(tester, find.text('Join the league'));
    await tapAndWait(tester, find.text('Start a private group'));
    expect(find.text('Private group'), findsOne);

    server.down = true;
    // Also for someone who takes part already.
    await tapAndWait(tester, find.text('Start a private group'));
    expect(find.text(nothing), findsOne);
    await tapAndWait(tester, find.text('Another name'));
    expect(find.textContaining('Others see your new name when'), findsOne);
    await tapAndWait(tester, find.text('Leave group').first);
    await tapAndWait(tester, find.text('Leave group').last);
    expect(find.text(nothing), findsOne);
    expect(find.text('Private group'), findsOne);
    await tapAndWait(tester, find.text('Leave the league, keep my groups'));
    expect(
      find.textContaining('Your name disappears from the league'),
      findsOne,
    );
    await tapAndWait(tester, find.text('Leave and delete my data'));
    await tapAndWait(tester, find.text('Leave and delete'));
    expect(
      find.textContaining('You have left. Your data is deleted'),
      findsOne,
    );
    expect(find.text('Join the league'), findsOne);
  });

  testWidgets('a group without a list yet says why', (tester) async {
    await open(tester);
    await tapAndWait(tester, find.text('Start a private group'));
    leagueStore = LeagueStore(
      url: 'https://leagues.example',
      call: server.call,
    );
    server.down = true;
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.text('Private group'), findsOne);
    expect(
      find.text('No connection. The list appears when there is internet.'),
      findsOne,
    );
  });

  testWidgets('"Your progress" leads to the leagues', (tester) async {
    // The level shows once a lesson is done.
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'no'
        ..done.add('foundations.core-beliefs.1'),
    );
    await tapAndWait(tester, find.text('Level 1'));
    await tester.scrollUntilVisible(find.text('Open leagues'), 200);
    await tapAndWait(tester, find.text('Open leagues'));
    expect(find.byType(LeagueScreen), findsOne);
    expect(find.byType(LeaguePanel), findsNothing);
  });
}
