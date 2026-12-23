import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import 'phone_screen.dart';

/// How the learner likes to read: Arabic size and overall text size. Saved on the device.
class ReadingPrefs extends ChangeNotifier {
  /// Multiplies every Arabic font size. 1.0 is the app's default.
  double arabicScale = 1.0;

  /// Overall text size. Null follows the phone's own setting.
  double? textScale;

  /// Light, dark, or following the phone.
  ThemeMode themeMode = ThemeMode.system;

  /// Whether this phone was recognised as having an OLED screen.
  bool oledScreen = false;

  /// The learner's own choice for [trueBlack]. Null until they touch the switch.
  bool? _blackChoice;

  /// In dark mode, a true black background instead of the soft dark one. On by itself on an
  /// OLED screen; the learner's own choice always wins.
  bool get trueBlack => _blackChoice ?? oledScreen;

  /// The colours that dark mode uses.
  AppColors get darkColors => trueBlack ? AppColors.black : AppColors.dark;

  static const minArabic = 0.8;
  static const maxArabic = 1.6;
  static const minText = 0.85;
  static const maxText = 1.5;

  static const _arabicKey = 'reading.arabicScale';
  static const _textKey = 'reading.textScale';
  static const _modeKey = 'reading.themeMode';
  static const _blackKey = 'reading.trueBlack';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    arabicScale = (p.getDouble(_arabicKey) ?? 1.0).clamp(minArabic, maxArabic);
    final t = p.getDouble(_textKey);
    textScale = t?.clamp(minText, maxText);
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == p.getString(_modeKey),
      orElse: () => ThemeMode.system,
    );
    _blackChoice = p.getBool(_blackKey);
    oledScreen = (await PhoneScreen.detect()).isOled;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_modeKey, mode.name);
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
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_arabicKey);
    await p.remove(_textKey);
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
