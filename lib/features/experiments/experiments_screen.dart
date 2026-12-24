import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../report/feedback_answer.dart';
import '../report/fits_receiver.dart';
import '../report/report_service.dart';
import 'experiment.dart';
import 'previews.dart';

/// The way in, shown in Settings only while "Get test versions" is on.
class ExperimentsTile extends StatelessWidget {
  const ExperimentsTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.rate_review_outlined),
    title: const Text('Feedback on new options'),
    subtitle: const Text('Try what is not decided yet and rate it'),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ExperimentsScreen())),
  );
}

/// All open questions.
class ExperimentsScreen extends StatefulWidget {
  const ExperimentsScreen({super.key});

  @override
  State<ExperimentsScreen> createState() => _ExperimentsScreenState();
}

class _ExperimentsScreenState extends State<ExperimentsScreen> {
  List<Experiment>? _experiments;
  Map<String, FeedbackAnswer> _answers = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final experiments = _experiments ?? await loadExperiments();
    final answers = await reportService.savedFeedback();
    if (!mounted) return;
    setState(() {
      _experiments = experiments;
      _answers = {
        for (final e in experiments)
          if (answers[e.id] case final a? when a.version == e.version) e.id: a,
      };
    });
  }

  Future<void> _open(Experiment e) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ExperimentScreen(experiment: e, earlier: _answers[e.id]),
      ),
    );
    await _load();
  }

  Future<void> _copy(List<Experiment> experiments) async {
    await Clipboard.setData(
      ClipboardData(text: answersAsText(experiments, _answers)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Copied')));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final experiments = _experiments;
    return Scaffold(
      appBar: AppBar(title: const OneLine('Feedback on new options')),
      body: experiments == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(
                  'These things are still being decided, and your answers help '
                  'decide them. You see this page because you get test versions.',
                  style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
                ),
                const SizedBox(height: 12),
                for (final e in experiments)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(e.title),
                      subtitle: Text(
                        _answers.containsKey(e.id)
                            ? 'Answered. You can still change it.'
                            : 'Not answered yet',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(e),
                    ),
                  ),
                if (_answers.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () => _copy(experiments),
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy my answers'),
                  ),
                ],
              ],
            ),
    );
  }
}

/// The answers as plain text, to paste somewhere.
String answersAsText(
  List<Experiment> experiments,
  Map<String, FeedbackAnswer> answers,
) {
  final out = StringBuffer();
  for (final e in experiments) {
    final a = answers[e.id];
    if (a == null) continue;
    out.writeln('${e.title} (1 = ${e.low}, 5 = ${e.high})');
    for (final v in e.variants) {
      if (a.answers[v.id] case final r?) out.writeln('- ${v.title}: $r');
    }
    if (a.comment.isNotEmpty) out.writeln('Comment: ${a.comment}');
    out.writeln();
  }
  return out.toString().trim();
}

/// One question: try each variant, rate it, and say more if you like.
class ExperimentScreen extends StatefulWidget {
  const ExperimentScreen({super.key, required this.experiment, this.earlier});

  final Experiment experiment;
  final FeedbackAnswer? earlier;

  @override
  State<ExperimentScreen> createState() => _ExperimentScreenState();
}

class _ExperimentScreenState extends State<ExperimentScreen> {
  late final Map<String, String> _ratings = {...?widget.earlier?.answers};
  late final _comment = TextEditingController(text: widget.earlier?.comment);
  bool _busy = false;

  bool get _empty => _ratings.isEmpty && _comment.text.trim().isEmpty;

  /// Whether there is something to send that differs from the earlier answer.
  bool get _changed =>
      !_empty &&
      (!mapEquals(_ratings, widget.earlier?.answers ?? const {}) ||
          _comment.text.trim() != (widget.earlier?.comment ?? ''));

  Experiment get e => widget.experiment;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final SendResult result;
    try {
      result = await reportService.sendFeedback(
        FeedbackAnswer(
          question: e.id,
          version: e.version,
          answers: {..._ratings},
          comment: _comment.text,
        ),
      );
    } on Object {
      // The phone could not save it. Keep the page open, so nothing is lost.
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That did not work. Your answer is still here.'),
        ),
      );
      return;
    }
    // Unless the tester already went back while it was being sent.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          SendResult.sent => 'Sent. Thank you!',
          SendResult.waiting =>
            'Saved. It goes out by itself when you next open the app with '
                'internet.',
          _ => 'This version of the app is too old to send it. Please update.',
        }),
      ),
    );
  }

  Future<void> _askBeforeLeaving() async {
    final send = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Send your answer?'),
        scrollable: true,
        content: const Text('You changed it but have not sent it yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text("Don't send"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (send == null || !mounted) return;
    if (send) return _send();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final note = TextStyle(fontSize: 14, height: 1.45, color: c.muted);
    final preview = previews[e.preview];
    final offered = [
      for (final v in e.variants)
        if (preview == null)
          (v, null)
        else if (preview(context, v) case final Widget w)
          (v, w),
    ];
    return PopScope(
      // Once Send is tapped the answer is safe on the phone; no need to wait here.
      canPop: !_changed || _busy,
      onPopInvokedWithResult: (left, _) {
        if (!left) unawaited(_askBeforeLeaving());
      },
      child: Scaffold(
        appBar: AppBar(title: const OneLine('Your opinion')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              e.title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(e.intro, style: note),
            const SizedBox(height: 6),
            Text(
              '1 = ${e.low}, 5 = ${e.high}. Skip any you like.',
              style: note,
            ),
            const SizedBox(height: 12),
            for (final (v, tryIt) in offered)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      v.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    if (v.description != null)
                      Text(v.description!, style: note),
                    if (v.image != null) ...[
                      const SizedBox(height: 8),
                      Image.asset(v.image!, semanticLabel: v.title),
                    ],
                    if (tryIt != null) ...[const SizedBox(height: 8), tryIt],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (var r = 1; r <= 5; r++)
                          ChoiceChip(
                            key: ValueKey('${v.id}-$r'),
                            showCheckmark: false,
                            label: Text(
                              '$r',
                              semanticsLabel: '$r of 5 for ${v.title}',
                            ),
                            selected: _ratings[v.id] == '$r',
                            onSelected: (on) => setState(
                              () => on
                                  ? _ratings[v.id] = '$r'
                                  : _ratings.remove(v.id),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            TextField(
              controller: _comment,
              inputFormatters: const [FitsReceiver(maxFeedbackComment)],
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => Text('${_comment.text.length}/$maxFeedbackComment'),
              minLines: 2,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Comment (optional)',
                hintText: 'What did you like or dislike? What is missing?',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Send gives the makers of the app your ratings, your comment, the app '
              "version, the phone's Android version and a random number, so that a "
              'changed answer replaces the earlier one. Not who you are, what you '
              'believe or your progress.',
              style: note,
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy || !_changed ? null : _send,
              child: Text(_busy ? 'Sending...' : 'Send'),
            ),
          ],
        ),
      ),
    );
  }
}
