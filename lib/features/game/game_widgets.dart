import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../feedback/feedback_store.dart';
import '../feedback/moments.dart';
import 'celebration.dart';
import 'emblem.dart';
import 'game_screen.dart';
import 'game_store.dart';
import 'profile_screen.dart';
import 'rewards.dart';
import 'rhythm.dart';
import 'skill_tree.dart';

const gameAccent = Color(0xFF0F766E);
const gameTint = Color(0xFFD5F5EF);

/// The colours of XP and levels: teal in the standard look, the accent of any other look.
extension GameColors on AppColors {
  Color get gameInk => plainPages ? accentInk : readable(gameAccent, gameTint);
  Color get gamePanel => plainPages ? accentPanel : tint(gameAccent, gameTint);
}

const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// A bar that fills as the current level's XP comes in.
class LevelBar extends StatelessWidget {
  const LevelBar({super.key, required this.game, this.height = 8});

  final GameStore game;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: LinearProgressIndicator(
      value: game.xpInLevel / game.xpOfLevel,
      minHeight: height,
      color: AppColors.of(context).gameInk,
      backgroundColor: AppColors.of(context).gamePanel,
      semanticsLabel: 'Level ${game.level}',
    ),
  );
}

/// The seven days of this week. A studied day has a check mark, so colour is not the only cue.
class WeekDots extends StatelessWidget {
  const WeekDots({super.key, required this.rhythm, this.size = 16});

  final Rhythm rhythm;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = c.gameInk;
    final studied = [
      for (final (i, d) in rhythm.weekDays.indexed)
        if (d) _dayNames[i],
    ];
    return Semantics(
      label: studied.isEmpty
          ? 'No study days yet this week'
          : 'Studied this week: ${studied.join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final d in rhythm.weekDays)
              Container(
                width: size,
                height: size,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: d ? color : Colors.transparent,
                  border: Border.all(color: d ? color : c.muted, width: 1.2),
                ),
                child: d
                    ? Icon(Icons.check, size: size * 0.7, color: c.card)
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

/// One row at the top of My path: level, progress to the next one, and this week.
/// Nothing is shown when the learner has switched the game layer off, or before the first
/// lesson: a new learner first needs to see where to begin, not numbers at zero.
class GameRow extends StatelessWidget {
  const GameRow({super.key});

  @override
  Widget build(BuildContext context) {
    final game = GameScope.shownOf(context);
    if (game == null || !game.started) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final week = game.rhythm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: AppLook.of(context).round(16),
          side: BorderSide(color: c.line),
        ),
        child: InkWell(
          borderRadius: AppLook.of(context).round(16),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const GameScreen())),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Emblem.own(context, game, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Without XP yet, as after a round of flash cards, only the week counts.
                      if (game.xp > 0) ...[
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Level ${game.level}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            Text(
                              '${game.xp} XP',
                              style: TextStyle(fontSize: 13, color: c.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LevelBar(game: game, height: 6),
                        const SizedBox(height: 8),
                      ],
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          WeekDots(rhythm: week),
                          Text(
                            weekText(game),
                            style: TextStyle(fontSize: 12.5, color: c.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// This week in a few words. States what is done, never what was missed.
String weekText(GameStore game) {
  if (!game.goalChosen) return 'Choose your week';
  final week = game.rhythm;
  return week.keptThisWeek
      ? 'Week kept'
      : '${week.daysThisWeek} of ${week.goal} days this week';
}

/// Shows XP that was just earned outside a set of questions, with the biggest thing it
/// brought: a new level, or the goal for this week.
void showXpEarned(BuildContext context, GameStore game, int xp, int oldLevel) {
  // Taken even when nothing is shown, so that it does not turn up later, out of place.
  final moment = game.takeMoment()?.kind;
  if (!game.on || xp <= 0) return;
  final more = game.level > oldLevel
      ? ' · Level ${game.level} reached'
      : moment == MomentKind.goalReached
      ? ' · You reached your goal for this week'
      : '';
  if (more.isNotEmpty && moment != null) {
    FeedbackScope.read(context)?.play(Moment.values.byName(moment.name));
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('+$xp XP$more'),
        duration: Duration(seconds: more.isEmpty ? 2 : 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// The XP line at the end of a set of questions.
class XpEarnedCard extends StatefulWidget {
  const XpEarnedCard({super.key, required this.xp});

  final int xp;

  @override
  State<XpEarnedCard> createState() => _XpEarnedCardState();
}

class _XpEarnedCardState extends State<XpEarnedCard> {
  GameMoment? _moment;
  List<Reward> _rewards = const [];
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Once per summary: asking again would find nothing.
    if (_asked) return;
    _asked = true;
    final game = GameScope.maybeOf(context);
    if (game == null) return;
    _moment = game.takeMoment();
    final content = ContentScope.of(context);
    _rewards = takeNewRewards(game, content);
    if (game.on && widget.xp > 0) _play();
  }

  /// The biggest moments take as long as their sound, which builds up to one last beat.
  bool get _big =>
      _moment?.kind == MomentKind.levelGained ||
      _moment?.kind == MomentKind.treeFinished;

  /// The sound or vibration of the moment, if the learner switched one on. Its beat falls
  /// where the ring around the emblem closes.
  void _play() {
    final kind = _moment?.kind;
    if (kind == null) return;
    final moves =
        kind != MomentKind.topicPassed && !CelebratedEmblem.isStill(context);
    FeedbackScope.read(context)?.play(
      Moment.values.byName(kind.name),
      hitAt: moves && !_big ? const Duration(milliseconds: 750) : null,
    );
  }

  /// What just happened, in words, or null when the XP line says enough.
  String? _momentText(BuildContext context, GameStore game) {
    final trees = TreesScope.maybeOf(context);
    final tree = trees?.byId(_moment?.tree ?? '');
    return switch (_moment?.kind) {
      MomentKind.treeFinished =>
        'You passed every topic in ${tree?.title ?? 'this subject'}.',
      MomentKind.levelGained => 'You reached level ${game.level}.',
      MomentKind.branchPassed => 'Chapter test passed.',
      MomentKind.topicRooted =>
        '"${tree?.topic(_moment!.topic!)?.title ?? 'A topic'}" is remembered.',
      MomentKind.goalReached => 'You reached your goal for this week.',
      MomentKind.topicPassed || null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final game = GameScope.shownOf(context);
    if (game == null || widget.xp <= 0) return const SizedBox.shrink();
    final moment = _momentText(context, game);
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.gamePanel,
        borderRadius: AppLook.of(context).round(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (moment != null) ...[
                CelebratedEmblem(
                  key: const ValueKey('celebration'),
                  duration: _big
                      ? Duration(milliseconds: Moment.levelGained.hitMs)
                      : CelebratedEmblem.usual,
                  child: Emblem.own(context, game, size: 56),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '+${widget.xp} XP',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: c.gameInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      moment ??
                          '${game.xpOfLevel - game.xpInLevel} XP to level ${game.level + 1}',
                      style: TextStyle(
                        fontSize: moment == null ? 14 : 16,
                        fontWeight: moment == null
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_rewards.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'New for your profile: ${_rewards.map((r) => r.name).join(', ')}',
              style: TextStyle(fontSize: 14, height: 1.4, color: c.ink),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                ),
                child: const Text('Have a look'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
