import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import 'reading_prefs.dart';

/// Splits a lesson's blocks into short steps. A step closes once it holds about
/// [target] characters of reading and the next block starts a new thought (a text or
/// note block), so an Arabic line or a verse stays with the text that introduces it.
/// A comparison of the schools is a step of its own.
List<List<int>> lessonSteps(
  List<Map<String, dynamic>> blocks, {
  int target = 700,
}) {
  int weight(Map<String, dynamic> b) => switch (b['type']) {
    'text' || 'note' => ((b['markdown'] ?? b['text'] ?? '') as String).length,
    'positions' => target,
    _ => 250,
  };
  final steps = <List<int>>[];
  var current = <int>[];
  var size = 0;
  void close() {
    if (current.isNotEmpty) steps.add(current);
    current = <int>[];
    size = 0;
  }

  for (var i = 0; i < blocks.length; i++) {
    final type = blocks[i]['type'];
    final startsThought = type == 'text' || type == 'note';
    if (type == 'positions' || (startsThought && size >= target)) close();
    current.add(i);
    size += weight(blocks[i]);
    if (type == 'positions') close();
  }
  close();
  return steps;
}

/// Where the learner left a lesson read in steps. Kept on the device.
class LessonPlace {
  LessonPlace._();

  static String _key(String lessonId) => 'lesson.step.$lessonId';

  static Future<int> read(String lessonId) async =>
      (await SharedPreferences.getInstance()).getInt(_key(lessonId)) ?? 0;

  /// Forgets the place in every lesson.
  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final key
        in p.getKeys().where((k) => k.startsWith(_key(''))).toList()) {
      await p.remove(key);
    }
  }

  static Future<void> write(String lessonId, int step) async {
    final p = await SharedPreferences.getInstance();
    if (step <= 0) {
      await p.remove(_key(lessonId));
    } else {
      await p.setInt(_key(lessonId), step);
    }
  }
}

/// The body of a lesson: everything on one page, or in short steps when the
/// learner has turned on "Lessons in steps".
class LessonBody extends StatefulWidget {
  const LessonBody({
    super.key,
    required this.lessonId,
    required this.color,
    required this.blockData,
    this.offerSteps = false,
    required this.head,
    required this.blocks,
    required this.tail,
  });

  final String lessonId;
  final Color color;

  /// Offer "Lessons in steps" once, at the top: for a beginner who has not been
  /// asked yet. The lesson screen decides who counts as a beginner.
  final bool offerSteps;

  /// The visible blocks, parallel to [blocks].
  final List<Map<String, dynamic>> blockData;
  final List<Widget> head;
  final List<List<Widget>> blocks;
  final List<Widget> tail;

  @override
  State<LessonBody> createState() => _LessonBodyState();
}

class _LessonBodyState extends State<LessonBody> {
  int _step = 0;
  bool _resumed = false;

  @override
  void initState() {
    super.initState();
    LessonPlace.read(widget.lessonId).then((saved) {
      if (!mounted || saved <= 0) return;
      final count = lessonSteps(widget.blockData).length;
      // Coming back after the last step starts the lesson again.
      if (saved >= count - 1) return;
      setState(() {
        _step = saved;
        _resumed = true;
      });
    });
  }

  void _go(int step, int count) {
    setState(() {
      _step = step.clamp(0, count - 1);
      _resumed = false;
    });
    LessonPlace.write(widget.lessonId, _step);
    Scrollable.maybeOf(context)?.position.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingScope.maybeOf(context);
    final inSteps = prefs?.lessonSteps ?? false;
    final steps = lessonSteps(widget.blockData);
    if (!inSteps || steps.length < 2) {
      final offer =
          widget.offerSteps &&
          prefs != null &&
          !prefs.stepsOffered &&
          steps.length >= 2;
      return SliverList.list(
        children: [
          if (offer) _StepsOffer(prefs: prefs, color: widget.color),
          ...widget.head,
          for (final b in widget.blocks) ...b,
          ...widget.tail,
        ],
      );
    }
    final step = _step.clamp(0, steps.length - 1);
    final last = step == steps.length - 1;
    final colors = AppColors.of(context);
    return SliverList.list(
      children: [
        _StepProgress(step: step, count: steps.length, color: widget.color),
        if (_resumed)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _go(0, steps.length),
              icon: const Icon(Icons.first_page),
              label: const Text('You were here. Start from the beginning'),
            ),
          ),
        const SizedBox(height: 8),
        if (step == 0) ...widget.head,
        // Keyed by block, so a view opened on one step is not carried to the next.
        for (final i in steps[step])
          for (final (j, w) in widget.blocks[i].indexed)
            KeyedSubtree(key: ValueKey('block-$i-$j'), child: w),
        Row(
          children: [
            if (step > 0)
              OutlinedButton.icon(
                onPressed: () => _go(step - 1, steps.length),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back'),
              ),
            const Spacer(),
            if (!last)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.color,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _go(step + 1, steps.length),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next step'),
              ),
          ],
        ),
        if (last) ...[
          const SizedBox(height: 16),
          Text(
            'End of the lesson',
            style: TextStyle(fontSize: 13, color: colors.muted),
          ),
          const SizedBox(height: 8),
          ...widget.tail,
        ],
      ],
    );
  }
}

/// A one-time card: try this lesson in short steps, or keep the whole page.
class _StepsOffer extends StatelessWidget {
  const _StepsOffer({required this.prefs, required this.color});

  final ReadingPrefs prefs;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Read in short steps?',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.readable(color),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Lessons can come in short parts with Next and Back, and open '
                'again where you left off. You can change this later in '
                'Settings > Reading.',
                style: TextStyle(fontSize: 14, height: 1.4, color: colors.body),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () async {
                      // Start at the top, where the first step begins.
                      Scrollable.maybeOf(context)?.position.jumpTo(0);
                      await prefs.setLessonSteps(true);
                      await prefs.markStepsOffered();
                    },
                    child: const Text('Try steps'),
                  ),
                  TextButton(
                    onPressed: prefs.markStepsOffered,
                    child: const Text('Keep the whole page'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.step,
    required this.count,
    required this.color,
  });

  final int step;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: 'Step ${step + 1} of $count',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step ${step + 1} of $count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.readable(color),
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (step + 1) / count,
              minHeight: 6,
              color: color,
              backgroundColor: colors.line,
            ),
          ),
        ],
      ),
    );
  }
}
