import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../screens/settings_screen.dart' show appVersion;
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import 'problem_report.dart';
import 'report_service.dart';

/// Opens the report form, about [lessonId] when it is opened from a lesson.
Future<void> openReport(
  BuildContext context, {
  String? lessonId,
  String? lessonTitle,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ReportScreen(lessonId: lessonId, lessonTitle: lessonTitle),
  ),
);

/// Sends reports that are still waiting, then tells the learner about reports that are
/// solved. Called when the app opens.
Future<void> syncReports(BuildContext context) async {
  final List<ReportAnswer> answers;
  try {
    await reportService.sendWaiting();
    answers = await reportService.newAnswers();
  } on Object {
    return;
  }
  if (answers.isEmpty || !context.mounted) return;
  final dates = MaterialLocalizations.of(context);
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(
        answers.length == 1
            ? 'Answer to your report'
            : 'Answers to your reports',
      ),
      content: SingleChildScrollView(
        child: Text(
          [
            for (final a in answers)
              'Your report of ${dates.formatMediumDate(a.sentOn)} '
                  '("${a.kind.label}"): '
                  '${a.solved ? 'solved. The newest version of the app has the fix.' : 'looked at, but nothing was changed.'}',
            'Thank you for helping to improve the app.',
          ].join('\n\n'),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// "Report a problem": the whole form, and exactly what will be sent.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.lessonId, this.lessonTitle});

  final String? lessonId;
  final String? lessonTitle;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _text = TextEditingController();
  late ProblemKind? _kind = widget.lessonId == null
      ? null
      : ProblemKind.content;
  bool _withLesson = true;
  bool _sending = false;
  String? _system;

  /// Set once the report is sent or saved; the form then makes way for a thank-you.
  SendResult? _done;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _loadSystem();
  }

  Future<void> _loadSystem() async {
    final version = await ReportService.system();
    if (mounted) setState(() => _system = version);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _written => _text.text.trim().isNotEmpty;

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    SendResult result;
    try {
      result = await reportService.submit(
        ProblemReport(
          id: ProblemReport.newId(),
          kind: _kind!,
          text: _text.text.trim(),
          appVersion: appVersion,
          system: _system,
          lessonId: _withLesson ? widget.lessonId : null,
        ),
      );
    } on Object {
      result = SendResult.refused;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (result == SendResult.sent || result == SendResult.waiting) {
        _done = result;
      }
    });
    final problem = switch (result) {
      SendResult.refused =>
        'This report could not be sent. Your text is still here.',
      SendResult.full =>
        'Too many reports are waiting for internet. Connect, reopen the app, '
            'and try again.',
      _ => null,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Leave without sending?'),
        content: const Text('What you wrote will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep writing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if ((leave ?? false) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _done != null || (!_written && !_sending),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_sending) _confirmLeave();
    },
    child: Scaffold(
      appBar: AppBar(title: const OneLine('Report a problem')),
      body: _done == null ? _form(context) : _thanks(context, _done!),
    ),
  );

  Widget _thanks(BuildContext context, SendResult result) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            result == SendResult.sent
                ? Icons.check_circle_outline
                : Icons.schedule_send_outlined,
            size: 56,
            color: AppColors.of(context).muted,
          ),
          const SizedBox(height: 16),
          Text(
            result == SendResult.sent
                ? 'Sent. Thank you!'
                : 'Saved, but not sent yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            result == SendResult.sent
                ? 'Your report will be looked at. When it is solved, the app tells you.'
                : 'Your report could not be delivered just now. It goes out by itself '
                      'when you next open the app with internet.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.45),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );

  Widget _form(BuildContext context) {
    final muted = TextStyle(
      fontSize: 13,
      height: 1.45,
      color: AppColors.of(context).muted,
    );
    const heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    final lessonTitle = widget.lessonTitle ?? widget.lessonId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const Text('What kind of problem is it?', style: heading),
        RadioGroup<ProblemKind>(
          groupValue: _kind,
          onChanged: (k) {
            if (!_sending) setState(() => _kind = k);
          },
          child: Column(
            children: [
              for (final k in ProblemKind.values)
                RadioListTile<ProblemKind>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(k.label),
                  value: k,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text('What happened?', style: heading),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          enabled: !_sending,
          minLines: 4,
          maxLines: 10,
          inputFormatters: const [_FitsReport()],
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => Text('${_text.text.length}/$maxReportLength'),
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'What did you see, and what did you expect?',
          ),
        ),
        Text('Please leave out your name and anything private.', style: muted),
        if (widget.lessonId != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Say which lesson it is about'),
            subtitle: Text(lessonTitle!),
            value: _withLesson,
            onChanged: _sending ? null : (v) => setState(() => _withLesson = v),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.of(context).card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.of(context).line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('What is sent', style: heading),
              const SizedBox(height: 6),
              Text(
                [
                  'The kind of problem and your text',
                  if (widget.lessonId != null && _withLesson)
                    'Lesson: $lessonTitle',
                  'App version: $appVersion',
                  if (_system != null) 'Phone system: $_system',
                  'A random number, new for each report',
                ].map((s) => '•  $s').join('\n'),
                style: muted,
              ),
              const SizedBox(height: 8),
              Text(
                'Only the people who work on this app can read it. Your choices '
                '(such as your madhab) and your progress are not sent. The report does '
                'not say who you are. When it is solved, the app tells you: it asks '
                'once a day, using the random number.',
                style: muted,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _sending || _kind == null || !_written ? null : _send,
          icon: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send),
          label: Text(_sending ? 'Sending…' : 'Send'),
        ),
        if (_kind == null || !_written)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Choose the kind of problem and write a few words to send.',
              textAlign: TextAlign.center,
              style: muted,
            ),
          ),
      ],
    );
  }
}

/// Stops typing where the receiver would refuse the report. `TextField.maxLength` counts a
/// letter with its vowel marks as one, but the receiver counts each mark.
class _FitsReport extends TextInputFormatter {
  const _FitsReport();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= maxReportLength) return newValue;
    if (oldValue.text.length == maxReportLength &&
        oldValue.selection.isCollapsed) {
      return oldValue;
    }
    // Cut between whole characters, never inside one.
    var end = 0;
    for (final character in newValue.text.characters) {
      if (end + character.length > maxReportLength) break;
      end += character.length;
    }
    final cursor = newValue.selection.end.clamp(0, end);
    return TextEditingValue(
      text: newValue.text.substring(0, end),
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
