import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../game/game_store.dart';
import 'people.dart';
import 'people_store.dart';

/// Shows what someone did and asks for the name, for each person of a circle. A name
/// that was missed comes back at the end; one named at the first try is ticked as known.
class PeopleQuizScreen extends StatefulWidget {
  const PeopleQuizScreen({super.key, required this.circle, this.random});

  final PeopleCircle circle;

  /// Fixes the order in tests.
  final Random? random;

  @override
  State<PeopleQuizScreen> createState() => _PeopleQuizScreenState();
}

class _PeopleQuizScreenState extends State<PeopleQuizScreen> {
  late final Random _random = widget.random ?? Random();
  late final List<String> _queue = [...widget.circle.people]..shuffle(_random);
  late List<String> _options = _optionsFor(_queue.first);
  final Set<String> _missed = {};
  String? _picked;

  List<String> _optionsFor(String id) {
    final others = [...widget.circle.people]
      ..remove(id)
      ..shuffle(_random);
    return [id, ...others.take(3)]..shuffle(_random);
  }

  void _pick(String id) {
    final right = _queue.first;
    setState(() => _picked = id);
    if (id != right) {
      _missed.add(right);
    } else if (!_missed.contains(right)) {
      unawaited(PeopleScope.maybeOf(context)?.setKnown(right, true));
    }
  }

  void _next() {
    setState(() {
      final id = _queue.removeAt(0);
      if (_picked != id) _queue.add(id);
      _picked = null;
      if (_queue.isNotEmpty) _options = _optionsFor(_queue.first);
    });
    // A finished round is a day of study. XP for people comes from the daily review.
    if (_queue.isEmpty) {
      unawaited(GameScope.maybeOf(context)?.awardOnce('peoplequiz', xp: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ContentScope.of(context).people;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.canvas,
        title: const OneLine('Who is this?'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: _queue.isEmpty ? _result(colors) : _question(index, colors),
      ),
    );
  }

  List<Widget> _question(PeopleIndex index, AppColors colors) {
    final right = index.byId[_queue.first]!;
    final picked = _picked;
    return [
      Text(
        widget.circle.title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: colors.muted,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        right.role,
        style: TextStyle(
          fontSize: 19,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: colors.ink,
        ),
      ),
      if (right.dates case final dates?)
        Text(dates, style: TextStyle(fontSize: 14, color: colors.muted)),
      const SizedBox(height: 16),
      for (final id in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              minimumSize: const Size.fromHeight(52),
              foregroundColor: colors.ink,
              disabledForegroundColor: colors.ink,
            ),
            onPressed: picked == null ? () => _pick(id) : null,
            icon: Icon(
              picked == null
                  ? Icons.circle_outlined
                  : id == right.id
                  ? Icons.check_circle
                  : id == picked
                  ? Icons.cancel_outlined
                  : Icons.circle_outlined,
              size: 20,
              semanticLabel: picked == null
                  ? null
                  : id == right.id
                  ? 'Right answer'
                  : id == picked
                  ? 'Your answer'
                  : null,
            ),
            label: Text(index.byId[id]!.name),
          ),
        ),
      if (picked != null) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            picked == right.id
                ? 'Yes, this is ${right.name}. ${right.why}'
                : 'This is ${right.name}. ${right.why} '
                      'You will be asked again.',
            style: TextStyle(fontSize: 15, height: 1.5, color: colors.ink),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _next, child: const Text('Next')),
      ],
    ];
  }

  List<Widget> _result(AppColors colors) {
    final total = widget.circle.people.length;
    return [
      Text(
        'You named ${total - _missed.length} of $total at the first try.',
        style: TextStyle(
          fontSize: 19,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: colors.ink,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        _missed.isEmpty
            ? 'Try again in a few days: names stay when you call them up again later.'
            : 'The others came back until you had them. Try again tomorrow: names '
                  'stay when you call them up again later.',
        style: TextStyle(fontSize: 15, height: 1.5, color: colors.muted),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Done'),
      ),
    ];
  }
}
