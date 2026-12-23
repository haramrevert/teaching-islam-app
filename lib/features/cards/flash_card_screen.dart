import 'package:material_ui/material_ui.dart';

import '../../screens/word_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../game/game_store.dart';
import 'card_views.dart';
import 'deck_screen.dart';
import 'flash.dart';
import 'flash_pile.dart';

const _accent = Color(0xFF7E22CE);
const _tint = Color(0xFFF3E8FD);

/// A sitting with the learner's flash cards: every card that is due, and those not known
/// yet once more at the end.
class FlashCardScreen extends StatefulWidget {
  const FlashCardScreen({super.key, required this.cards});

  final List<Flash> cards;

  @override
  State<FlashCardScreen> createState() => _FlashCardScreenState();
}

class _FlashCardScreenState extends State<FlashCardScreen> {
  late final List<Flash> _queue = [...widget.cards];

  /// Which words are asked from meaning to Arabic; fixed when the sitting starts.
  Set<String>? _reversed;
  int _at = 0;
  int _knew = 0;
  bool _turned = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pile = FlashPileScope.maybeOf(context);
    _reversed ??= {
      for (final t in widget.cards)
        if (pile?.turned(t) ?? false) t.id,
    };
  }

  Future<void> _judge(bool knew) async {
    final flash = _queue[_at];
    final first = _at < widget.cards.length;
    final pile = FlashPileScope.maybeOf(context);
    final game = GameScope.maybeOf(context);
    setState(() {
      if (first && knew) _knew++;
      if (first && !knew) _queue.add(flash);
      _at++;
      _turned = false;
    });
    if (first) await pile?.record(flash, knew: knew);
    // Learners judge themselves here, so it is a day of study but gives no XP.
    await game?.awardOnce('flashcards', xp: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final done = _at >= _queue.length;
    final style = FilledButton.styleFrom(
      backgroundColor: _accent,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 52),
    );
    return Scaffold(
      backgroundColor: c.tint(_accent, _tint),
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        leading: const CloseButton(),
        title: OneLine(
          done ? 'Flash cards' : 'Flash cards · ${_at + 1} of ${_queue.length}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: _queue.isEmpty ? 1 : _at / _queue.length,
            minHeight: 6,
            color: Colors.white,
            backgroundColor: Colors.white24,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: ValueKey(_at),
                padding: const EdgeInsets.all(16),
                children: [
                  if (done)
                    CardPaper(
                      label: 'Done for now',
                      children: [
                        Text(
                          'You knew $_knew of ${widget.cards.length}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Every card comes back on a later day: sooner when you did '
                          'not know it, later each time you did.',
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: c.body,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    FlashFace(
                      flash: _queue[_at],
                      turned: _turned,
                      reversed: _reversed!.contains(_queue[_at].id),
                    ),
                    if (_queue[_at] case WordFlash(:final term) when _turned)
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WordScreen(termId: term.id),
                          ),
                        ),
                        child: const Text('More about this word'),
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: done
                  ? SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: style,
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Done'),
                      ),
                    )
                  : _turned
                  ? JudgeButtons(style: style, onJudged: _judge)
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: style,
                        onPressed: () => setState(() => _turned = true),
                        child: OneLine(
                          turnLabel(
                            _queue[_at],
                            reversed: _reversed!.contains(_queue[_at].id),
                          ),
                          alignment: Alignment.center,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The flash cards on My path. Hidden until a finished lesson has brought words.
class FlashCardsEntry extends StatelessWidget {
  const FlashCardsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final pile = FlashPileScope.maybeOf(context);
    if (pile == null || pile.store.total == 0) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final due = pile.due();
    final ink = c.readable(_accent, _tint);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: due.isEmpty ? c.tint(_accent, _tint) : c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.tint(_accent, const Color(0xFFE9D5FF))),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: due.isEmpty
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FlashCardScreen(cards: due),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.style_outlined, color: ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        due.isEmpty
                            ? 'Flash cards: all done for now'
                            : 'Flash cards: ${due.length} '
                                  '${due.length == 1 ? 'card' : 'cards'}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        due.isEmpty
                            ? 'Cards come back here when they are due.'
                            : 'Words and views from the lessons you finished',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ],
                  ),
                ),
                if (due.isNotEmpty) Icon(Icons.arrow_forward, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
