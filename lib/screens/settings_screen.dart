import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../features/memorize/memorize_progress.dart';
import '../features/backup/backup_screen.dart';
import '../features/presentation/presentation_prefs.dart';
import '../features/presentation/presentation_screen.dart';
import '../state/choices.dart';
import '../state/track.dart';
import '../features/experiments/experiments_screen.dart';
import '../features/feedback/feedback_screen.dart';
import '../features/cards/deck_screen.dart';
import '../features/cards/flash_pile.dart';
import '../features/game/game_store.dart';
import '../features/icons/app_icon_screen.dart';
import '../features/people/people_store.dart';
import '../features/reading/lesson_steps.dart';
import '../features/reading/reading_screen.dart';
import '../features/report/report_screen.dart';
import '../features/report/report_service.dart';
import '../features/review/review_store.dart';
import '../features/skills/skill_store.dart';
import '../features/update/update_service.dart' show currentBuild;
import '../features/tajweed/tajweed_store.dart';
import '../features/update/update_widgets.dart';
import 'about_screen.dart';
import 'choice_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = TrackScope.of(context);
    final keys = [
      'family',
      if (t.family == 'shia') 'branch',
      if (t.family == 'sunni') ...['aqeedah', 'madhab', 'sufism'],
      'rulingsView',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              'Your choices',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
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
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: const Text('Reading'),
            subtitle: const Text('Arabic size and text size'),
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
          AppIconSetting(branchTests: GameScope.shownOf(context)?.branchTests),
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
          if (PresentationPrefs.anyInUse)
            ListTile(
              leading: const Icon(Icons.music_off_outlined),
              title: const Text('Sounds and pictures'),
              subtitle: const Text(
                'Music, pictures of living beings, celebrations',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PresentationScreen(),
                ),
              ),
            ),
          const Divider(),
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
                  content: const Text(
                    'Your choices, the lessons you marked as done, your reviews, your XP, your profile and '
                    'your Arabic levels will be cleared. '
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
          if (reportService.enabled)
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report a problem'),
              subtitle: const Text('Tell us what is wrong or does not work'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openReport(context),
            ),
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
          const UpdateSettings(),
          // Builds made for development are test versions too.
          if (currentBuild == 0) const ExperimentsTile(),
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

/// Set by the build (see .github/workflows/build.yml): the version from pubspec.yaml,
/// plus the commit for builds that are not a release.
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'development build',
);
