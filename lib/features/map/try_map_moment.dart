import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../game/skill_tree.dart';
import '../game/skill_tree_view.dart';
import 'map_moment.dart';
import 'subject_map.dart';

/// A small piece of map on which a tester passes a topic, to see how the moment feels. It
/// changes nothing in the tester's own progress.
class TryMapMoment extends StatefulWidget {
  const TryMapMoment({super.key, required this.name, required this.kind});

  final String name;
  final MomentKind kind;

  @override
  State<TryMapMoment> createState() => _TryMapMomentState();
}

class _TryMapMomentState extends State<TryMapMoment> {
  bool _passed = false;

  void _play() {
    if (!_passed) return setState(() => _passed = true);
    setState(() => _passed = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _passed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    TopicLook topic(String id, TopicState state, List<String> on) =>
        TopicLook(id: id, title: id, state: state, buildsOn: on);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: IgnorePointer(
            child: Container(
              height: 330,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.canvas,
                borderRadius: AppLook.of(context).round(12),
                border: Border.all(color: c.line),
              ),
              child: SubjectMap(
                color: const Color(0xFF1D4ED8),
                moment: widget.kind,
                buttons: false,
                branches: [
                  BranchLook(
                    title: 'A chapter',
                    test: null,
                    topicsLeft: 0,
                    topics: [
                      topic(
                        'Your topic',
                        _passed ? TopicState.passed : TopicState.open,
                        const [],
                      ),
                      for (final id in const ['The next one', 'Another'])
                        topic(
                          id,
                          _passed ? TopicState.open : TopicState.locked,
                          const ['Your topic'],
                        ),
                    ],
                  ),
                ],
                onTopic: (_) {},
                onBranchTest: (_) {},
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _play,
          icon: const Icon(Icons.play_arrow),
          label: Text(
            'Pass the topic',
            semanticsLabel: 'Pass the topic, ${widget.name}',
          ),
        ),
      ],
    );
  }
}
