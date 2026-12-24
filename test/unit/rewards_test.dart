import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/game/game_store.dart';
import 'package:teaching_islam/features/game/rewards.dart';
import 'package:teaching_islam/features/game/skill_tree.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository content;

  setUpAll(() async {
    content = ContentRepository();
    await content.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a new learner can choose from the start, and no id is used twice', () {
    final done = Achieved(GameStore());
    final lists = [titlesOf(content), patterns, frames, colorsOf(content)];
    var count = 0;
    for (final list in lists) {
      expect(list.first.earned(done), isTrue);
      count += list.length;
      for (final r in list) {
        expect(r.earned(done), r.need == null, reason: r.id);
      }
    }
    expect(allRewards(content).length, count);
  });

  test('titles claim no religious learning or authority', () {
    final claims = RegExp(
      'mufti|hafiz|alim|shaykh|sheikh|imam|mujtahid|scholar|faqih|qadi|qari|mawlana|'
      'ustadh|ayatollah|pious|believer',
      caseSensitive: false,
    );
    for (final t in titlesOf(content)) {
      expect(t.name, isNot(contains(claims)));
    }
  });

  test('a subject offers a title only when it has a chapter test', () async {
    final trees = await SkillTrees.load(content);
    for (final t in titlesOf(content, trees)) {
      if (!t.id.startsWith('in-')) continue;
      final tree = trees.byId(t.id.substring(3))!;
      expect(tree.branches.any((b) => b.written.length > 1), isTrue);
    }
  });

  test('a chapter test earns its special rewards, told once', () async {
    final game = GameStore();
    expect(takeNewRewards(game, content), isEmpty, reason: 'the first look');
    await game.passBranch('fiqh/schools', section: 'fiqh');
    expect(
      {for (final r in takeNewRewards(game, content)) r.name},
      {'Put to the test', 'Tested in Fiqh', 'Double line'},
    );
    expect(takeNewRewards(game, content), isEmpty);
    // Usul al-fiqh is another subject, although its id contains "fiqh".
    expect(game.branchTestsIn('usul-al-fiqh'), 0);
  });

  test('the look is saved, and an unknown choice falls back', () async {
    final game = GameStore();
    await game.setLook('name', '  Noor ');
    await game.setLook('pattern', 'octagon');
    await game.setLook('frame', 'gone-in-a-later-version');
    final again = GameStore();
    await again.load();
    final look = Look(again, content);
    expect(look.name, 'Noor');
    expect(look.pattern, 'octagon');
    expect(look.frame, 'none');
    await again.setLook('name', ' ');
    expect(Look(again, content).name, isNull);
    await again.reset();
    expect(Look(again, content).pattern, patterns.first.id);
  });
}
