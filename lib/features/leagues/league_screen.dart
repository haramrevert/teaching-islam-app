import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../game/game_store.dart';
import '../game/game_widgets.dart';
import 'league.dart';
import 'league_panel.dart';
import 'league_store.dart';

/// The learner's league, their own earlier weeks, and, if they want, other learners.
class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});

  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

const _listLater = 'No connection. The list appears when there is internet.';

class _LeagueScreenState extends State<LeagueScreen> {
  bool _started = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final game = GameScope.maybeOf(context);
    if (_started || game == null) return;
    _started = true;
    unawaited(leagueStore.sync(game));
  }

  /// Runs [work] with the buttons off, then says what went wrong, if anything. [later] is
  /// what to say when it holds on this phone but the server does not know yet.
  Future<void> _run(
    Future<LeagueResult> Function() work, {
    String later = _listLater,
  }) async {
    setState(() => _busy = true);
    final result = await work();
    if (!mounted) return;
    setState(() => _busy = false);
    final problem = switch (result) {
      LeagueResult.done => null,
      LeagueResult.later => later,
      LeagueResult.noConnection => 'No connection, so nothing has changed. Try again when there is internet.',
      LeagueResult.unknownCode => 'There is no group with this code.',
      LeagueResult.full => 'That did not work: a group holds 30 people, and you can be in 5 groups.',
      LeagueResult.failed => 'That did not work. Try again later.',
    };
    if (problem == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(problem)));
  }

  Future<void> _enterCode(GameStore game) async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _CodeDialog(),
    );
    if (code != null && code.trim().isNotEmpty) {
      await _run(() => leagueStore.joinGroup(code, game));
    }
  }

  Future<void> _leaveGroup(String code, GameStore game) async {
    if (!await _confirm(
      'Leave this group?',
      'You can come back with the same code while others are still in it.',
      'Leave group',
    )) {
      return;
    }
    await _run(() => leagueStore.leaveGroup(code, game));
  }

  Future<void> _leaveAll() async {
    if (!await _confirm(
      'Leave and delete?',
      'You leave the league and all your groups, and your name and points are '
          'deleted from the server. Your XP and progress on this phone stay.',
      'Leave and delete',
    )) {
      return;
    }
    await _run(
      leagueStore.leaveAll,
      later:
          'You have left. Your data is deleted from the server as soon as the app '
          'reaches it.',
    );
  }

  Future<bool> _confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final game = GameScope.maybeOf(context)!;
    final c = AppColors.of(context);
    final note = TextStyle(fontSize: 14, height: 1.45, color: c.muted);
    return Scaffold(
      appBar: AppBar(title: const Text('Leagues')),
      body: ListenableBuilder(
        listenable: leagueStore,
        builder: (context, _) {
          final store = leagueStore;
          final weeks = LeagueWeeks(game, store.now);
          final standings = store.standings;
          // The server may know a better earlier week, from before "Start over".
          final league = standings?.league ?? weeks.league;
          VoidCallback? press(Future<void> Function() action) =>
              _busy ? null : () => unawaited(action());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              LeagueCard(
                children: [
                  LeagueSteps(league: league),
                  const SizedBox(height: 10),
                  Text(nextLeagueText(weeks, league), style: note),
                ],
              ),
              LeagueCard(
                title: 'You and your earlier weeks',
                children: [_OwnWeeks(weeks: weeks)],
              ),
              if (store.online) ...[
                if (store.open)
                  LeagueCard(
                    title: '${league.title} league this week',
                    children: [
                      if (standings == null || standings.board.isEmpty)
                        Text(
                          store.offline ? _listLater : 'Fetching the list.',
                          style: note,
                        )
                      else ...[
                        if (standings.board.length == 1)
                          Text(
                            'Nobody else has joined yet this week. Until then, your '
                            'earlier weeks are the ones to beat.',
                            style: note,
                          )
                        else if (standings.wide)
                          Text(
                            'Few learners are in your league this week, so the other '
                            'leagues are listed too.',
                            style: note,
                          ),
                        const SizedBox(height: 8),
                        _Board(
                          key: const ValueKey('league'),
                          rows: standings.board,
                          showLeague: standings.wide,
                        ),
                      ],
                    ],
                  ),
                for (final code in store.groups)
                  LeagueCard(
                    title: 'Private group',
                    children: [
                      _Code(code: code),
                      const SizedBox(height: 8),
                      Text(
                        'Give the code to people you know. They appear here once '
                        'they open the app this week.',
                        style: note,
                      ),
                      const SizedBox(height: 8),
                      if (standings?.groups[code] case final rows?)
                        _Board(key: ValueKey(code), rows: rows)
                      else
                        Text(
                          store.offline ? _listLater : 'Fetching the list.',
                          style: note,
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: press(() => _leaveGroup(code, game)),
                          child: const Text('Leave group'),
                        ),
                      ),
                    ],
                  ),
                if (store.joined)
                  LeagueCard(
                    title: 'Your name in the lists',
                    children: [
                      Text(
                        '${store.name}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: press(
                          () => _run(
                            () => store.rename(game),
                            later:
                                'No connection. Others see your new name when there '
                                'is internet.',
                          ),
                        ),
                        child: const Text('Another name'),
                      ),
                    ],
                  ),
                LeagueCard(
                  title: 'Compare with others',
                  children: [
                    Text(
                      store.joined
                          ? 'Others see your made-up name and your points of this '
                                'week. Data older than five weeks is deleted by itself.'
                          : 'Only if you want to. Others see a made-up name, such as '
                                '"${store.name}", your league and your points of this '
                                'week. With them your phone sends a random number, so '
                                'that the list recognises it. It never sends what you '
                                'study, which tradition or school you chose, or who you '
                                'are. Data older than five weeks is deleted by itself.',
                      style: note,
                    ),
                    const SizedBox(height: 12),
                    if (!store.open)
                      FilledButton(
                        onPressed: press(
                          () => _run(() => store.joinLeague(game)),
                        ),
                        child: const Text('Join the league'),
                      ),
                    OutlinedButton(
                      onPressed: press(
                        () => _run(() => store.createGroup(game)),
                      ),
                      child: const Text('Start a private group'),
                    ),
                    OutlinedButton(
                      onPressed: press(() => _enterCode(game)),
                      child: const Text('Join a group with a code'),
                    ),
                    if (store.open && store.groups.isNotEmpty)
                      TextButton(
                        onPressed: press(
                          () => _run(
                            () => store.leaveLeague(game),
                            later:
                                'You have left. Your name disappears from the league '
                                'when there is internet.',
                          ),
                        ),
                        child: const Text('Leave the league, keep my groups'),
                      ),
                    if (store.joined)
                      TextButton(
                        onPressed: press(_leaveAll),
                        child: const Text('Leave and delete my data'),
                      ),
                  ],
                ),
              ],
              LeagueCard(
                title: 'How leagues work',
                children: [
                  Text(
                    'Points come only from remembering something on a later day, so your '
                    'daily review is what counts. At most $weekCap count in a week.\n\n'
                    'Your league follows your best week of the last four. A quiet week '
                    'or a holiday changes nothing. After a longer break you start '
                    'among people with a similar pace, and the way up is the same.\n\n'
                    'There is nothing to win: no XP, no title. Your weekly goal, your '
                    'level and your lessons do not depend on it.',
                    style: note,
                  ),
                  const SizedBox(height: 10),
                  for (final l in League.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        l.from == 0
                            ? '${l.title}: everyone starts here'
                            : '${l.title}: a week of ${l.from} points',
                        style: TextStyle(fontSize: 14, color: c.ink),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// This week and the five before it. Works without internet and without other people.
class _OwnWeeks extends StatelessWidget {
  const _OwnWeeks({required this.weeks});

  final LeagueWeeks weeks;

  static const _shown = 6;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final points = [for (var i = 0; i < _shown; i++) weeks.points(i)];
    final most = points.reduce(max);
    final best = points.skip(1).reduce(max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, p) in points.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          switch (i) {
                            0 => 'This week',
                            1 => 'Last week',
                            _ => '$i weeks ago',
                          },
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: i == 0
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: c.ink,
                          ),
                        ),
                      ),
                      Text(
                        '$p',
                        style: TextStyle(fontSize: 14, color: c.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: most == 0 ? 0 : p / most,
                        minHeight: 6,
                        color: i == 0 ? c.gameInk : c.muted,
                        backgroundColor: c.subtle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (most > 0)
          Text(
            points.first > best
                ? 'This is your best week of the last six.'
                : 'Your best recent week: $best points.',
            style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
          ),
      ],
    );
  }
}

