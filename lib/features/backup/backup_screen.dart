import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'progress_file.dart';

/// Android's own screens for choosing where a file goes and which file to open.
/// Tests replace it.
class FileChannel {
  const FileChannel();

  static const _channel = MethodChannel('org.teachingislam/files');

  /// Saves [text] where the learner chooses. Null when they cancelled.
  Future<bool?> save(String name, String text) =>
      _channel.invokeMethod<bool>('saveText', {'name': name, 'text': text});

  /// The text of the file the learner chooses. Null when they cancelled.
  Future<String?> open() => _channel.invokeMethod<String>('openText');
}

/// Save all progress to a file, or load it from one, for a new phone.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, this.files = const FileChannel()});

  final FileChannel files;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  List<String>? _contents;

  @override
  void initState() {
    super.initState();
    ProgressFile.fromPhone().then((f) {
      if (mounted) setState(() => _contents = f.describe());
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    final file = await ProgressFile.fromPhone();
    final d = file.savedAt;
    String two(int n) => n.toString().padLeft(2, '0');
    final name =
        'learn-islam-progress-${d.year}-${two(d.month)}-${two(d.day)}.json';
    try {
      final ok = await widget.files.save(name, file.encode());
      if (ok == true) _say('Progress saved to $name.');
    } on PlatformException catch (e) {
      _say('The file could not be saved (${e.message ?? e.code}).');
    } on MissingPluginException {
      _say('Saving a file does not work on this device yet.');
    }
  }

  Future<void> _load() async {
    String? text;
    try {
      text = await widget.files.open();
    } on PlatformException catch (e) {
      _say('The file could not be opened (${e.message ?? e.code}).');
      return;
    } on MissingPluginException {
      _say('Opening a file does not work on this device yet.');
      return;
    }
    if (text == null || !mounted) return;
    final ProgressFile file;
    try {
      file = ProgressFile.decode(text);
    } on FormatException catch (e) {
      _say(e.message);
      return;
    }
    final d = file.savedAt.toLocal();
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Load this progress?'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Saved on ${d.year}-${d.month}-${d.day}. It holds:'),
              const SizedBox(height: 8),
              for (final line in file.describe()) Text('• $line'),
              const SizedBox(height: 12),
              const Text(
                'It replaces the progress on this phone. To keep that too, '
                'save it to a file first.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Load it'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await file.restore();
    } catch (_) {
      _say('Loading failed. The progress on this phone is unchanged.');
      return;
    }
    if (!mounted) return;
    // The app read its progress when it started, so it must start again.
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Progress loaded'),
          scrollable: true,
          content: const Text(
            'Close the app and open it again to continue with this progress.',
          ),
          actions: [
            FilledButton(
              onPressed: () => SystemNavigator.pop(),
              child: const Text('Close the app'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final muted = TextStyle(fontSize: 14, height: 1.4, color: colors.body);
    return Scaffold(
      appBar: AppBar(title: const Text('Progress file')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'To move to a new phone, save your progress to a file, put the file on '
            'the new phone, and load it there. The app never sends it anywhere; '
            'you choose where it goes.',
            style: muted,
          ),
          const SizedBox(height: 16),
          const Text(
            'What the file holds',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (_contents == null)
            const LinearProgressIndicator()
          else if (_contents!.isEmpty)
            Text('Nothing saved yet.', style: muted)
          else
            for (final line in _contents!) Text('• $line', style: muted),
          const SizedBox(height: 8),
          Text(
            'Anyone who opens the file can read this, including whether you said '
            'you are Muslim and which school you chose. Keep it somewhere private.',
            style: muted.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_alt),
            label: const Text('Save my progress to a file'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.file_open_outlined),
            label: const Text('Load progress from a file'),
          ),
        ],
      ),
    );
  }
}
