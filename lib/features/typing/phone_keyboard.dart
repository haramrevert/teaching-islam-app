import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../../widgets/one_line.dart';
import '../practice/question.dart';
import '../reading/reading_prefs.dart';
import '../skills/skill_store.dart';

/// The phone's own keyboard. Android does not let an app switch a language on, so the app
/// looks whether Arabic is there, opens the right settings, and explains the rest.
class PhoneKeyboard {
  const PhoneKeyboard();

  static const _channel = MethodChannel('org.teachingislam/keyboard');

  /// Whether a keyboard with Arabic is switched on, or null if the phone doesn't say.
  Future<bool?> hasArabic() async {
    try {
      return await _channel.invokeMethod<bool>('hasArabic');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens the phone's list of keyboards. False if it could not be opened.
  Future<bool> openSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// A text field for Arabic. It tells the phone's keyboard that Arabic is wanted, so a
/// keyboard that has Arabic can switch to it by itself.
class ArabicField extends StatelessWidget {
  const ArabicField({
    super.key,
    required this.controller,
    this.decoration,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final InputDecoration? decoration;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    decoration: decoration,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    hintLocales: const [ArabicText.locale],
    textDirection: TextDirection.rtl,
    autocorrect: false,
    // Suggestions would finish the word for the learner.
    enableSuggestions: false,
    style: TextStyle(
      fontFamily: 'NotoNaskhArabic',
      fontSize: arabicSize(context, 26),
      height: 1.7,
      locale: ArabicText.locale,
      color: AppColors.of(context).ink,
    ),
  );
}

Future<void> openPhoneKeyboardGuide(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const PhoneKeyboardScreen()));

/// How to switch Arabic on in the phone's keyboard, with a field to try it.
class PhoneKeyboardScreen extends StatefulWidget {
  const PhoneKeyboardScreen({super.key, this.keyboard = const PhoneKeyboard()});

  final PhoneKeyboard keyboard;

  @override
  State<PhoneKeyboardScreen> createState() => _PhoneKeyboardScreenState();
}

class _PhoneKeyboardScreenState extends State<PhoneKeyboardScreen>
    with WidgetsBindingObserver {
  final _try = TextEditingController();
  bool? _hasArabic;
  bool _typedArabic = false;
  bool _couldNotOpen = false;

  static final _arabicLetter = RegExp('[\u0621-\u064a]');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _try.dispose();
    super.dispose();
  }

  /// Back from the phone's settings: look again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _look();
  }

  Future<void> _look() async {
    final has = await widget.keyboard.hasArabic();
    if (mounted) setState(() => _hasArabic = has);
  }

  Future<void> _open() async {
    final opened = await widget.keyboard.openSettings();
    if (mounted) setState(() => _couldNotOpen = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final skills = SkillScope.maybeOf(context);
    final works = _typedArabic || _hasArabic == true;
    return Scaffold(
      appBar: AppBar(title: const OneLine("Your phone's Arabic keyboard")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'To write Arabic in messages and searches, switch Arabic on in the '
            'keyboard your phone already has. An app is not allowed to do that '
            'for you, but it takes about a minute.',
            style: TextStyle(fontSize: 15, height: 1.5, color: c.ink),
          ),
          if (works) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: c.readable(const Color(0xFF047857)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _typedArabic
                          ? 'It works: you typed Arabic.'
                          : 'Arabic is switched on.',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const _Steps(
            title: 'Google keyboard (Gboard)',
            steps: [
              'Tap the field at the bottom of this page, so the keyboard opens.',
              'Tap the settings wheel at the top of the keyboard.',
              'Tap Languages, then Add keyboard.',
              'Choose Arabic and its layout, then tap Done.',
              'To change language while you type, hold the space bar.',
            ],
          ),
          const _Steps(
            title: 'Samsung keyboard',
            steps: [
              'Open Settings, then General management.',
              'Tap Samsung Keyboard settings, then Languages and types.',
              'Tap Manage input languages.',
              'Download Arabic if it is not in the list yet, and switch it on.',
              'To change language while you type, tap the globe.',
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _open,
            icon: const Icon(Icons.settings_outlined),
            label: const Text("Open my phone's keyboard settings"),
          ),
          if (_couldNotOpen) ...[
            const SizedBox(height: 8),
            Text(
              'The settings did not open. On your phone, open Settings and '
              'search for "keyboard".',
              style: TextStyle(fontSize: 14, height: 1.5, color: c.ink),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Try it here',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          ArabicField(
            controller: _try,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            onChanged: (t) =>
                setState(() => _typedArabic = _arabicLetter.hasMatch(t)),
          ),
          const SizedBox(height: 12),
          Text(
            'Letters with a hamza are often hidden: hold down the alif or the '
            'yāʾ, and they appear.',
            style: TextStyle(fontSize: 14, height: 1.5, color: c.body),
          ),
          if (skills != null && !skills.isOff(QuestionKind.type))
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("Use my phone's keyboard in typing tests"),
              subtitle: const Text('Once a lesson uses all the letters'),
              value: skills.phoneKeyboard,
              onChanged: skills.setPhoneKeyboard,
            ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.title, required this.steps});

  final String title;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: c.body,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
