import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How strict the app's presentation is: sounds, pictures and celebrations. The
/// lessons are the same for everyone; only how the app looks and sounds changes.
/// Saved on the device only.
class PresentationPrefs extends ChangeNotifier {
  /// Only natural sounds (a pen, a page, a tile), nothing like a musical instrument.
  bool noMusic = false;

  /// No pictures of people or animals: patterns, plants and objects only.
  bool noLivingImages = false;

  /// No confetti or bursts when something is done; a plain line instead.
  bool quietCelebrations = false;

  /// Whether the learner, or the starting questions, have set these yet. The
  /// Muslim preset is applied only while this is false, so a choice is never undone.
  bool configured = false;

  /// Whether any feature reads each choice yet. A switch, and the line at first
  /// launch, only show once a feature uses it: set the flag to true here in the
  /// same pull request as the feature (sounds read [noMusic], pictures read
  /// [noLivingImages], celebrations read [quietCelebrations]).
  static bool musicInUse = true;
  static bool imagesInUse = false;
  static bool celebrationsInUse = false;

  /// True when at least one choice changes something in the app.
  static bool get anyInUse => musicInUse || imagesInUse || celebrationsInUse;

  /// Names what the choices in use are about, such as "music and celebrations".
  static String get topics {
    final names = [
      if (musicInUse) 'music',
      if (imagesInUse) 'pictures of living beings',
      if (celebrationsInUse) 'celebrations',
    ];
    if (names.length < 2) return names.join();
    return '${names.take(names.length - 1).join(', ')} and ${names.last}';
  }

  static const _musicKey = 'presentation.noMusic';
  static const _imagesKey = 'presentation.noLivingImages';
  static const _quietKey = 'presentation.quietCelebrations';
  static const _configuredKey = 'presentation.configured';

  /// True when any of the stricter choices is on.
  bool get anyOn => noMusic || noLivingImages || quietCelebrations;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    noMusic = p.getBool(_musicKey) ?? false;
    noLivingImages = p.getBool(_imagesKey) ?? false;
    quietCelebrations = p.getBool(_quietKey) ?? false;
    configured = p.getBool(_configuredKey) ?? false;
    notifyListeners();
  }

  /// Turns every stricter choice on, once, for someone who said they are Muslim.
  /// Returns whether it did anything.
  Future<bool> applyMuslimPreset() async {
    if (configured) return false;
    noMusic = noLivingImages = quietCelebrations = true;
    await _save();
    return true;
  }

  Future<void> set({bool? noMusic, bool? noLivingImages, bool? quiet}) async {
    this.noMusic = noMusic ?? this.noMusic;
    this.noLivingImages = noLivingImages ?? this.noLivingImages;
    quietCelebrations = quiet ?? quietCelebrations;
    await _save();
  }

  Future<void> _save() async {
    configured = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_musicKey, noMusic);
    await p.setBool(_imagesKey, noLivingImages);
    await p.setBool(_quietKey, quietCelebrations);
    await p.setBool(_configuredKey, true);
  }
}

/// Makes the presentation choices available to every screen.
class PresentationScope extends InheritedNotifier<PresentationPrefs> {
  const PresentationScope({
    super.key,
    required PresentationPrefs prefs,
    required super.child,
  }) : super(notifier: prefs);

  /// The choices, or null outside the app; callers then allow everything.
  static PresentationPrefs? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PresentationScope>()?.notifier;
}
