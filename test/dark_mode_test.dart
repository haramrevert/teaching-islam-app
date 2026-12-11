import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/theme/app_colors.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('neutral text is readable in both modes', () {
    for (final c in [AppColors.light, AppColors.dark]) {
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
      const c = AppColors.dark;
      for (final s in content.sections) {
        final text = c.readable(s.color, s.tint);
        expect(contrast(text, c.card), greaterThanOrEqualTo(4.5), reason: s.id);
        expect(
          contrast(text, c.tint(s.color, s.tint)),
          greaterThanOrEqualTo(4.5),
          reason: s.id,
        );
      }
    },
  );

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