/// A list of learners. First only the learner's own neighbourhood: that is what motivates,
/// also far from the top. The rest is one tap away.
class _Board extends StatefulWidget {
  const _Board({super.key, required this.rows, this.showLeague = false});

  final List<Standing> rows;
  final bool showLeague;

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  static const _around = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final me = max(0, rows.indexWhere((r) => r.you));
    final shown = _all
        ? rows
        : rows.sublist(
            max(0, me - _around),
            min(rows.length, me + _around + 1),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in shown) _Row(row: row, showLeague: widget.showLeague),
        if (shown.length < rows.length)
          TextButton(
            onPressed: () => setState(() => _all = true),
            child: Text('Show all ${rows.length}'),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.showLeague});

  final Standing row;
  final bool showLeague;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = row.you ? c.gameInk : c.ink;
    final weight = row.you ? FontWeight.w700 : FontWeight.w400;
    final league = showLeague ? row.league : null;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: row.you ? c.gamePanel : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Text(
                '${row.place}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: weight,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${row.name}${row.you ? ' (you)' : ''}'
                '${league == null ? '' : ' · ${league.title}'}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: weight,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${row.points}',
              semanticsLabel: '${row.points} points',
              style: TextStyle(fontSize: 14, fontWeight: weight, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// A group's code, in two halves so that it is easier to read out.
class _Code extends StatelessWidget {
  const _Code({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SelectableText(
          '${code.substring(0, 4)}-${code.substring(4)}',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: AppColors.of(context).ink,
          ),
        ),
      ),
      IconButton(
        tooltip: 'Copy the code',
        icon: const Icon(Icons.copy),
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Copied')));
        },
      ),
    ],
  );
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Join a group'),
    scrollable: true,
    content: TextField(
      controller: _code,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: 12,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(
        labelText: 'Code',
        helperText: 'Eight letters and digits',
        counterText: '',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _code.text),
        child: const Text('Join'),
      ),
    ],
  );
}
