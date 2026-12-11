import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the learner likes to read: Arabic size and overall text size. Saved on the device.
class ReadingPrefs extends ChangeNotifier {
  /// Multiplies every Arabic font size. 1.0 is the app's default.
  double arabicScale = 1.0;

  /// Overall text size. Null follows the phone's own setting.
  double? textScale;

  static const minArabic = 0.8;
  static const maxArabic = 1.6;
  static const minText = 0.85;
  static const maxText = 1.5;

  static const _arabicKey = 'reading.arabicScale';
  static const _textKey = 'reading.textScale';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    arabicScale = (p.getDouble(_arabicKey) ?? 1.0).clamp(minArabic, maxArabic);
    final t = p.getDouble(_textKey);
    textScale = t?.clamp(minText, maxText);
    notifyListeners();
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
