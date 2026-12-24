import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum IconGroup {
  mixed('Star and book'),
  traditional('Traditional'),
  study('Study');

  const IconGroup(this.title);
  final String title;
}

/// One picture the learner can put on their home screen. Drawn by tool/build_icons.py,
/// which uses the same [id].
class AppIcon {
  const AppIcon(this.id, this.name, this.group, {this.branchTests = 0});

  final String id;
  final String name;
  final IconGroup group;

  /// How many branch tests must be passed to earn this icon. 0: free from the start.
  final int branchTests;

  String get asset => 'assets/icons/$id.png';

  /// The last part of the icon's entry name in AndroidManifest.xml.
  String get entry => this == defaultIcon ? 'MainActivity' : id;
}

const defaultIcon = AppIcon('star_book', 'Night blue', IconGroup.mixed);

/// Every icon, in the order they are shown.
const appIcons = [
  defaultIcon,
  AppIcon('star_book_green', 'Green', IconGroup.mixed),
  AppIcon('star_book_light', 'Light', IconGroup.mixed),
  AppIcon('golden_star_book', 'Gold', IconGroup.mixed, branchTests: 3),
  AppIcon('woven_star', 'Woven star', IconGroup.traditional),
  AppIcon('arch', 'Arch', IconGroup.traditional),
  AppIcon('reed_pen', 'Reed pen', IconGroup.traditional),
  AppIcon('lamp', 'Lamp', IconGroup.traditional, branchTests: 1),
  AppIcon('sunburst', 'Sunburst', IconGroup.traditional, branchTests: 6),
  AppIcon('open_book', 'Open book', IconGroup.study),
  AppIcon('many_subjects', 'Many subjects', IconGroup.study),
  AppIcon('learning_path', 'Learning path', IconGroup.study),
];

/// Reads and switches the icon through Android. Which icon is on is kept by Android
/// itself, so nothing here can disagree with what the home screen shows.
abstract final class AppIconService {
  static const _channel = MethodChannel('org.teachingislam/icon');
  static const _earnedKey = 'icons.branchTests';

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The icon in use, or null if Android did not say.
  static Future<AppIcon?> current() async {
    try {
      final entry = await _channel.invokeMethod<String>('current');
      for (final i in appIcons) {
        if (i.entry == entry) return i;
      }
    } on PlatformException {
      // Shown as "no icon marked"; choosing one still works.
    } on MissingPluginException {
      // The same.
    }
    return null;
  }

  /// Returns whether the app stays open. Android 9 and older close an app shortly after
  /// the icon it was opened with is switched off.
  static Future<bool> choose(AppIcon icon) async =>
      await _channel.invokeMethod<bool>('set', {'entry': icon.entry}) ?? true;

  /// The highest number of passed branch tests ever seen: an earned icon stays earned,
  /// also after "Start over".
  static Future<int> bestBranchTests(int now) async {
    final p = await SharedPreferences.getInstance();
    final before = p.getInt(_earnedKey) ?? 0;
    if (now > before) await p.setInt(_earnedKey, now);
    return math.max(now, before);
  }
}
