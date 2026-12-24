import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/lesson_screen.dart';
import '../cards/deck_screen.dart';
import '../feedback/feedback_screen.dart';
import '../feedback/feedback_store.dart';
import '../feedback/moments.dart';
import '../map/map_moment.dart';
import '../map/try_map_moment.dart';
import '../reading/reading_prefs.dart';
import '../../theme/app_look.dart';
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
  'map-moment': (context, v) =>
      TryMapMoment(name: v.title, kind: MomentKind.values.byName(v.id)),
  'look': (context, v) => _TryLook(name: v.title, look: AppLook.byId(v.id)),
  'lesson': (context, v) => _TryLesson(variant: v),
  'lesson-steps': (context, v) =>
      _UseSteps(steps: v.id == 'steps', name: v.title),
};

/// Changes the look of the whole app, and back again.
class _TryLook extends StatelessWidget {
  const _TryLook({required this.name, required this.look});

  final String name;
  final AppLook look;

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingScope.maybeOf(context);
    final inUse = prefs?.look == look;
    return OutlinedButton.icon(
      onPressed: prefs == null
          ? null
          : () => prefs.setLook(inUse ? AppLook.standard : look),
      icon: Icon(inUse ? Icons.undo : Icons.palette_outlined),
      label: Text(
        inUse ? 'Back to Classic' : 'Use in the app',
        semanticsLabel: inUse
            ? '$name is in use. Back to Classic'
            : 'Use $name in the app',
      ),
    );
  }
}

/// Opens one short lesson, as a page or as cards.
class _TryLesson extends StatelessWidget {
  const _TryLesson({required this.variant});

  static const lessonId = 'foundations.core-beliefs.1';

  final Variant variant;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: OutlinedButton.icon(
      onPressed: () {
        final content = ContentScope.of(context);
        final lesson = content.lessonNow(lessonId);
        final section = content.sectionOfLesson(lessonId);
        if (variant.id == 'cards') {
          unawaited(openDeck(context, section: section, lesson: lesson));
          return;
        }
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LessonScreen(section: section, lesson: lesson),
            ),
          ),
        );
      },
      icon: const Icon(Icons.play_arrow),
      label: Text('Try it', semanticsLabel: 'Try it, ${variant.title}'),
    ),
  );
}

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
