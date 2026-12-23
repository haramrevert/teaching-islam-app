import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../memorize/mushaf.dart' show suraLengths;
import '../quran/quran_data.dart' show suraNames;
import 'rules.dart';
import 'tajweed_data.dart';
import 'tajweed_text.dart';
import 'trainer_screen.dart';

/// A sura with the rules marked. The learner chooses which groups are drawn, and taps a
/// word to read what happens in it.
class MarkedSuraScreen extends StatefulWidget {
  const MarkedSuraScreen({super.key});

  @override
  State<MarkedSuraScreen> createState() => _MarkedSuraScreenState();
}

class _MarkedSuraScreenState extends State<MarkedSuraScreen> {
  int _sura = 112;
  Set<RuleGroup> _shown = {RuleGroup.nun, RuleGroup.mim, RuleGroup.ghunna};

  @override
  Widget build(BuildContext context) => TrainerPage(
    title: 'Read a sura',
    builder: (context, data) {
      final c = AppColors.of(context);
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: suraLengths[_sura] + 1,
        itemBuilder: (context, i) => i == 0
            ? _controls(context, c)
            : Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _verse(context, data.verse('$_sura:$i')),
              ),
      );
    },
  );

  Widget _controls(BuildContext context, AppColors c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text('Sura', style: TextStyle(fontSize: 15, color: c.ink)),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _sura,
              menuMaxHeight: 400,
              items: [
                for (var s = 1; s <= 114; s++)
                  DropdownMenuItem(
                    value: s,
                    child: Text('$s. ${suraNames[s]}'),
                  ),
              ],
              onChanged: (s) => setState(() => _sura = s!),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final g in RuleGroup.values)
            FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GroupSwatch(g),
                  const SizedBox(width: 6),
                  Flexible(child: Text(g.short)),
                ],
              ),
              selected: _shown.contains(g),
              onSelected: (on) => setState(
                () => _shown = on ? {..._shown, g} : ({..._shown}..remove(g)),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        'Tap a word to see its rules. Each verse is marked as read in one breath, with a '
        'stop at its end. Where you stop earlier, the rules that join two words fall away.',
        style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
      ),
      const SizedBox(height: 12),
    ],
  );

  Widget _verse(BuildContext context, MarkedVerse verse) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MarkedVerseText(
            verse: verse,
            show: (m) => _shown.contains(m.rule.group),
            onTap: (word) => _explain(verse, word),
          ),
          const SizedBox(height: 6),
          Text(
            verse.verse.transliteration,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              fontStyle: FontStyle.italic,
              color: c.body,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${verse.verse.number}. ${verse.verse.english}',
            style: TextStyle(fontSize: 14, height: 1.5, color: c.ink),
          ),
        ],
      ),
    );
  }

  Future<void> _explain(MarkedVerse verse, int index) {
    final word = verse.words[index];
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final c = AppColors.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  child: MarkedVerseText(
                    verse: verse,
                    from: index,
                    to: index + 1,
                    fontSize: 36,
                  ),
                ),
                Text(
                  verse.verse.spoken[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    color: c.body,
                  ),
                ),
                const SizedBox(height: 12),
                if (word.marks.isEmpty)
                  Text(
                    'None of the rules in this trainer applies in this word.',
                    style: TextStyle(fontSize: 15, color: c.ink),
                  ),
                for (final (i, m) in word.marks.indexed)
                  if (!word.marks.take(i).any((o) => _same(verse, o, m)))
                    MarkExplained(verse, m),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Whether two marks would be explained in the same words.
bool _same(MarkedVerse verse, TajweedMark a, TajweedMark b) =>
    a.rule == b.rule && verse.letterAfter(a) == verse.letterAfter(b) ||
    a.rule == b.rule &&
        a.rule.group != RuleGroup.nun &&
        a.rule.group != RuleGroup.mim;

/// What happens at one mark: the rule, why it applies here, and what to do.
class MarkExplained extends StatelessWidget {
  const MarkExplained(this.verse, this.mark, {super.key});

  final MarkedVerse verse;
  final TajweedMark mark;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final group = mark.rule.group;
    final next = group == RuleGroup.nun || group == RuleGroup.mim
        ? verse.letterAfter(mark)
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            mark.rule.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.readable(group.color),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${mark.rule.action}.',
            style: TextStyle(fontSize: 15, height: 1.5, color: c.ink),
          ),
          const SizedBox(height: 2),
          Text(
            '${mark.rule.when}${next == null ? '' : ' Here it is:'}',
            style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
          ),
          if (next != null) LetterLine(next),
        ],
      ),
    );
  }
}
