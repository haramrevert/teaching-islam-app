import 'package:material_ui/material_ui.dart';

import '../features/presentation/presentation_prefs.dart';
import '../state/choices.dart';
import '../state/track.dart';
import '../theme/app_colors.dart';

/// First-launch questions. They place the learner on the roadmap:
/// what they already follow is filled in, and what they already know is marked optional.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  /// Called once the answers are saved. Tells whether they switched the stricter sounds
  /// and pictures on.
  final void Function({required bool presetApplied}) onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Question {
  const _Question(this.title, this.help, this.options);
  final String title;
  final String help;
  final List<Option> options;
}

const _notSure = Option(
  'unsure',
  'Not sure yet',
  'You can choose later, on your path.',
);

class _OnboardingScreenState extends State<OnboardingScreen> {
  final Map<String, String> _answers = {};
  int _index = 0;

  List<String> get _flow {
    final flow = ['muslim'];
    if (_answers['muslim'] == 'yes') {
      flow.add('tradition');
      if (_answers['tradition'] == 'shia') flow.add('branch');
      if (_answers['tradition'] == 'sunni') flow.addAll(['aqeedah', 'madhab']);
    }
    flow.add('knowledge');
    // Only answers to questions still being asked count: after going back and
    // changing one, the answers that hung on it no longer apply.
    bool chosen(String id) =>
        flow.contains(id) && _answers[id] != null && _answers[id] != 'unsure';
    final hasMadhab = chosen('madhab') || chosen('branch');
    if (hasMadhab) flow.add('rulingsView');
    return flow;
  }

  _Question _question(String id) => switch (id) {
    'muslim' => const _Question(
      'Are you Muslim?',
      'It only suggests where your path starts. You can change everything later in Settings. '
          'The makers of this app cannot see your answer.',
      [
        Option('yes', 'Yes', ''),
        Option('no', 'No', ''),
        Option('skip', 'Prefer not to say', ''),
      ],
    ),
    'tradition' => const _Question(
      'Which tradition do you follow?',
      'If you already follow one, your path skips that choice.',
      [
        Option('sunni', 'Sunni', ''),
        Option('shia', 'Shia', ''),
        Option('other', 'Another group, or none in particular', ''),
        _notSure,
      ],
    ),
    'branch' => _Question(
      'Which Shia branch?',
      'Your branch also sets your school of law and theology.',
      [...branchOptions, _notSure],
    ),
    'aqeedah' => _Question(
      'Do you follow an aqeedah school?',
      'Your school of theology.',
      [...sunniAqeedahOptions, _notSure],
    ),
    'madhab' => _Question('Do you follow a madhab?', 'Your school of law.', [
      ...sunniMadhabOptions,
      _notSure,
    ]),
    'knowledge' => const _Question(
      'How much do you already know about Islam?',
      'Lessons you probably know are marked optional, not removed.',
      [
        Option('new', 'Little or nothing', 'Start from the very beginning.'),
        Option(
          'basics',
          'The basics',
          'Belief, prayer, fasting and the main groups are familiar.',
        ),
        Option(
          'advanced',
          'A lot',
          'I have studied the sources or a madhab before.',
        ),
      ],
    ),
    'rulingsView' => _Question(
      'How should rulings be shown?',
      choices['rulingsView']!.intro,
      choices['rulingsView']!.options(Track()),
    ),
    _ => throw ArgumentError(id),
  };

  Future<void> _finish() async {
    final t = TrackScope.of(context);
    final flow = _flow;
    String? a(String k) =>
        !flow.contains(k) || _answers[k] == 'unsure' ? null : _answers[k];
    t.muslim = _answers['muslim'];
    t.knowledge = _answers['knowledge'] ?? 'new';
    final tradition = a('tradition');
    if (tradition == 'shia') {
      t.family = 'shia';
      t.setBranch(a('branch'));
    } else {
      t.setFamily(tradition);
      if (tradition == 'sunni') {
        t.aqeedah = a('aqeedah');
        t.madhab = a('madhab');
      }
    }
    t.rulingsView = a('rulingsView');
    await t.save();
    // Someone who says they are Muslim gets the stricter sounds and pictures, once,
    // and is told so in one line. Every part can be changed in Settings.
    final presentation = mounted ? PresentationScope.maybeOf(context) : null;
    final preset =
        t.muslim == 'yes' && (await presentation?.applyMuslimPreset() ?? false);
    widget.onDone(presetApplied: preset);
  }

  @override
  Widget build(BuildContext context) {
    final flow = _flow;
    final id = flow[_index];
    final q = _question(id);
    final picked = _answers[id];
    final last = _index == flow.length - 1;

    // The Android back button goes to the previous question instead of closing the app.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index > 0) setState(() => _index--);
      },
      child: _page(q, id, picked, last, flow.length),
    );
  }

  Widget _page(_Question q, String id, String? picked, bool last, int count) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            if (_index == 0) const _Welcome(),
            Text(
              'Question ${_index + 1} of $count',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              q.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              q.help,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.of(context).muted,
              ),
            ),
            const SizedBox(height: 16),
            RadioGroup<String>(
              groupValue: picked,
              onChanged: (v) => setState(() => _answers[id] = v!),
              child: Column(
                children: [
                  for (final o in q.options)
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
                        subtitle: o.description.isEmpty
                            ? null
                            : Text(o.description),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_index > 0)
                  TextButton(
                    onPressed: () => setState(() => _index--),
                    child: const Text('Back'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: picked == null
                      ? null
                      : () {
                          if (last) {
                            _finish();
                          } else {
                            setState(() => _index++);
                          }
                        },
                  child: Text(last ? 'Start my path' : 'Next'),
                ),
              ],
            ),
            if (_index == 0)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    _answers
                      ..clear()
                      ..['muslim'] = 'skip';
                    _finish();
                  },
                  child: const Text('Skip the questions'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a new learner reads first: what the app is, and that it does not preach.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: const Text(
            'Welcome to Learn Islam',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'This app explains Islam from the very beginning. It shows what each group and '
          'school teaches, from its own books. It describes and does not preach, whether '
          'you believe or not.',
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.of(context).body,
          ),
        ),
      ],
    ),
  );
}
