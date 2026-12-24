import 'package:material_ui/material_ui.dart';

import '../game/game_widgets.dart';
import '../voice/voice_practice.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../reading/reading_prefs.dart';
import 'memorize_plan.dart';
import 'memorize_store.dart';

const memorizeColor = Color(0xFF047857);
const memorizeTint = Color(0xFFE6F4EF);

/// The Quran in the spelling of printed copies.
class QuranText extends StatelessWidget {
  const QuranText(this.text, {super.key, this.fontSize = 26});

  final String text;
  final double fontSize;

  static const locale = Locale('ar');

  static TextStyle style(BuildContext context, double fontSize) => TextStyle(
    fontFamily: 'AmiriQuran',
    fontFamilyFallback: const ['NotoNaskhArabic'],
    fontSize: arabicSize(context, fontSize),
    height: 2,
    color: AppColors.of(context).ink,
  );

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(text: text, locale: locale),
    locale: locale,
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.right,
    style: style(context, fontSize),
  );
}

TextStyle spokenStyle(BuildContext context) => TextStyle(
  fontSize: 16,
  height: 1.5,
  fontStyle: FontStyle.italic,
  color: AppColors.of(context).body,
);

TextStyle englishStyle(BuildContext context) =>
    TextStyle(fontSize: 15, height: 1.5, color: AppColors.of(context).ink);

/// A verse, or part of one: Arabic, how it sounds, and English, each on its own line.
/// Words for which [shown] is false are covered until they are tapped.
class PassageView extends StatefulWidget {
  const PassageView({
    super.key,
    required this.passage,
    this.shown,
    this.fontSize = 28,
  });

  final Passage passage;
  final bool Function(int index)? shown;
  final double fontSize;

  @override
  State<PassageView> createState() => _PassageViewState();
}

class _PassageViewState extends State<PassageView> {
  final Set<int> _peeked = {};

  @override
  Widget build(BuildContext context) {
    final store = MemorizeScope.of(context);
    final p = widget.passage;
    final words = p.verse.words.sublist(p.from, p.to);
    final spoken = p.verse.spoken.sublist(p.from, p.to);
    final shown = widget.shown;

    final Widget arabic;
    Widget sound;
    if (shown == null) {
      arabic = QuranText(words.join(' '), fontSize: widget.fontSize);
      sound = Text(spoken.join(' '), style: spokenStyle(context));
    } else {
      Widget cover(int i, Widget child, double y) =>
          shown(i) || _peeked.contains(i)
          ? child
          : _Cover(
              label: 'Covered word ${i + 1} of ${words.length}. Tap to see it.',
              y: y,
              onTap: () => setState(() => _peeked.add(i)),
              child: child,
            );
      arabic = Wrap(
        textDirection: TextDirection.rtl,
        spacing: 8,
        children: [
          for (final (i, w) in words.indexed)
            cover(i, QuranText(w, fontSize: widget.fontSize), 0.4),
        ],
      );
      sound = Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final (i, w) in spoken.indexed)
            cover(i, Text(w, style: spokenStyle(context)), 0),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        arabic,
        if (store.showTransliteration) ...[const SizedBox(height: 12), sound],
        if (store.showEnglish) ...[
          const SizedBox(height: 8),
          if (!p.isWhole)
            Text(
              'English of the whole verse:',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          Text(p.verse.english, style: englishStyle(context)),
        ],
      ],
    );
  }
}

/// Strong enough to count the covered words, in light and in dark mode.
Color coverColor(AppColors c) =>
    Color.alphaBlend(c.readable(memorizeColor).withValues(alpha: 0.55), c.card);

/// Hides a word but keeps its place and width.
class _Cover extends StatelessWidget {
  const _Cover({
    required this.label,
    required this.y,
    required this.onTap,
    required this.child,
  });

  final String label;

  /// Where the bar sits: 0 in the middle, 1 at the bottom.
  final double y;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: child,
          ),
          Positioned.fill(
            child: Align(
              alignment: Alignment(0, y),
              child: Container(
                height: 20,
                decoration: BoxDecoration(
                  color: coverColor(AppColors.of(context)),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A white card around a verse.
class VerseCard extends StatelessWidget {
  const VerseCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    decoration: BoxDecoration(
      color: AppColors.of(context).card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.of(context).line),
    ),
    child: child,
  );
}

/// The app bar of a session: what it is, where one is, and a progress line.
AppBar sessionBar({
  required String title,
  required String subtitle,
  required double value,
}) => AppBar(
  backgroundColor: memorizeColor,
  foregroundColor: Colors.white,
  title: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OneLine(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      ),
      OneLine(subtitle, style: const TextStyle(fontSize: 12.5)),
    ],
  ),
  bottom: PreferredSize(
    preferredSize: const Size.fromHeight(4),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 4,
      color: Colors.white,
      backgroundColor: Colors.white24,
    ),
  ),
);

/// The main button of a memorizing screen.
class BigButton extends StatelessWidget {
  const BigButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.quiet = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return quiet
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: c.readable(memorizeColor),
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: onPressed,
            child: Text(label, textAlign: TextAlign.center),
          )
        : FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: memorizeColor,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: onPressed,
            child: Text(label, textAlign: TextAlign.center),
          );
  }
}

/// The end of a session.
/// Offers to record a recital from memory, to listen to it while comparing. Give it a new
/// [Key] for each recital, so that the recording is deleted when the learner goes on.
class RecitalRecorder extends StatelessWidget {
  const RecitalRecorder({super.key, required this.hidden});

  /// Whether the verses are still covered.
  final bool hidden;

  @override
  Widget build(BuildContext context) => MemorizeScope.of(context).offerRecording
      ? VoicePractice(mayRecord: hidden, longest: const Duration(minutes: 5))
      : const SizedBox.shrink();
}

class SessionEnd extends StatelessWidget {
  const SessionEnd({
    super.key,
    required this.title,
    required this.text,
    this.xp = 0,
    this.oldLevel = 0,
  });

  final String title;
  final String text;

  /// XP earned in the session, and the level it started at.
  final int xp;
  final int oldLevel;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Icon(
        Icons.check_circle,
        size: 56,
        color: AppColors.of(context).readable(memorizeColor),
      ),
      const SizedBox(height: 12),
      Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.of(context).ink,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 15,
          height: 1.5,
          color: AppColors.of(context).muted,
        ),
      ),
      XpEarnedCard(xp: xp, oldLevel: oldLevel),
      const SizedBox(height: 24),
      BigButton('Done', onPressed: () => Navigator.of(context).pop()),
    ],
  );
}
