import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/whole_words.dart';
import 'question.dart';

const _right = Color(0xFF047857);
const _rightTint = Color(0xFFE6F4EF);
const _wrong = Color(0xFFB91C1C);
const _wrongTint = Color(0xFFFCE9E9);

/// Tiles to tap in order. Letters join as they are placed, so the learner sees the word
/// take shape.
class BuildExercise extends StatefulWidget {
  const BuildExercise({
    super.key,
    required this.question,
    required this.color,
    required this.onChecked,
  });

  final Question question;
  final Color color;

  /// Called once, with whether the tiles form the right text.
  final ValueChanged<bool> onChecked;

  @override
  State<BuildExercise> createState() => _BuildExerciseState();
}

class _BuildExerciseState extends State<BuildExercise> {
  final List<int> _placed = [];
  bool _checked = false;

  Question get q => widget.question;

  String get _text => _placed.map((i) => q.tiles[i]).join(q.joiner);

  void _check() {
    setState(() => _checked = true);
    widget.onChecked(_text == q.target);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final right = _checked && _text == q.target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
          decoration: BoxDecoration(
            color: !_checked
                ? c.card
                : right
                ? c.tint(_right, _rightTint)
                : c.tint(_wrong, _wrongTint),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.color, width: 1.5),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Take back the last tile',
                onPressed: _checked || _placed.isEmpty
                    ? null
                    : () => setState(_placed.removeLast),
                icon: const Icon(Icons.undo),
              ),
              Expanded(
                child: Semantics(
                  label: _placed.isEmpty ? 'Your answer, still empty' : null,
                  child: _placed.isEmpty
                      ? const SizedBox(height: 54)
                      : WholeWords.arabic(_text, fontSize: 32, height: 1.7),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          textDirection: TextDirection.rtl,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (i, tile) in q.tiles.indexed)
              _Tile(
                key: ValueKey('tile-$i'),
                enabled: !_checked && !_placed.contains(i),
                color: widget.color,
                onTap: () => setState(() => _placed.add(i)),
                child: WholeWords.arabic(
                  tile,
                  fontSize: 26,
                  height: 1.6,
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
        if (!_checked) _CheckButton(widget.color, _placed.isEmpty, _check),
      ],
    );
  }
}

/// Arabic items on the right, what they mean or how they sound on the left. Tapping one of
/// each pairs them; tapping a paired item takes the pair apart.
class MatchExercise extends StatefulWidget {
  const MatchExercise({
    super.key,
    required this.question,
    required this.color,
    required this.onChecked,
  });

  final Question question;
  final Color color;

  /// Called once, with whether every pair is right.
  final ValueChanged<bool> onChecked;

  @override
  State<MatchExercise> createState() => _MatchExerciseState();
}

class _MatchExerciseState extends State<MatchExercise> {
  late final List<int> _arabicOrder = _order(1);
  late final List<int> _otherOrder = _order(2);

  /// Pair index of the Arabic item to pair index of the other item.
  final Map<int, int> _links = {};
  int? _arabicPick;
  int? _otherPick;
  bool _checked = false;

  List<(String, String)> get pairs => widget.question.pairs;

  List<int> _order(int salt) =>
      [for (var i = 0; i < widget.question.pairs.length; i++) i]
        ..shuffle(Random(widget.question.seed + salt));

  bool _fits(int a, int b) => pairs[a].$2 == pairs[b].$2;

  void _tap({int? arabic, int? other}) {
    setState(() {
      if (arabic != null) {
        if (_links.remove(arabic) != null) return;
        _arabicPick = _arabicPick == arabic ? null : arabic;
      }
      if (other != null) {
        final was = _links.length;
        _links.removeWhere((_, v) => v == other);
        if (_links.length != was) return;
        _otherPick = _otherPick == other ? null : other;
      }
      if (_arabicPick != null && _otherPick != null) {
        _links[_arabicPick!] = _otherPick!;
        _arabicPick = _otherPick = null;
      }
    });
  }

  void _check() {
    setState(() => _checked = true);
    widget.onChecked(_links.entries.every((e) => _fits(e.key, e.value)));
  }

  /// The number both halves of a pair carry, so colour is not the only sign.
  int? _number(int arabic) {
    final i = _links.keys.toList().indexOf(arabic);
    return i < 0 ? null : i + 1;
  }

  Widget _item({
    required Key key,
    required int? number,
    required bool picked,
    required bool? right,
    required VoidCallback onTap,
    required Widget child,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: _Tile(
      key: key,
      enabled: !_checked,
      picked: picked || number != null,
      number: number,
      right: right,
      color: widget.color,
      onTap: onTap,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final o in _otherOrder)
                    Builder(
                      builder: (context) {
                        final a = _links.entries
                            .where((e) => e.value == o)
                            .map((e) => e.key)
                            .firstOrNull;
                        return _item(
                          key: ValueKey('other-$o'),
                          number: a == null ? null : _number(a),
                          picked: _otherPick == o,
                          right: _checked && a != null ? _fits(a, o) : null,
                          onTap: () => _tap(other: o),
                          child: WholeWords(
                            pairs[o].$2,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: c.ink),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final a in _arabicOrder)
                    _item(
                      key: ValueKey('arabic-$a'),
                      number: _number(a),
                      picked: _arabicPick == a,
                      right: _checked ? _fits(a, _links[a]!) : null,
                      onTap: () => _tap(arabic: a),
                      child: WholeWords.arabic(
                        pairs[a].$1,
                        fontSize: 24,
                        height: 1.5,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (!_checked)
          _CheckButton(widget.color, _links.length < pairs.length, _check),
        if (_checked && _links.entries.any((e) => !_fits(e.key, e.value)))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'What belongs together',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
          ),
        // The pairs that were wrong, put right.
        if (_checked)
          for (final e in _links.entries)
            if (!_fits(e.key, e.value))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WholeWords.arabic(
                      pairs[e.key].$1,
                      fontSize: 24,
                      height: 1.6,
                    ),
                    Text(
                      pairs[e.key].$2,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 15, color: c.ink),
                    ),
                  ],
                ),
              ),
      ],
    );
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton(this.color, this.waiting, this.onPressed);

  final Color color;
  final bool waiting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
      ),
      onPressed: waiting ? null : onPressed,
      child: const Text('Check'),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.enabled,
    required this.color,
    required this.onTap,
    required this.child,
    this.picked = false,
    this.number,
    this.right,
  });

  final bool enabled;
  final bool picked;
  final int? number;

  /// After checking: whether the pair this belongs to is right.
  final bool? right;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final border = switch (right) {
      true => c.readable(_right, _rightTint),
      false => c.readable(_wrong, _wrongTint),
      null => picked ? c.readable(color) : c.line,
    };
    return Semantics(
      button: true,
      enabled: enabled,
      selected: picked,
      hint: number == null ? null : 'pair $number',
      child: Opacity(
        opacity: enabled || right != null || picked ? 1 : 0.35,
        child: Material(
          color: switch (right) {
            true => c.tint(_right, _rightTint),
            false => c.tint(_wrong, _wrongTint),
            null => picked ? color.withValues(alpha: 0.08) : c.card,
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: border, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52, minWidth: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (number != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: border,
                          ),
                        ),
                      ),
                    if (right != null)
                      Icon(
                        right! ? Icons.check : Icons.close,
                        size: 18,
                        color: border,
                      ),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
