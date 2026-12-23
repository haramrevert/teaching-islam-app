import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/reading/phone_screen.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/theme/app_colors.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('neutral text is readable in every mode', () {
    for (final c in [AppColors.light, AppColors.dark, AppColors.black]) {
      for (final bg in [c.canvas, c.card, c.subtle]) {
        expect(
          contrast(c.ink, bg),
          greaterThanOrEqualTo(7),
          reason: 'ink, dark=${c.isDark}',
        );
        expect(
          contrast(c.muted, bg),
          greaterThanOrEqualTo(4.5),
          reason: 'muted, dark=${c.isDark}',
        );
      }
    }
  });

  test(
    'every subject colour stays readable on cards and its tint in dark mode',
    () async {
      final content = ContentRepository();
      await content.load();
      for (final c in [AppColors.dark, AppColors.black]) {
        for (final s in content.sections) {
          final reason = '${s.id}, black=${c.isBlack}';
          final text = c.readable(s.color, s.tint);
          final tint = c.tint(s.color, s.tint);
          final page = c.page(s.color, s.tint);
          for (final bg in [c.card, tint, page]) {
            expect(
              contrast(text, bg),
              greaterThanOrEqualTo(4.5),
              reason: reason,
            );
          }
          for (final bg in [tint, page]) {
            for (final neutral in [c.ink, c.body, c.muted]) {
              expect(
                contrast(neutral, bg),
                greaterThanOrEqualTo(4.5),
                reason: reason,
              );
            }
          }
        }
      }
    },
  );

  test('white text is readable on every subject bar', () async {
    final content = ContentRepository();
    await content.load();
    for (final c in [AppColors.light, AppColors.dark, AppColors.black]) {
      for (final s in content.sections) {
        expect(
          contrast(Colors.white, c.bar(s.color)),
          greaterThanOrEqualTo(4.5),
          reason: '${s.id}, dark=${c.isDark}, black=${c.isBlack}',
        );
      }
    }
  });

  test('true black switches the page off, soft dark does not', () {
    const accent = Color(0xFF7E22CE), tint = Color(0xFFF3E8FD);
    expect(AppColors.black.canvas, const Color(0xFF000000));
    expect(AppColors.black.page(accent, tint), const Color(0xFF000000));
    expect(AppColors.dark.page(accent, tint), isNot(const Color(0xFF000000)));
    expect(AppColors.light.page(accent, tint), tint);
  });

  test(
    'true black is off on an unknown screen, and the choice is saved',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = ReadingPrefs();
      await prefs.load();
      expect(prefs.trueBlack, isFalse);
      expect(prefs.darkColors, AppColors.dark);
      await prefs.setTrueBlack(true);
      final again = ReadingPrefs();
      await again.load();
      expect(again.darkColors, AppColors.black);
    },
  );

  test(
    'an OLED phone starts in true black, unless the learner chose',
    () async {
      const channel = MethodChannel('org.teachingislam/device');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => {
          'manufacturer': 'samsung',
          'model': 'SM-S921B',
          'alwaysOn': false,
        },
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      SharedPreferences.setMockInitialValues({});
      final prefs = ReadingPrefs();
      await prefs.load();
      expect(prefs.trueBlack, isTrue);
      await prefs.setTrueBlack(false);
      final again = ReadingPrefs();
      await again.load();
      expect(again.oledScreen, isTrue);
      expect(again.trueBlack, isFalse);
    },
  );

  test('phones are recognised by maker, model and always-on display', () {
    bool oled(String maker, String model, {bool alwaysOn = false}) =>
        PhoneScreen(
          manufacturer: maker,
          model: model,
          alwaysOn: alwaysOn,
        ).isOled;
    expect(oled('Google', 'Pixel 8a'), isTrue);
    expect(oled('Google', 'Pixel 4a (5G)'), isTrue);
    expect(oled('Google', 'Pixel Tablet'), isFalse);
    expect(oled('Google', 'Pixel C'), isFalse);
    expect(oled('samsung', 'SM-S918B'), isTrue);
    expect(oled('samsung', 'SM-F741B'), isTrue);
    expect(oled('samsung', 'SM-A325F'), isTrue, reason: 'A32');
    expect(oled('samsung', 'SM-A326B'), isFalse, reason: 'A32 5G is LCD');
    expect(oled('samsung', 'SM-A146P'), isFalse, reason: 'A14 5G is LCD');
    expect(oled('Xiaomi', 'unknown', alwaysOn: true), isTrue);
    expect(oled('Xiaomi', 'unknown'), isFalse);
    expect(const PhoneScreen().isOled, isFalse);
  });

  test('the appearance choice is saved', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReadingPrefs();
    await prefs.load();
    expect(prefs.themeMode, ThemeMode.system);
    await prefs.setThemeMode(ThemeMode.dark);
    final again = ReadingPrefs();
    await again.load();
    expect(again.themeMode, ThemeMode.dark);
  });
}
