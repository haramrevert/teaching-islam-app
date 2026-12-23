import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/lesson_screen.dart';
import '../../theme/app_colors.dart';
import 'drill_screen.dart';
import 'read_aloud_screen.dart';
import 'rules.dart';
import 'tajweed_data.dart';
import 'tajweed_store.dart';
import 'tajweed_text.dart';
import 'trainer_screen.dart';

/// One group of rules: when each applies, what to do, and a verse with it marked.
class RuleScreen extends StatelessWidget {
  const RuleScreen({super.key, required this.group});

  final RuleGroup group;

  @override
  Widget build(BuildContext context) => TrainerPage(
    title: group.title,
    builder: (context, data) => ListenableBuilder(
      listenable: TajweedStore.shared,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          for (final rule in group.rules) _RuleCard(rule: rule, data: data),
          const SizedBox(height: 8),
          TrainerButton(
            'Practise',
            onPressed: () => startDrill(context, group.title, group.rules),
          ),
          const SizedBox(height: 10),
          TrainerButton(
            'Read aloud',
            quiet: true,
            onPressed: () => startReadAloud(context, group.title, group.rules),
          ),
          ..._lessonLink(context),
        ],
      ),
    ),
  );

  /// A way to the lesson that quotes the books, when it is there.
  List<Widget> _lessonLink(BuildContext context) {
    final content = ContentScope.of(context);
    final section = content.sections
        .where((s) => s.modules.any((m) => m.lessonIds.contains(group.lesson)))
        .firstOrNull;
    if (section == null) return const [];
    return [
      const SizedBox(height: 10),
      TrainerButton(
        'Read the lesson',
        quiet: true,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonScreen(
              section: section,
              lesson: content.lessonNow(group.lesson),
            ),
          ),
        ),
      ),
    ];
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule, required this.data});

  final TajweedRule rule;
  final TajweedData data;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final store = TajweedStore.shared;
    final verse = data.verse(exampleOf[rule]!);
    final word = verse.words.indexWhere(
      (w) => w.marks.any((m) => m.rule == rule),
    );
    final from = word < 3 ? 0 : word - 2;
    final to = (word + 4).clamp(0, verse.words.length);
    final spoken = verse.verse.spoken.sublist(from, to).join(' ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            rule.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.readable(rule.group.color),
            ),
          ),
          const SizedBox(height: 4),
          RuleName(rule),
          const SizedBox(height: 10),
          _line(context, 'When', rule.when),
          if (rule.letters != null) LetterLine(rule.letters!),
          const SizedBox(height: 6),
          _line(context, 'What to do', rule.action),
          if (rule.note != null) ...[
            const SizedBox(height: 6),
            _line(context, 'Good to know', rule.note!),
          ],
          const Divider(height: 24),
          MarkedVerseText(
            verse: verse,
            show: (m) => m.rule == rule,
            from: from,
            to: to,
          ),
          const SizedBox(height: 6),
          Text(
            spoken,
            style: TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: c.body,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Quran ${verse.verse.ref}',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),
          if (store.asked(rule) > 0) ...[
            const SizedBox(height: 8),
            Text(
              store.knows(rule)
                  ? 'You know this one: ${store.right(rule)} of your last '
                        '${store.asked(rule)} answers were right.'
                  : '${store.right(rule)} of your last ${store.asked(rule)} '
                        'answers were right.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String text) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label: ',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: text),
      ],
    ),
    style: TextStyle(
      fontSize: 15,
      height: 1.5,
      color: AppColors.of(context).ink,
    ),
  );
}

/// A verse in which each rule is easy to see. A test checks that each one holds its rule.
const exampleOf = {
  TajweedRule.izhar: '97:5',
  TajweedRule.idghamGhunna: '99:7',
  TajweedRule.idgham: '112:4',
  TajweedRule.iqlab: '104:4',
  TajweedRule.ikhfa: '113:2',
  TajweedRule.mimIkhfa: '105:4',
  TajweedRule.mimIdgham: '106:4',
  TajweedRule.mimIzhar: '112:3',
  TajweedRule.ghunna: '114:1',
  TajweedRule.qalqala: '112:3',
  TajweedRule.raHeavy: '108:1',
  TajweedRule.raLight: '113:3',
  TajweedRule.lamHeavy: '112:1',
  TajweedRule.lamLight: '1:1',
  TajweedRule.maddMuttasil: '110:1',
  TajweedRule.maddMunfasil: '109:1',
  TajweedRule.maddLazim: '1:7',
  TajweedRule.maddArid: '1:2',
  TajweedRule.maddLin: '106:1',
  TajweedRule.idghamLetters: '2:256',
};
