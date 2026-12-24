import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/experiments/experiment.dart';
import 'package:teaching_islam/features/reading/reading_prefs.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/theme/app_colors.dart';
import 'package:teaching_islam/theme/app_look.dart';

import 'dark_mode_test.dart' show contrast;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Iterable<(String, AppColors)> palettes() => [
    for (final l in AppLook.all)
      for (final c in [l.light, l.dark, l.black])
        ('${l.id}, dark=${c.isDark}, black=${c.isBlack}', c),
  ];

  void readable(Color text, Color on, String reason) =>
      expect(contrast(text, on), greaterThanOrEqualTo(4.5), reason: reason);

  test('text is readable in every look and mode', () {
    for (final (name, c) in palettes()) {
      for (final bg in [c.canvas, c.card, c.subtle]) {
        for (final text in [c.ink, c.body, c.muted]) {
          readable(text, bg, name);
        }
      }
      for (final text in [c.ink, c.muted, c.accentInk]) {
        readable(text, c.accentPanel, '$name, accent panel');
      }
      readable(c.accentInk, c.card, '$name, accent on a card');
      readable(c.link, c.card, '$name, link');
      readable(c.onAccent, c.accent, '$name, button');
      readable(
        Color.lerp(c.onAccent, c.accent, 0.1)!,
        c.accent,
        '$name, small text on the next step',
      );
      readable(Colors.white, c.solid(c.accent), '$name, review button');
      readable(Colors.white, c.bar(c.solid(c.accent)), '$name, review bar');
    }
  });

  test('subject colours are readable in every look and mode', () async {
    final content = ContentRepository();
    await content.load();
    for (final (name, c) in palettes()) {
      for (final s in content.sections) {
        final reason = '$name, ${s.id}';
        final page = c.page(s.color, s.tint), tint = c.tint(s.color, s.tint);
        for (final bg in [page, tint]) {
          readable(c.ink, bg, reason);
          readable(c.muted, bg, reason);
        }
        if (c.isDark || c.plainPages) {
          for (final bg in [
            page,
            tint,
            c.card,
            if (c.plainPages) c.wash(s.color),
          ]) {
            readable(c.readable(s.color, s.tint), bg, reason);
          }
        }
        readable(Colors.white, c.bar(s.color), '$reason, bar');
      }
    }
  });

  test('the usual look is what the app had before there were looks', () {
    expect(AppLook.standard.light, AppColors.light);
    expect(AppLook.standard.dark, AppColors.dark);
    expect(AppLook.standard.black, AppColors.black);
    expect(AppColors.light.accent, const Color(0xFF7E22CE));
    expect(AppColors.light.accentPanel, const Color(0xFFF3E8FD));
    expect(AppColors.light.accentBorder, const Color(0xFFE9D5FF));
    const style = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
    expect(AppLook.standard.title(style), style);
    expect(AppLook.standard.round(14), BorderRadius.circular(14));
    final theme = appTheme(AppColors.light);
    expect(theme.appBarTheme.titleTextStyle, isNull);
    expect(theme.filledButtonTheme.style, isNull);
  });

  test('the testers are asked about every look, under its own id', () async {
    final e = (await loadExperiments()).firstWhere((e) => e.id == 'app-looks');
    expect(
      [for (final v in e.variants) v.id],
      [for (final l in AppLook.all.skip(1)) l.id],
    );
  });

  test('every typeface of a look is in the app', () async {
    final pubspec = await File('pubspec.yaml').readAsString();
    for (final l in AppLook.all.skip(1)) {
      for (final f in [l.bodyFont, ?l.headFont]) {
        expect(pubspec, contains('- family: $f\n'));
      }
    }
    for (final m in RegExp(r'asset: (\S+\.ttf)').allMatches(pubspec)) {
      expect(File(m[1]!).existsSync(), isTrue, reason: m[1]);
    }
    expect(
      await rootBundle.loadString('assets/fonts/looks/OFL.txt'),
      contains('SIL OPEN FONT LICENSE'),
    );
  });

  test('the look is saved, and an unknown one becomes the usual one', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReadingPrefs();
    await prefs.load();
    expect(prefs.look, AppLook.standard);
    await prefs.setLook(AppLook.desert);
    final again = ReadingPrefs();
    await again.load();
    expect(again.look, AppLook.desert);
    expect(again.darkColors, AppLook.desert.dark);

    SharedPreferences.setMockInitialValues({'reading.look': 'gone'});
    await again.load();
    expect(again.look, AppLook.standard);
  });
}
