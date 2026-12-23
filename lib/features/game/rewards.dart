import '../../data/content_repository.dart';
import 'game_store.dart';
import 'skill_tree.dart';

/// What the learner has done so far, as counts that only go up. Everything that can be
/// earned hangs on these, so nothing that was earned is ever taken back.
class Achieved {
  Achieved(this.game);

  final GameStore game;

  int get level => game.level;
  int get chapterTests => game.branchTests;
  int get weeksKept => game.rhythm.weeksKept;
  int get remembered => game.rooted.length;

  int rememberedIn(String section) =>
      game.rooted.where((id) => id.startsWith('$section.')).length;
  int testsIn(String section) => game.branchTestsIn(section);
}

/// Something the learner can pick for their profile, and what earns it.
class Reward {
  const Reward(this.id, this.name, {this.need, this.has});

  final String id;
  final String name;

  /// What earns it, in words. Null when it is there from the start.
  final String? need;
  final bool Function(Achieved a)? has;

  bool earned(Achieved a) => has?.call(a) ?? true;
}

Reward _level(String id, String name, int level) =>
    Reward(id, name, need: 'Reach level $level', has: (a) => a.level >= level);

Reward _tests(String id, String name, int n) => Reward(
  id,
  name,
  need: n == 1 ? 'Pass a chapter test' : 'Pass $n chapter tests',
  has: (a) => a.chapterTests >= n,
);

Reward _weeks(String id, String name, int n) => Reward(
  id,
  name,
  need: 'Keep your weekly goal $n times',
  has: (a) => a.weeksKept >= n,
);

Reward _remembered(String id, String name, int n) => Reward(
  id,
  name,
  need: 'Still know $n topics days later',
  has: (a) => a.remembered >= n,
);

/// The geometric patterns of the emblem; drawn in emblem.dart.
final patterns = [
  const Reward('star8', 'Eight-pointed star'),
  const Reward('star6', 'Six-pointed star'),
  const Reward('octagon', 'Octagon'),
  _level('star10', 'Ten-pointed star', 3),
  _level('star12', 'Twelve-pointed star', 6),
  _remembered('rosette8', 'Eight-fold rosette', 5),
  _weeks('rosette10', 'Ten-fold rosette', 4),
  _tests('rosette12', 'Twelve-fold rosette', 2),
  _remembered('star16', 'Sixteen-pointed star', 25),
  _tests('rosette16', 'Sixteen-fold rosette', 8),
];

final frames = [
  const Reward('none', 'No frame'),
  _level('line', 'Single line', 2),
  _tests('double', 'Double line', 1),
  _weeks('dots', 'Dotted', 2),
  _tests('beads', 'Beaded', 4),
  _tests('scallop', 'Scalloped', 10),
];

/// Colours by section id, so that a colour says something about what was studied.
List<Reward> colorsOf(ContentRepository content) => [
  for (final s in content.sections)
    // A subject without a lesson yet offers nothing to earn.
    if (s.modules.any(
      (m) => m.lessonIds.any((l) => !content.lessonNow(l).isPlaceholder),
    ))
      if (const {'foundations', 'fiqh', 'quran', 'aqeedah'}.contains(s.id))
        Reward(s.id, s.title)
      else
        Reward(
          s.id,
          s.title,
          need: 'Still know a topic of ${s.title} days later',
          has: (a) => a.rememberedIn(s.id) >= 1,
        ),
];

/// Titles describe how someone studies. None claims religious learning or authority.
/// With [trees], subjects that have no chapter test yet are left out.
List<Reward> titlesOf(ContentRepository content, [SkillTrees? trees]) => [
  const Reward('newcomer', 'Newcomer'),
  _level('reader', 'Reader', 3),
  _level('regular', 'Regular reader', 6),
  _level('student', 'Student', 10),
  _level('dedicated', 'Dedicated student', 15),
  _level('experienced', 'Experienced student', 22),
  _level('lifelong', 'Lifelong student', 30),
  _weeks('steady', 'Steady', 4),
  _weeks('constant', 'Constant', 12),
  _weeks('year', 'A year of study', 52),
  _remembered('memory', 'Good memory', 10),
  _remembered('long-memory', 'Long memory', 40),
  _tests('tested', 'Put to the test', 1),
  _tests('wide', 'Widely tested', 6),
  for (final s in content.sections)
    if (trees?.byId(s.id)?.branches.any((b) => b.written.length > 1) ?? true)
      Reward(
        'in-${s.id}',
        'Tested in ${s.title.split(RegExp(' and |:')).first}',
        need: 'Pass a chapter test in ${s.title}',
        has: (a) => a.testsIn(s.id) >= 1,
      ),
];

/// Everything that can be earned, with the kind in front of the id.
Map<String, Reward> allRewards(ContentRepository content) => {
  for (final (kind, list) in [
    ('title', titlesOf(content)),
    ('pattern', patterns),
    ('frame', frames),
    ('color', colorsOf(content)),
  ])
    for (final r in list) '$kind:${r.id}': r,
};

/// What was earned since the learner was last told.
List<Reward> takeNewRewards(GameStore game, ContentRepository content) {
  final all = allRewards(content);
  final done = Achieved(game);
  final fresh = game.takeNewRewards({
    for (final e in all.entries)
      if (e.value.earned(done)) e.key,
  });
  return [for (final id in fresh) all[id]!];
}

/// The learner's choices, falling back to the first one when nothing is chosen.
class Look {
  Look(GameStore game, ContentRepository content)
    : name = game.look('name'),
      title = _pick(titlesOf(content), game.look('title')),
      pattern = _pick(patterns, game.look('pattern')).id,
      frame = _pick(frames, game.look('frame')).id,
      color = _pick(colorsOf(content), game.look('color')).id;

  final String? name;
  final Reward title;
  final String pattern;
  final String frame;
  final String color;

  static Reward _pick(List<Reward> from, String? id) =>
      from.firstWhere((r) => r.id == id, orElse: () => from.first);
}
