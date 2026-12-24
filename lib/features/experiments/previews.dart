import 'package:material_ui/material_ui.dart';

import '../feedback/feedback_screen.dart';
import '../feedback/feedback_store.dart';
import '../feedback/moments.dart';
import '../reading/reading_prefs.dart';
import 'experiment.dart';

/// Builds what a tester presses or looks at to try a variant. Returns null when this phone
/// should not offer the variant; it is then left out of the question.
typedef VariantPreview = Widget? Function(
  BuildContext context,
  Variant variant,
);

/// The ways to try a variant, by the name used in assets/content/experiments.json. A new
/// kind of experiment adds its own line here.
final Map<String, VariantPreview> previews = {
  'sound': (context, v) {
    final set = SoundSet.values.byName(v.id);
    final offered = FeedbackScope.maybeOf(context)?.sounds;
    if (offered != null && !offered.contains(set)) return null;
    return _TryMoments(name: v.title, sound: set);
  },
  'vibration': (context, v) =>
      _TryMoments(name: v.title, vibration: VibrationStyle.values.byName(v.id)),
  'lesson-steps': (context, v) =>
      _UseSteps(steps: v.id == 'steps', name: v.title),
};

/// Turns lessons in steps on or off, so the tester can read a lesson that way.
class _UseSteps extends StatelessWidget {
  const _UseSteps({required this.steps, required this.name});

  final bool steps;
  final String name;

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingScope.maybeOf(context);
    if (prefs == null) return const SizedBox.shrink();
    if (prefs.lessonSteps == steps) {
      return const Text('This is how lessons are shown now.');
    }
    return OutlinedButton.icon(
      onPressed: () async {
        await prefs.setLessonSteps(steps);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Lessons are now shown: $name. Open one to try it.',
              ),
            ),
          );
      },
      icon: const Icon(Icons.chrome_reader_mode_outlined),
      label: Text(
        'Use this for lessons',
        semanticsLabel: 'Use this for lessons, $name',
      ),
    );
  }
}

/// Two buttons: the moment that comes most often, and a big one.
class _TryMoments extends StatelessWidget {
  const _TryMoments({required this.name, this.sound, this.vibration});

  final String name;
  final SoundSet? sound;
  final VibrationStyle? vibration;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final (label, moment) in [
        ('Topic passed', Moment.topicPassed),
        ('New level', Moment.levelGained),
      ])
        OutlinedButton.icon(
          onPressed: () =>
              tryMoment(context, moment, sound: sound, vibration: vibration),
          icon: const Icon(Icons.play_arrow),
          label: Text(label, semanticsLabel: '$label, $name'),
        ),
    ],
  );
}
