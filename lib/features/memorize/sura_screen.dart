import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../quran/quran_data.dart' show suraNames;
import 'memorize_plan.dart';
import 'memorize_screen.dart';
import 'memorize_store.dart';
import 'mushaf.dart';
import 'verse_view.dart';

/// One sura to read through, and to choose for memorizing.
class MemorizeSura extends StatelessWidget {
  const MemorizeSura({super.key, required this.sura});

  final int sura;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: OneLine(suraNames[sura])),
    body: WithMushaf(
      builder: (context, mushaf) {
        final verses = mushaf.sura(sura);
        // Every sura but the first (where it is verse 1) and the ninth opens with it.
        final basmala = sura != 1 && sura != 9;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: verses.length + 1,
          itemBuilder: (context, i) => i == 0
              ? _Head(sura: sura, opening: basmala ? mushaf.verse('1:1') : null)
              : _VerseRow(verse: verses[i - 1]),
        );
      },
    ),
  );
}

class _Head extends StatelessWidget {
  const _Head({required this.sura, required this.opening});

  final int sura;
  final Verse? opening;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final store = MemorizeScope.of(context);
    final known = store.knownIn(sura);
    final all = suraLengths[sura];
    final refs = [for (var a = 1; a <= all; a++) '$sura:$a'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          known == 0
              ? count(all, 'verse')
              : '$known of ${count(all, 'verse')} memorized',
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
        const SizedBox(height: 10),
        if (known < all) ...[
          if (store.nextSura() == sura && store.sura == sura)
            Text(
              'Your next new portion comes from this sura.',
              style: TextStyle(fontSize: 14, color: c.ink),
            )
          else
            BigButton(
              'Memorize this sura next',
              onPressed: () async {
                await store.choose(sura: sura);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          const SizedBox(height: 8),
          BigButton(
            'I already know this sura',
            quiet: true,
            onPressed: () => _confirm(
              context,
              title: 'Add ${suraNames[sura]} to your revision?',
              text:
                  'Its verses count as memorized and come back in old revision over the '
                  'next days, so that you can check them.',
              yes: 'Add it',
              then: () => store.alreadyKnown(refs),
            ),
          ),
        ] else
          BigButton(
            'Take it out of my revision',
            quiet: true,
            onPressed: () => _confirm(
              context,
              title: 'Take ${suraNames[sura]} out?',
              text:
                  'Its verses no longer count as memorized and their revision dates are '
                  'deleted.',
              yes: 'Take it out',
              then: () => store.forget(refs),
            ),
          ),
        const SizedBox(height: 16),
        if (opening case final v?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'The sura opens with this line, which is not counted as a verse of it in '
                  'this numbering:',
                  style: TextStyle(fontSize: 13, color: c.muted),
                ),
                PassageView(passage: Passage.whole(v), fontSize: 22),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String text,
    required String yes,
    required Future<void> Function() then,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    );
    if (ok == true) await then();
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({required this.verse});

  final Verse verse;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final known = MemorizeScope.of(context).knows(verse.ref);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VerseCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    verse.ref,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ),
                if (known) ...[
                  Icon(Icons.check, size: 16, color: c.readable(memorizeColor)),
                  const SizedBox(width: 4),
                  Text(
                    'Memorized',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.readable(memorizeColor),
                    ),
                  ),
                ],
              ],
            ),
            PassageView(passage: Passage.whole(verse), fontSize: 24),
          ],
        ),
      ),
    );
  }
}
