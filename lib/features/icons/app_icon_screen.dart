import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'app_icons.dart';

/// The "App icon" row in Settings. Left out where the icon cannot be changed.
class AppIconSetting extends StatelessWidget {
  const AppIconSetting({super.key, this.branchTests});

  /// See [AppIconScreen.branchTests].
  final int? branchTests;

  @override
  Widget build(BuildContext context) {
    if (!AppIconService.supported) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.apps),
      title: const Text('App icon'),
      subtitle: const Text('The picture on your home screen'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AppIconScreen(branchTests: branchTests),
        ),
      ),
    );
  }
}

/// Lets the learner choose the app's icon.
class AppIconScreen extends StatefulWidget {
  const AppIconScreen({super.key, this.branchTests});

  /// How many branch tests the learner has passed. Null while the app has no branch
  /// tests: icons that must be earned are then not shown.
  final int? branchTests;

  @override
  State<AppIconScreen> createState() => _AppIconScreenState();
}

class _AppIconScreenState extends State<AppIconScreen> {
  AppIcon? _current;
  late int _passed = widget.branchTests ?? 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final current = await AppIconService.current();
    final tests = widget.branchTests;
    final passed = tests == null
        ? 0
        : await AppIconService.bestBranchTests(tests);
    if (!mounted) return;
    setState(() {
      _current = current;
      _passed = passed;
    });
  }

  bool _locked(AppIcon i) => i.branchTests > _passed && i != _current;

  Future<void> _choose(AppIcon icon) async {
    if (_busy || icon == _current) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (_locked(icon)) {
      messenger.showSnackBar(
        SnackBar(content: Text('To earn this icon: ${_condition(icon)}.')),
      );
      return;
    }
    _busy = true;
    String message;
    try {
      final staysOpen = await AppIconService.choose(icon);
      if (mounted) setState(() => _current = icon);
      message = staysOpen
          ? 'Icon changed. Your home screen may need a few seconds.'
          : 'Icon changed. This version of Android now closes the app. '
                'Open it again with its new icon; your progress is kept.';
    } on Object {
      message = 'The icon could not be changed on this phone.';
    }
    _busy = false;
    if (mounted) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  static String _condition(AppIcon i) =>
      'pass ${i.branchTests} chapter ${i.branchTests == 1 ? 'test' : 'tests'}';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('App icon')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tap a picture to use it on your home screen. Some phones take the app off '
            'the home screen when its icon changes. It is still in your list of apps, '
            'and you can drag it back from there.',
            style: TextStyle(color: colors.body, height: 1.4),
          ),
          for (final group in IconGroup.values) ...[
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                group.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in appIcons)
                  if (i.group == group &&
                      (i.branchTests == 0 ||
                          widget.branchTests != null ||
                          i == _current))
                    _IconTile(
                      icon: i,
                      selected: i == _current,
                      condition: _locked(i) ? _condition(i) : null,
                      onTap: () => _choose(i),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.selected,
    required this.condition,
    required this.onTap,
  });

  final AppIcon icon;
  final bool selected;

  /// What earns the icon, while it is still locked.
  final String? condition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final condition = this.condition;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          // Wider with larger text, so no name breaks inside a word.
          width: math.max(104, MediaQuery.textScalerOf(context).scale(72) + 20),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? colors.subtle : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              width: 2,
              color: selected ? colors.link : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              Opacity(
                opacity: condition == null ? 1 : 0.35,
                child: Image.asset(
                  icon.asset,
                  width: 72,
                  height: 72,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                icon.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.ink,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              if (selected)
                Text(
                  'In use',
                  style: TextStyle(fontSize: 12, color: colors.link),
                ),
              if (condition != null)
                Text(
                  '${condition[0].toUpperCase()}${condition.substring(1)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: colors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
