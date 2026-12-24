import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../cards/flash_card_screen.dart';
import '../cards/flash_pile.dart';
import '../game/game_store.dart';
import '../memorize/memorize_screen.dart';
import '../memorize/memorize_store.dart';
import '../review/review_store.dart';
import '../review/review_widgets.dart';
import '../source_skills/source_skills_screen.dart';
import 'today.dart';

/// The one place on My path for everything that comes back: questions, flash cards and
/// verses. It is first offered the day after the first lesson, when there is something to
/// recall, or as soon as something is due.
class TodayEntry extends StatefulWidget {
  const TodayEntry({super.key});

  @override
  State<TodayEntry> createState() => _TodayEntryState();
}

class _TodayEntryState extends State<TodayEntry> {
  /// Looks again when the learner comes back to the app, because it may be another day.
  late final AppLifecycleListener _resumed = AppLifecycleListener(
    onResume: () => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _resumed;
  }

  @override
  void dispose() {
    _resumed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final work = TodayWork.of(context);
    final memorize = MemorizeScope.of(context);
    // Something was learned on an earlier day and will come back. A quiz about people also
    // counts as a day of study, but brings nothing back.
    final before =
        (GameScope.maybeOf(context)?.studiedBefore ?? false) &&
        ((ReviewScope.maybeOf(context)?.total ?? 0) > 0 ||
            (FlashPileScope.maybeOf(context)?.store.total ?? 0) > 0);
    if (work.isEmpty && !before && !memorize.started) {
      return const SizedBox.shrink();
    }
    final parts = _parts(context, work);
    return TodayBox(
      work: work,
      memorizing: memorize.started ? memorizeStatus(memorize) : null,
      onStart: () => unawaited(startToday(context, work)),
      // One part of a sitting is no choice when it is all there is.
      onPick: parts.isEmpty || !work.isEmpty && parts.length == 1
          ? null
          : () => unawaited(
              parts.length == 1 ? parts.single.open() : _pick(context, parts),
            ),
      pickLabel: parts.length == 1
          ? parts.single.title
          : work.isEmpty
          ? 'Practise something'
          : 'Only one part',
      onMemorize: () => unawaited(openMemorize(context)),
    );
  }
}

/// Draws the box. What it shows comes in and taps go out, so that a look can place or draw
/// it differently.
class TodayBox extends StatelessWidget {
  const TodayBox({
    super.key,
    required this.work,
    required this.onStart,
    required this.onMemorize,
    this.memorizing,
    this.onPick,
    this.pickLabel = '',
  });

  final TodayWork work;

  /// How memorizing stands, or null for a learner who does not memorize.
  final String? memorizing;
  final VoidCallback onStart;
  final VoidCallback onMemorize;

  /// Opens the choice of one part; null when there is nothing to choose from.
  final VoidCallback? onPick;
  final String pickLabel;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final small = TextStyle(fontSize: 14, height: 1.4, color: c.muted);
    final minutes = work.minutes;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: AppLook.of(context).round(16),
        border: Border.all(color: c.accentBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Text(
                'Today',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: Text(
                work.isEmpty
                    ? 'All done for now. What you learned comes back here when it is due.'
                    : '${work.contents}. About '
                          '${minutes <= 1 ? 'a minute' : '$minutes minutes'}.'
                          '${work.moreWaits ? ' More is waiting, but this is enough for one sitting.' : ''}',
                style: small,
              ),
            ),
            if (!work.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onStart,
                  child: const Text('Start'),
                ),
              ),
            if (onPick != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(onPressed: onPick, child: Text(pickLabel)),
                ),
              )
            else
              const SizedBox(height: 14),
            if (memorizing != null) ...[
              Divider(height: 1, color: c.line),
              // A line of its own for screen readers. Without it the whole box is one button
              // when nothing is due.
              Semantics(
                container: true,
                child: ListTile(
                  leading: Icon(
                    Icons.auto_stories_outlined,
                    color: c.accentInk,
                  ),
                  title: Text(
                    'Memorize the Quran',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  subtitle: Text(memorizing!, style: small),
                  trailing: Icon(Icons.chevron_right, color: c.muted),
                  onTap: onMemorize,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One thing to do on its own.
class _Part {
  const _Part(this.icon, this.title, this.open);

  final IconData icon;
  final String title;
  final Future<void> Function() open;
}

/// How many questions the shortest choice asks. A long review is easier to start small.
const _few = 5;

List<_Part> _parts(BuildContext context, TodayWork work) {
  final questions = work.questions.length;
  return [
    if (questions > _few)
      _Part(
        Icons.bolt_outlined,
        'Just $_few questions',
        () => openReview(context, atMost: _few),
      ),
    if (questions > 0)
      _Part(
        Icons.replay,
        count(questions, 'question'),
        () => openReview(context, atMost: maxQuestions),
      ),
    if (work.cards.isNotEmpty)
      _Part(
        Icons.style_outlined,
        count(work.cards.length, 'flash card'),
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FlashCardScreen(cards: work.cards),
          ),
        ),
      ),
    if (hasSourceSkills(context))
      _Part(
        Icons.travel_explore,
        'Work with sources',
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SourceSkillsScreen()),
        ),
      ),
  ];
}

Future<void> _pick(BuildContext context, List<_Part> parts) async {
  final part = await showModalBottomSheet<_Part>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) {
      final c = AppColors.of(sheet);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in parts)
                ListTile(
                  leading: Icon(p.icon, color: c.accentInk),
                  title: Text(
                    p.title,
                    style: TextStyle(fontSize: 16, color: c.ink),
                  ),
                  onTap: () => Navigator.of(sheet).pop(p),
                ),
            ],
          ),
        ),
      );
    },
  );
  await part?.open();
}
