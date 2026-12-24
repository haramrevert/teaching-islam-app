import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../game/game_store.dart';
import '../game/game_widgets.dart';
import 'league.dart';
import 'league_screen.dart';
import 'league_store.dart';

/// A framed part of a page, with an optional title.
class LeagueCard extends StatelessWidget {
  const LeagueCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }
}

/// The league in short, on "Your progress". Opens the league page. Nothing is shown while
/// leagues are not offered; see [LeagueStore.offered].
class LeaguePanel extends StatefulWidget {
  const LeaguePanel({super.key});

  @override
  State<LeaguePanel> createState() => _LeaguePanelState();
}

class _LeaguePanelState extends State<LeaguePanel> {
  @override
  void initState() {
    super.initState();
    unawaited(leagueStore.load());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: leagueStore,
    builder: (context, _) {
      final game = GameScope.maybeOf(context);
      if (game == null || !leagueStore.offered) return const SizedBox.shrink();
      final c = AppColors.of(context);
      final weeks = LeagueWeeks(game, leagueStore.now);
      return LeagueCard(
        title: 'Your league',
        children: [
          LeagueSteps(league: weeks.league),
          const SizedBox(height: 10),
          Text(
            nextLeagueText(weeks, weeks.league),
            style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LeagueScreen()),
            ),
            child: const Text('Open leagues'),
          ),
        ],
      );
    },
  );
}

/// What this week leads to, below the name of the [shown] league. Says what is ahead, never
/// what is about to be lost.
String nextLeagueText(LeagueWeeks weeks, League shown) {
  final points = '${weeks.points()} points this week.';
  // The server knows better weeks than this phone, so the phone cannot say what follows.
  if (shown.index > weeks.league.index) return points;
  if (weeks.toStay > 0) {
    return '$points With ${weeks.toStay} more you are in the ${shown.title} league '
        'next week too.';
  }
  final next = weeks.nextWeek.next;
  if (weeks.nextWeek.index > weeks.league.index) {
    return '$points From Monday you are in the ${weeks.nextWeek.title} league.';
  }
  if (next == null) return '$points You are in the highest league.';
  return '$points With ${weeks.toNext} more you are in the ${next.title} league '
      'from Monday.';
}

/// The name of the league and how far up it is.
class LeagueSteps extends StatelessWidget {
  const LeagueSteps({super.key, required this.league});

  final League league;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = c.gameInk;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${league.title} league',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'League ${league.index + 1} of ${League.values.length}',
            child: Row(
              children: [
                for (final l in League.values)
                  Expanded(
                    child: Container(
                      height: 8,
                      margin: EdgeInsets.only(
                        right: l == League.values.last ? 0 : 4,
                      ),
                      decoration: BoxDecoration(
                        color: l.index <= league.index ? color : c.subtle,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: l.index <= league.index ? color : c.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
