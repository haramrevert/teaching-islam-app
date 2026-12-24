import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import 'feedback_store.dart';
import 'moments.dart';

/// Plays a moment for the learner to judge, and says why if nothing can be heard or felt.
Future<void> tryMoment(
  BuildContext context,
  Moment moment, {
  SoundSet? sound,
  VibrationStyle? vibration,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final store = FeedbackScope.read(context);
  if (store == null) return;
  final result = await store.tryOut(moment, sound: sound, vibration: vibration);
  final text = switch (result) {
    PlayResult.played => null,
    PlayResult.phoneSilent =>
      sound != null
          ? 'Your phone is on silent, or its ringer and system sounds are turned down, '
                'so nothing plays.'
          : 'Your phone is on silent, so it does not vibrate.',
    PlayResult.noVibrator => 'This device cannot vibrate.',
    PlayResult.unavailable => 'This works in the Android app only, for now.',
  };
  if (!messenger.mounted) return;
  messenger.hideCurrentSnackBar();
  if (text != null) messenger.showSnackBar(SnackBar(content: Text(text)));
}

/// Settings > Sounds and vibrations: switch each on, pick one, and try it.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  Moment _moment = Moment.topicPassed;

  Future<void> _try({bool sound = false, bool vibration = false}) {
    final f = FeedbackScope.read(context)!;
    return tryMoment(
      context,
      _moment,
      sound: sound ? f.sound : null,
      vibration: vibration ? f.vibration : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = FeedbackScope.maybeOf(context)!;
    final c = AppColors.of(context);
    final note = TextStyle(fontSize: 14, height: 1.45, color: c.muted);
    return Scaffold(
      appBar: AppBar(title: const OneLine('Sounds and vibrations')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'For the moments you achieve something, such as passing a topic or '
              'reaching a new level. The rest of the app stays quiet, and so does '
              'a wrong answer.',
              style: note,
            ),
          ),
          SwitchListTile(
            title: const Text('Sounds'),
            subtitle: const Text('As loud as your ringer, off in silent mode'),
            value: f.soundOn,
            onChanged: (v) async {
              await f.setSoundOn(v);
              if (v && mounted) await _try(sound: true);
            },
          ),
          if (f.soundOn && f.naturalOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                'Sounds like a musical instrument are left out. You can change '
                'that in Settings > Sounds and pictures.',
                style: note,
              ),
            ),
          if (f.soundOn)
            for (final s in f.sounds)
              _Choice(
                title: s.title,
                description: s.description,
                selected: f.sound == s,
                onTap: () async {
                  await f.setSound(s);
                  if (mounted) await _try(sound: true);
                },
              ),
          const Divider(),
          SwitchListTile(
            title: const Text('Vibrations'),
            subtitle: const Text('Short and light, off in silent mode'),
            value: f.vibrationOn,
            onChanged: (v) async {
              await f.setVibrationOn(v);
              if (v && mounted) await _try(vibration: true);
            },
          ),
          if (f.vibrationOn) ...[
            for (final v in VibrationStyle.values)
              _Choice(
                title: v.title,
                description: v.description,
                selected: f.vibration == v,
                onTap: () async {
                  await f.setVibration(v);
                  if (mounted) await _try(vibration: true);
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'If you feel nothing, check that touch vibration is on in your '
                "phone's own settings, and that battery saver is off.",
                style: note,
              ),
            ),
          ],
          if (f.soundOn || f.vibrationOn) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Try another moment',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Bigger steps get a longer one.', style: note),
                  const SizedBox(height: 8),
                  for (final m in Moment.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          alignment: AlignmentDirectional.centerStart,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () {
                          setState(() => _moment = m);
                          unawaited(
                            _try(sound: f.soundOn, vibration: f.vibrationOn),
                          );
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: Text(m.title),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: ListTile(
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(title),
      subtitle: Text(description),
      trailing: const Icon(Icons.play_arrow),
      onTap: onTap,
    ),
  );
}
