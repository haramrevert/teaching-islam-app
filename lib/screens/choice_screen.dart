import 'package:material_ui/material_ui.dart';

import '../state/choices.dart';
import '../state/track.dart';
import '../theme/app_colors.dart';
import '../widgets/one_line.dart';

/// Asks one roadmap question and saves the answer.
class ChoiceScreen extends StatefulWidget {
  const ChoiceScreen({super.key, required this.choiceKey});

  final String choiceKey;

  @override
  State<ChoiceScreen> createState() => _ChoiceScreenState();
}

class _ChoiceScreenState extends State<ChoiceScreen> {
  String? _picked;
  bool _init = false;

  ChoiceDef get _def => choices[widget.choiceKey]!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _picked = _def.current(TrackScope.of(context));
    _init = true;
  }

  @override
  Widget build(BuildContext context) {
    final track = TrackScope.of(context);
    final note = _picked == null ? null : _def.note?.call(track, _picked!);
    return Scaffold(
      appBar: AppBar(title: OneLine(_def.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            _def.intro,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.of(context).body,
            ),
          ),
          const SizedBox(height: 12),
          RadioGroup<String>(
            groupValue: _picked,
            onChanged: (v) => setState(() => _picked = v),
            child: Column(
              children: [
                for (final o in _def.options(track))
                  Card(
                    elevation: 0,
                    color: AppColors.of(context).card,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: RadioListTile<String>(
                      value: o.id,
                      title: Text(
                        o.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(o.description),
                    ),
                  ),
              ],
            ),
          ),
          if (note != null)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.of(context)
                    .tint(const Color(0xFF7E22CE), const Color(0xFFF3E8FD)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                note,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _picked == null
                ? null
                : () async {
                    _def.apply(track, _picked!);
                    await track.save();
                    if (context.mounted) Navigator.of(context).pop();
                  },
            child: const Text('Save my choice'),
          ),
          const SizedBox(height: 8),
          Text(
            'You can change this at any time in Settings. Lessons about every other group stay open in Explore.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.of(context).muted),
          ),
        ],
      ),
    );
  }
}
