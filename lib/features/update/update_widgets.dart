import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../screens/settings_screen.dart' show appVersion;
import 'update_service.dart';

/// Shows the update offer, then downloads the APK and opens Android's installer.
Future<void> showUpdateDialog(BuildContext context, AvailableUpdate update) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(update: update),
    );

/// Checks at launch (at most every 4 hours) and, when a newer build exists, offers it in a
/// message at the bottom of the screen.
Future<void> offerUpdateIfAny(BuildContext context) async {
  await UpdateService.removeInstalledUpdates();
  final update = await UpdateService.autoCheck();
  if (update == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text('A new version of the app is ready.'),
      duration: const Duration(seconds: 10),
      action: SnackBarAction(
        label: 'Update',
        onPressed: () => unawaited(showUpdateDialog(context, update)),
      ),
    ),
  );
}

enum _Step { offer, downloading, needsPermission, ready, failed }

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.update});

  final AvailableUpdate update;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  _Step _step = _Step.offer;
  double? _progress;
  String? _path;
  String _error = '';

  Future<void> _download() async {
    setState(() {
      _step = _Step.downloading;
      _progress = null;
    });
    try {
      final path = await UpdateService.download(widget.update, (p) {
        if (mounted) setState(() => _progress = p);
      });
      _path = path;
      await _install();
    } on Object {
      if (!mounted) return;
      setState(() {
        _step = _Step.failed;
        _error =
            'The download did not finish. Check your internet connection '
            'and try again.';
      });
    }
  }

  Future<void> _install() async {
    if (!await UpdateService.canInstall()) {
      if (mounted) setState(() => _step = _Step.needsPermission);
      return;
    }
    try {
      await UpdateService.install(_path!);
      if (mounted) setState(() => _step = _Step.ready);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _step = _Step.failed;
        _error = 'Android could not open the installer.\n\n($e)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    final sizeMb = u.size > 0 ? ' (${(u.size / 1048576).round()} MB)' : '';
    void close() => Navigator.of(context).pop();
    switch (_step) {
      case _Step.offer:
        return AlertDialog(
          title: Text(
            u.testBuild ? 'New test version' : 'New version available',
          ),
          content: SingleChildScrollView(
            child: Text(
              'You have build $currentBuild ($appVersion). '
              '${u.title} is ready to download$sizeMb.'
              '${u.testBuild ? '\n\nThis is a test version: it has not been '
                        'approved for everyone yet.' : ''}'
              '${u.notes.isEmpty ? '' : '\n\nWhat changed:\n${u.notes}'}\n\n'
              'Your progress and choices are kept.',
            ),
          ),
          actions: [
            TextButton(onPressed: close, child: const Text('Not now')),
            FilledButton(
              onPressed: _download,
              child: const Text('Download and install'),
            ),
          ],
        );
      case _Step.downloading:
        return AlertDialog(
          title: const Text('Downloading'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 12),
              Text(
                _progress == null
                    ? 'Starting…'
                    : '${(_progress! * 100).round()}%',
              ),
            ],
          ),
        );
      case _Step.needsPermission:
        return AlertDialog(
          title: const Text('Allow updates once'),
          scrollable: true,
          content: const Text(
            'Android asks once before this app may install its own updates.\n\n'
            '1. Tap "Open settings".\n'
            '2. Turn on "Allow from this source".\n'
            '3. Come back here and tap "Install".',
          ),
          actions: [
            TextButton(onPressed: close, child: const Text('Not now')),
            TextButton(
              onPressed: () => unawaited(UpdateService.openInstallSettings()),
              child: const Text('Open settings'),
            ),
            FilledButton(onPressed: _install, child: const Text('Install')),
          ],
        );
      case _Step.ready:
        return AlertDialog(
          title: const Text('Installing'),
          scrollable: true,
          content: const Text(
            'Android shows its installer: tap "Update" (or "Install"). '
            'The app closes and the new version opens from your home screen.',
          ),
          actions: [
            TextButton(onPressed: _install, child: const Text('Show again')),
            FilledButton(onPressed: close, child: const Text('Done')),
          ],
        );
      case _Step.failed:
        return AlertDialog(
          title: const Text('Update not installed'),
          content: SingleChildScrollView(child: Text(_error)),
          actions: [
            TextButton(onPressed: close, child: const Text('Close')),
            FilledButton(onPressed: _download, child: const Text('Try again')),
          ],
        );
    }
  }
}

/// Settings rows: "Check for updates" and the automatic daily check.
class UpdateSettings extends StatefulWidget {
  const UpdateSettings({super.key, this.onTestVersions});

  /// Told whether this phone gets test versions: once it is known, and on every change.
  final ValueChanged<bool>? onTestVersions;

  @override
  State<UpdateSettings> createState() => _UpdateSettingsState();
}

class _UpdateSettingsState extends State<UpdateSettings> {
  bool _checking = false;
  bool? _auto;
  bool? _test;

  @override
  void initState() {
    super.initState();
    unawaited(
      UpdateService.autoCheckEnabled().then((v) {
        if (mounted) setState(() => _auto = v);
      }),
    );
    unawaited(
      UpdateService.testBuildsEnabled().then((v) {
        if (!mounted) return;
        setState(() => _test = v);
        widget.onTestVersions?.call(v);
      }),
    );
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final update = await UpdateService.check();
      if (!mounted) return;
      if (update == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('You have the newest version.')),
        );
      } else {
        await showUpdateDialog(context, update);
      }
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not look for updates. Check your internet connection.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!UpdateService.supported) {
      return const ListTile(
        leading: Icon(Icons.system_update_outlined),
        title: Text('Updates'),
        subtitle: Text('This copy of the app cannot update itself.'),
      );
    }
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.system_update_outlined),
          title: const Text('Check for updates'),
          subtitle: Text('You have build $currentBuild'),
          trailing: _checking
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _checking ? null : _check,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.schedule),
          title: const Text('Look for updates by itself'),
          subtitle: const Text(
            'When the app opens, at most every 4 hours. Also fetches the list '
            'of phone screens for dark mode, once a week.',
          ),
          value: _auto ?? true,
          onChanged: _auto == null
              ? null
              : (v) {
                  setState(() => _auto = v);
                  unawaited(UpdateService.setAutoCheck(v));
                },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.science_outlined),
          title: const Text('Get test versions'),
          subtitle: const Text(
            'Try new changes before they are approved for everyone. '
            'Turning this off keeps the version you have until a newer '
            'approved one comes out.',
          ),
          value: _test ?? false,
          onChanged: _test == null
              ? null
              : (v) {
                  setState(() => _test = v);
                  widget.onTestVersions?.call(v);
                  unawaited(UpdateService.setTestBuilds(v));
                },
        ),
      ],
    );
  }
}
