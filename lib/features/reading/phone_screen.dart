import 'package:flutter/services.dart';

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

  /// True only when the phone is recognised as OLED. False means LCD or unknown.
  bool get isOled {
    switch (manufacturer.toLowerCase()) {
      case 'google':
        // Every Pixel phone so far is OLED; the tablets and laptops are not.
        return model.startsWith('Pixel') && !_pixelNotPhone.hasMatch(model);
      case 'samsung':
        final code = _samsungCode.firstMatch(model)?.group(1);
        if (code == null) return alwaysOn;
        // Folding screens (F7.., F9..) are always OLED.
        return code.startsWith(RegExp('F[79]')) ||
            _samsungOled.contains(code) ||
            alwaysOn;
      default:
        return alwaysOn;
    }
  }

  static final _pixelNotPhone = RegExp(r'^Pixel (Tablet|C|Slate)\b|^Pixelbook');
  static final _samsungCode = RegExp(r'^SM-([A-Z]\d{3})');

  /// Samsung codes with an OLED screen. Codes are from Google Play's list of supported
  /// devices; screens from Samsung and published specifications (December 2026). A 4G and a
  /// 5G phone of the same name can differ: the A32 is OLED, the A32 5G is LCD. A phone that
  /// is missing here still counts as OLED if Android reports [alwaysOn].
  static const _samsungOled = {
    // Galaxy S8 to S26, with the FE and Lite versions
    ...{'G950', 'G955', 'G960', 'G965', 'G970', 'G973', 'G975', 'G977'},
    ...{'G770', 'G980', 'G981', 'G985', 'G986', 'G988', 'G780', 'G781'},
    ...{'G990', 'G991', 'G996', 'G998', 'S901', 'S906', 'S908'},
    ...{'S911', 'S916', 'S918', 'S711', 'S921', 'S926', 'S928', 'S721'},
    ...{'S931', 'S936', 'S937', 'S938', 'S942', 'S947', 'S948'},
    // Galaxy Note8 to Note20
    ...{'N950', 'N960', 'N970', 'N971', 'N975', 'N976', 'N770'},
    ...{'N980', 'N981', 'N985', 'N986'},
    // Galaxy A
    ...{'A155', 'A156', 'A165', 'A166', 'A175', 'A176'},
    ...{'A225', 'A245', 'A253', 'A256', 'A266', 'A276'},
    ...{'A315', 'A325', 'A336', 'A346', 'A356', 'A366', 'A376', 'A426'},
    ...{'A505', 'A515', 'A526', 'A528', 'A536', 'A546', 'A556', 'A566', 'A576'},
    ...{'A715', 'A725'},
  };
}
