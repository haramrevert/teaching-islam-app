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
    this.isBlack = false,
    this.accent = const Color(0xFF7E22CE),
    this.onAccent = Colors.white,
    this.accentTint,
    this.accentLine,
    this.plainPages = false,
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

  /// Dark mode with a true black page, for OLED and AMOLED screens, where a black pixel is
  /// switched off. Text is a little dimmer than in [dark], because bright text on pure black
  /// seems to glow.
  static const black = AppColors(
    canvas: Colors.black,
    card: Color(0xFF111419),
    ink: Color(0xFFD9DDE4),
    body: Color(0xFFBFC6D2),
    muted: Color(0xFF9AA4B4),
    line: Color(0xFF2A303B),
    subtle: Color(0xFF1A1E26),
    link: Color(0xFF93B4FF),
    isDark: true,
    isBlack: true,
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

  /// True black instead of the soft dark. Only ever true together with [isDark].
  final bool isBlack;

  /// The colour of the one thing to do next, and of progress. Text on it is [onAccent].
  final Color accent;
  final Color onAccent;

  /// A panel and a border in the accent colour. Null derives them from [accent].
  final Color? accentTint;
  final Color? accentLine;

  /// Subject pages use [canvas] instead of the subject's tint, so a look keeps its own ground.
  final bool plainPages;

  Color get accentPanel => accentTint ?? tint(accent, const Color(0xFFF3E8FD));
  Color get accentBorder => accentLine ?? tint(accent, const Color(0xFFE9D5FF));

  /// The accent for text and icons, readable on cards and on [accentPanel].
  Color get accentInk =>
      plainPages ? accent : readable(accent, const Color(0xFFF3E8FD));

  /// [color] as a filled bar or button with white text on it.
  Color solid(Color color) => readableOn([Colors.white], color);

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? AppColors.light;

  /// A tinted panel for an accent colour: [lightTint] in light mode, a dark wash of [accent]
  /// in dark mode.
  Color tint(Color accent, Color lightTint) => isDark
      ? Color.alphaBlend(accent.withValues(alpha: 0.22), card)
      : lightTint;

  /// The background of a whole page about a subject. In light mode its tint. In dark mode a
  /// hint of [accent], fainter than a [tint], so the page stays dark and cards stand out from
  /// it. In true black mode pure black, so that most of the screen is switched off.
  Color page(Color accent, Color lightTint) => isBlack || plainPages
      ? canvas
      : isDark
      ? Color.alphaBlend(accent.withValues(alpha: 0.06), canvas)
      : lightTint;

  /// The bar at the top of a subject's pages, for white text on it. A deeper shade of
  /// [accent] in dark mode, where the full colour is a bright band in a dark room.
  Color bar(Color accent) => isDark
      ? Color.alphaBlend(accent.withValues(alpha: isBlack ? 0.45 : 0.6), canvas)
      : accent;

  /// A thin layer of [accent] on a card, as behind the question above the schools' positions.
  Color wash(Color accent) =>
      Color.alphaBlend(accent.withValues(alpha: 0.14), card);

  /// [accent] adjusted so text in it stays readable (4.5:1) on cards and tints.
  Color readable(Color accent, [Color? lightTint]) => isDark
      ? _lightenOn([
          card,
          canvas,
          page(accent, lightTint ?? card),
          tint(accent, lightTint ?? card),
          if (plainPages) wash(accent),
        ], accent)
      : readableOn([
          card,
          ?lightTint,
          if (plainPages) ...[canvas, wash(accent)],
        ], accent);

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
  /// The background of a panel in the subject's colour.
  Color tintIn(BuildContext context) => AppColors.of(context).tint(color, tint);

  /// The background of the subject's pages.
  Color pageIn(BuildContext context) => AppColors.of(context).page(color, tint);

  /// The bar at the top of the subject's pages.
  Color barIn(BuildContext context) => AppColors.of(context).bar(color);

  /// The subject colour for text and icons, readable on its tint and on cards.
  Color inkIn(BuildContext context) {
    final c = AppColors.of(context);
    return c.isDark || c.plainPages ? c.readable(color, tint) : ink;
  }
}
