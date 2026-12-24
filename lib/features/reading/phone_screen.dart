import 'package:flutter/services.dart';

import 'screen_list.dart';

/// What the phone says about itself, to guess whether its screen is OLED (AMOLED is a kind
/// of OLED). Android has no direct question for this. Read on the phone, never sent anywhere.
class PhoneScreen {
  const PhoneScreen({
    this.manufacturer = '',
    this.model = '',
    this.alwaysOn = false,
  });

  static const _channel = MethodChannel('org.teachingislam/device');

  final String manufacturer;

  /// The model code, such as "SM-S921B" for a Galaxy S24.
  final String model;

  /// Android's own setting that this phone can show the time on a sleeping screen. Phone
  /// makers switch it on for OLED, because an LCD would need its whole backlight for that.
  final bool alwaysOn;

  /// Asks Android. Where there is no answer (web, tests), the screen counts as unknown.
  static Future<PhoneScreen> detect() async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('screen');
      return PhoneScreen(
        manufacturer: m?['manufacturer'] as String? ?? '',
        model: m?['model'] as String? ?? '',
        alwaysOn: m?['alwaysOn'] as bool? ?? false,
      );
    } on MissingPluginException {
      return const PhoneScreen();
    } on PlatformException {
      return const PhoneScreen();
    }
  }

  /// True only when the phone is recognised as OLED. False means LCD or unknown. What [list]
  /// says about the model counts more than [alwaysOn].
  bool isOled(ScreenList list) => list.isOled(manufacturer, model) ?? alwaysOn;
}
