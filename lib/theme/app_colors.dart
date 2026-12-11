import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/content.dart';

/// The app's neutral colours, for light and dark mode. Read them with `AppColors.of(context)`
/// inside build methods, so a widget repaints when the phone switches mode.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.card,
    required this.ink,
    required this.body,
    required this.muted,
    required this.line,
    required this.subtle,
    required this.link,
    required this.isDark,
  });

  static const light = AppColors(
    canvas: Color(0xFFF8FAFC),
    card: Colors.white,
    ink: Color(0xFF0F172A),
    body: Color(0xFF334155),
    muted: Color(0xFF475569),
    line: Color(0xFFE2E8F0),
    subtle: Color(0xFFF1F5F9),
    link: Color(0xFF1D4ED8),
    isDark: false,
  );

  static const dark = AppColors(
    canvas: Color(0xFF0E1116),
    card: Color(0xFF181C24),
    ink: Color(0xFFE6E9EF),
    body: Color(0xFFC9D0DB),
    muted: Color(0xFFA0AABA),
    line: Color(0xFF2C3341),
    subtle: Color(0xFF212733),
    link: Color(0xFF93B4FF),
    isDark: true,
  );

  /// Page background.
  final Color canvas;

  /// Cards and panels.
  final Color card;

  /// Main text.
  final Color ink;

  /// Secondary text, such as transliteration.
  final Color body;

  /// Notes and labels.
  final Color muted;

  /// Borders and dividers.
  final Color line;

  /// Quiet fills, such as a quote's background.
  final Color subtle;
  final Color link;
  final bool isDark;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? AppColors.light;

  /// A tinted panel for an accent colour: [lightTint] in light mode, a dark wash of [accent]
  /// in dark mode.
  Color tint(Color accent, Color lightTint) => isDark
      ? Color.alphaBlend(accent.withValues(alpha: 0.22), card)
      : lightTint;

  /// [accent] adjusted so text in it stays readable (4.5:1) on cards and tints.
  Color readable(Color accent, [Color? lightTint]) => isDark
      ? _lightenOn([card, canvas, tint(accent, lightTint ?? card)], accent)
      : readableOn([card, ?lightTint], accent);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      other is AppColors && t >= 0.5 ? other : this;
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Color _lightenOn(List<Color> backgrounds, Color color, {double ratio = 4.6}) {
  var hsl = HSLColor.fromColor(color);
  var c = color;
  while (backgrounds.any((b) => _contrast(c, b) < ratio) &&
      hsl.lightness < 0.98) {
    hsl = hsl.withLightness(math.min(1, hsl.lightness + 0.02));
    c = hsl.toColor();
  }
  return c;
}

/// A subject's colours as they should look in the current mode.
extension SectionColors on Section {
  /// The subject's page and panel background.
  Color tintIn(BuildContext context) => AppColors.of(context).tint(color, tint);

  /// The subject colour for text and icons, readable on its tint and on cards.
  Color inkIn(BuildContext context) {
    final c = AppColors.of(context);
    return c.isDark ? c.readable(color, tint) : ink;
  }
}
