import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../widgets/one_line.dart';
import '../../theme/app_colors.dart';
import 'drill_screen.dart';
import 'marked_sura_screen.dart';
import 'rule_screen.dart';
import 'rules.dart';
import 'tajweed_data.dart';
import 'tajweed_store.dart';
import 'tajweed_text.dart';

const tajweedColor = Color(0xFF0F766E);
const tajweedTint = Color(0xFFE5F4F2);

/// The way into the trainer, on Explore.
class TajweedEntryCard extends StatelessWidget {
  const TajweedEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: c.tint(tajweedColor, tajweedTint),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TrainerScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  Icons.graphic_eq,
                  color: c.readable(tajweedColor, tajweedTint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tajweed trainer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'The rules of reciting the Quran, marked in its verses',
                        style: TextStyle(fontSize: 13, color: c.body),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A page of the trainer. Shows [builder] once the verses and marks are read.
class TrainerPage extends StatefulWidget {
  const TrainerPage({super.key, required this.title, required this.builder});

  final String title;
  final Widget Function(BuildContext context, TajweedData data) builder;

  @override
  State<TrainerPage> createState() => _TrainerPageState();
}

class _TrainerPageState extends State<TrainerPage> {
  /// Null once everything has been read, so that later pages open at once.
  final Future<void>? _ready =
      TajweedData.shared.isLoaded && TajweedStore.shared.isLoaded
      ? null
      : Future.wait([TajweedData.shared.load(), TajweedStore.shared.load()]);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: AppColors.of(context).bar(tajweedColor),
      foregroundColor: Colors.white,
      title: OneLine(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      ),
    ),
    body: FutureBuilder<void>(
      future: _ready,
      builder: (context, state) {
        if (state.hasError) {
          return const Center(child: Text('The verses could not be read.'));
        }
        if (_ready != null && state.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return widget.builder(context, TajweedData.shared);
      },
    ),
  );
}

class TrainerScreen extends StatelessWidget {
  const TrainerScreen({super.key});

  @override
  Widget build(BuildContext context) => TrainerPage(
    title: 'Tajweed trainer',
    builder: (context, data) => ListenableBuilder(
      listenable: TajweedStore.shared,
      builder: (context, _) => _home(context),
    ),
  );

  Widget _home(BuildContext context) {
    final c = AppColors.of(context);
    final store = TajweedStore.shared;
    final met = [
      for (final r in TajweedRule.values)
        if (store.asked(r) > 0) r,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          'Tajweed is the set of rules for how each letter of the Quran is pronounced. '
          'Take one group at a time: read when its rules apply, then find them in verses.',
          style: TextStyle(fontSize: 15, height: 1.5, color: c.body),
        ),
        const SizedBox(height: 8),
        Text(
          'The marks follow the reading of Hafs from Asim, in the line of al-Shatibi. '
          'Other readings differ on some rules.',
          style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
        ),
        const SizedBox(height: 16),
        for (final group in RuleGroup.values) _GroupTile(group: group),
        const SizedBox(height: 8),
        TrainerButton(
          'Mixed practice',
          onPressed: met.length < 2
              ? null
              : () => startDrill(context, 'Mixed practice', met),
        ),
        const SizedBox(height: 4),
        Text(
          met.length < 2 ? 'Opens once you have practised two rules.' : 'Ten questions on the rules you have met. The ones you miss come more often.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.muted),
        ),
        const SizedBox(height: 12),
        TrainerButton(
          'Read a sura with the rules marked',
          quiet: true,
          onPressed: () => unawaited(
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const MarkedSuraScreen()),
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group});

  final RuleGroup group;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final rules = group.rules;
    final known = rules.where(TajweedStore.shared.knows).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => RuleScreen(group: group)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                GroupSwatch(group),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        group.summary,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$known of ${rules.length} '
                        '${rules.length == 1 ? 'rule' : 'rules'} known',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The main button of the trainer's screens.
class TrainerButton extends StatelessWidget {
  const TrainerButton(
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
    final text = Text(label, textAlign: TextAlign.center);
    const size = Size.fromHeight(48);
    return quiet
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.of(context).readable(tajweedColor),
              minimumSize: size,
            ),
            onPressed: onPressed,
            child: text,
          )
        : FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tajweedColor,
              foregroundColor: Colors.white,
              minimumSize: size,
            ),
            onPressed: onPressed,
            child: text,
          );
  }
}
