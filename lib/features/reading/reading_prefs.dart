import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../update/update_service.dart';
import 'phone_screen.dart';

/// How the learner likes to read: Arabic size and overall text size. Saved on the device.
class ReadingPrefs extends ChangeNotifier {
  /// Multiplies every Arabic font size. 1.0 is the app's default.
  double arabicScale = 1.0;

  /// Overall text size. Null follows the phone's own setting.
  double? textScale;

  /// Light, dark, or following the phone.
  ThemeMode themeMode = ThemeMode.system;

  /// Extra space between letters and words of Latin text: 0 normal, 1 wider, 2 widest.
  /// Arabic is never spaced, because its letters join.
  int spacing = 0;

  /// Screens change without sliding or zooming.
  bool calmMotion = false;

  /// Lessons are shown in short steps with Next and Back, instead of one long page.
  bool lessonSteps = false;

  /// Whether a beginner has been offered "Lessons in steps" once already.
  bool stepsOffered = false;

  static const spacingLevels = 3;

  /// Extra letter and word spacing, in logical pixels, for a spacing level. The widest
  /// is about the WCAG 1.4.12 amounts (0.12 em letters, 0.16 em words) at body size.
  static ({double letter, double word}) spacingFor(int level) =>
      switch (level) {
        1 => (letter: 0.9, word: 2.4),
        2 => (letter: 1.8, word: 4.8),
        _ => (letter: 0.0, word: 0.0),
      };

  /// Whether this phone was recognised as having an OLED screen.
  bool oledScreen = false;

  /// The learner's own choice for [trueBlack]. Null until they touch the switch.
  bool? _blackChoice;

  /// In dark mode, a true black background instead of the soft dark one. On by itself on an
  /// OLED screen; the learner's own choice always wins.
  bool get trueBlack => _blackChoice ?? oledScreen;

  /// The look of the whole app. Testers can try another one while the choice is open.
  AppLook look = AppLook.standard;

  /// The colours that dark mode uses.
  AppColors get darkColors => trueBlack ? look.black : look.dark;

  static const minArabic = 0.8;
  static const maxArabic = 1.6;
  static const minText = 0.85;
  static const maxText = 1.5;

  static const _arabicKey = 'reading.arabicScale';
  static const _textKey = 'reading.textScale';
  static const _modeKey = 'reading.themeMode';
  static const _spacingKey = 'reading.spacing';
  static const _calmKey = 'reading.calmMotion';
  static const _stepsKey = 'reading.lessonSteps';
  static const _offeredKey = 'reading.stepsOffered';
  static const _blackKey = 'reading.trueBlack';
  static const _lookKey = 'reading.look';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    arabicScale = (p.getDouble(_arabicKey) ?? 1.0).clamp(minArabic, maxArabic);
    final t = p.getDouble(_textKey);
    textScale = t?.clamp(minText, maxText);
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == p.getString(_modeKey),
      orElse: () => ThemeMode.system,
    );
    spacing = (p.getInt(_spacingKey) ?? 0).clamp(0, spacingLevels - 1);
    calmMotion = p.getBool(_calmKey) ?? false;
    lessonSteps = p.getBool(_stepsKey) ?? false;
    stepsOffered = p.getBool(_offeredKey) ?? false;
    _blackChoice = p.getBool(_blackKey);
    // Only testers have the page to switch back on, so nobody else can be left in a trial look.
    final trying = currentBuild == 0 || await UpdateService.testBuildsEnabled();
    look = trying ? AppLook.byId(p.getString(_lookKey)) : AppLook.standard;
    oledScreen = (await PhoneScreen.detect()).isOled;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_modeKey, mode.name);
  }

  Future<void> setSpacing(int level) async {
    spacing = level.clamp(0, spacingLevels - 1);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(_spacingKey, spacing);
  }

  Future<void> setCalmMotion(bool value) async {
    calmMotion = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_calmKey, value);
  }

  /// Records that the offer was answered, so it is never shown again.
  Future<void> markStepsOffered() async {
    stepsOffered = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_offeredKey, true);
  }

  Future<void> setLessonSteps(bool value) async {
    lessonSteps = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_stepsKey, value);
  }

  Future<void> setLook(AppLook value) async {
    look = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_lookKey, value.id);
  }

  Future<void> setTrueBlack(bool value) async {
    _blackChoice = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_blackKey, value);
  }

  Future<void> setArabicScale(double value) async {
    arabicScale = value.clamp(minArabic, maxArabic);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_arabicKey, arabicScale);
  }

  Future<void> setTextScale(double? value) async {
    textScale = value?.clamp(minText, maxText);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    if (textScale == null) {
      await p.remove(_textKey);
    } else {
      await p.setDouble(_textKey, textScale!);
    }
  }

  Future<void> reset() async {
    arabicScale = 1.0;
    textScale = null;
    spacing = 0;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_arabicKey);
    await p.remove(_textKey);
    await p.remove(_spacingKey);
  }
}

/// Makes the reading preferences available to every screen.
class ReadingScope extends InheritedNotifier<ReadingPrefs> {
  const ReadingScope({
    super.key,
    required ReadingPrefs prefs,
    required super.child,
  }) : super(notifier: prefs);

  /// The preferences, or null outside the app (for example in a widget test that
  /// builds one block on its own). Callers then use the defaults.
  static ReadingPrefs? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReadingScope>()?.notifier;

  static ReadingPrefs of(BuildContext context) => maybeOf(context)!;
}

/// An Arabic font size scaled by the learner's Arabic size setting.
double arabicSize(BuildContext context, double base) =>
    base * (ReadingScope.maybeOf(context)?.arabicScale ?? 1.0);
