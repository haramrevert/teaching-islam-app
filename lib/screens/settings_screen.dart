import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../features/memorize/memorize_progress.dart';
import '../features/backup/backup_screen.dart';
import '../features/cards/deck_screen.dart';
import '../features/cards/flash_pile.dart';
import '../features/experiments/experiments_screen.dart';
import '../features/feedback/feedback_screen.dart';
import '../features/game/game_store.dart';
import '../features/icons/app_icon_screen.dart';
import '../features/people/people_store.dart';
import '../features/presentation/presentation_prefs.dart';
import '../features/presentation/presentation_screen.dart';
import '../features/reading/lesson_steps.dart';
import '../features/reading/reading_screen.dart';
import '../features/report/report_screen.dart';
import '../features/report/report_service.dart';
import '../features/review/review_store.dart';
import '../features/skills/skill_store.dart';
import '../features/update/update_service.dart' show currentBuild;
import '../features/tajweed/tajweed_store.dart';
import '../features/update/update_widgets.dart';
import '../state/choices.dart';
import '../state/track.dart';
import 'about_screen.dart';
import 'choice_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Whether this phone gets test versions. [UpdateSettings] reads it and says so.
  bool _testVersions = false;

  @override
  Widget build(BuildContext context) {
    final t = TrackScope.of(context);
    final keys = [
      'family',
      if (t.family == 'shia') 'branch',
      if (t.family == 'sunni') ...['aqeedah', 'madhab', 'sufism'],
      // Without a school there is no "my school" to show rulings by.
      if (t.madhab != null || t.rulingsView != null) 'rulingsView',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const _Heading('Your choices'),
          for (final k in keys)
            ListTile(
              title: Text(choices[k]!.title),
              subtitle: Text(choices[k]!.currentLabel(t) ?? 'Not chosen yet'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChoiceScreen(choiceKey: k),
                ),
              ),
            ),
          const Divider(),
          const _Heading('Look and sound'),
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: const Text('Reading'),
            subtitle: const Text('Text size, dark mode, spacing and movement'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReadingScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.vibration),
            title: const Text('Sounds and vibrations'),
            subtitle: const Text('When you achieve something'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
            ),
          ),
          if (PresentationPrefs.anyInUse)
            ListTile(
              leading: const Icon(Icons.music_off_outlined),
              title: const Text('Stricter choices'),
              subtitle: Text(
                'About ${PresentationPrefs.topics}, for those who avoid them',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PresentationScreen(),
                ),
              ),
            ),
          AppIconSetting(branchTests: GameScope.shownOf(context)?.branchTests),
          const Divider(),
          const _Heading('Your progress'),
          if (GameScope.maybeOf(context) case final game?)
            SwitchListTile(
              secondary: const Icon(Icons.emoji_events_outlined),
              title: const Text('XP, levels and knowledge map'),
              subtitle: const Text(
                'Off hides them everywhere. Your progress is still counted.',
              ),
              value: game.on,
              onChanged: game.setOn,
            ),
          ListTile(
            leading: const Icon(Icons.import_export),
            title: const Text('Progress file'),
            subtitle: const Text(
              'Save your progress, or load it on a new phone',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
            ),
          ),
          ListTile(
            title: const Text('Start over'),
            subtitle: const Text(
              'Answer the starting questions again. Your progress is cleared. Notes, saved '
              'items and memorized verses stay.',
            ),
            leading: const Icon(Icons.restart_alt),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Start over?'),
                  scrollable: true,
                  content: const Text(
                    'Your choices, the lessons you marked as done, your reviews and flash cards, your XP, '
                    'weekly goal and profile, your Arabic levels, and what you practised in tajweed, with '
                    'sources and in Who\'s who will be cleared. '
                    'Your notes, your saved lessons and words, and the verses you memorized stay.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Start over'),
                    ),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                await t.reset();
                await TajweedStore.shared.reset();
                await LessonPlace.reset();
                if (context.mounted) {
                  await ReviewScope.maybeOf(context)?.reset();
                }
                if (context.mounted) {
                  await SkillScope.maybeOf(context)?.reset();
                }
                if (context.mounted) {
                  await PeopleScope.maybeOf(context)?.reset();
                }
                if (context.mounted) {
                  // The memorized verses stay, so their suras stay on the map.
                  await GameScope.maybeOf(context)
                      ?.reset(keep: '$memorizeTreeId:');
                }
                if (context.mounted) {
                  await FlashPileScope.maybeOf(context)?.reset();
                }
                await DeckPlace.clear();
                if (context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              }
            },
          ),
          const Divider(),
          const _Heading('Help and feedback'),
          if (reportService.enabled)
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report a problem'),
              subtitle: const Text('Tell us what is wrong or does not work'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openReport(context),
            ),
          // Builds made for development are test versions too.
          if (currentBuild == 0 || _testVersions) const ExperimentsTile(),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('About this app'),
            subtitle: const Text(
              'How the lessons are written, corrections and licence',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            ),
          ),
          const Divider(),
          const _Heading('This app on your phone'),
          // What android/app/src/main/res/xml/data_extraction_rules.xml allows.
          if (defaultTargetPlatform == TargetPlatform.android)
            const ListTile(
              leading: Icon(Icons.cloud_outlined),
              title: Text('Backup'),
              subtitle: Text(
                'If backup is on in your phone\'s settings, Android saves your '
                'choices (such as your tradition and madhab) and your progress in '
                'your own Google account, so a new phone can bring them back. '
                'This happens only when they are encrypted with your screen lock. '
                'The makers of this app cannot see them. To stop it, turn backup '
                'off in your phone\'s settings.',
              ),
            ),
          UpdateSettings(
            onTestVersions: (on) => setState(() => _testVersions = on),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('App version'),
            subtitle: Text(appVersion),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );
}

/// Set by the build (see .github/workflows/build.yml): the version from pubspec.yaml,
/// plus the commit for builds that are not a release.
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'development build',
);
