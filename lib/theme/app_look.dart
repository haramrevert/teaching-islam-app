import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// What My path begins with. The drawings are in `lib/features/start/`.
enum StartPicture { none, map, columns, star, medallion, dunes }

/// A look for the whole app: its colours, typefaces and corners. Everything that differs from
/// one look to the next is in this file. Read the current one with `AppLook.of(context)`.
///
/// Learners choose one under Settings > Reading. New learners start with [standard] until
/// the owner has decided which one it should be (testers' question "app-looks").
@immutable
class AppLook extends ThemeExtension<AppLook> {
  const AppLook._({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
    required this.black,
    this.bodyFont,
    this.headFont,
    this.headWeight = FontWeight.w700,
    this.corner,
    this.letterGap = 1,
    this.startPicture = StartPicture.none,
  });

  /// The look the app starts with.
  static const standard = AppLook._(
    id: 'standard',
    name: 'Classic',
    light: AppColors.light,
    dark: AppColors.dark,
    black: AppColors.black,
  );

  static final graph = AppLook._(
    id: 'graph',
    name: 'Graph',
    startPicture: StartPicture.map,
    bodyFont: 'Commissioner',
    corner: 6,
    light: _light(
      0xFFFFFFFF,
      0xFFF1F5F6,
      0xFF0D1B24,
      0xFF4D5F6A,
      0xFFD0D9DD,
      0xFF00727A,
    ),
    dark: _dark(
      0xFF07161F,
      0xFF10242F,
      0xFFEDF4F6,
      0xFF9FB2BB,
      0xFF28404C,
      0xFF1FCFD0,
    ),
    black: _black(0xFF0B171D, 0xFFD9E2E5, 0xFF91A3AB, 0xFF22343D, 0xFF1CBCBE),
  );

  static final ledger = AppLook._(
    id: 'ledger',
    name: 'Ledger',
    startPicture: StartPicture.columns,
    bodyFont: 'LibreFranklin',
    corner: 0,
    light: _light(
      0xFFFFFFFF,
      0xFFFFFFFF,
      0xFF101114,
      0xFF565A63,
      0xFFC9CCD2,
      0xFF101114,
    ),
    dark: _dark(
      0xFF1B1C1F,
      0xFF1B1C1F,
      0xFFF0F0EE,
      0xFFADAFB3,
      0xFF45474D,
      0xFFF0F0EE,
    ),
    black: _black(0xFF000000, 0xFFDEDEDB, 0xFF9FA1A6, 0xFF36383D, 0xFFDEDEDB),
  );

  static final geometric = AppLook._(
    id: 'geometric',
    name: 'Geometric',
    startPicture: StartPicture.star,
    letterGap: 0.5,
    bodyFont: 'Lexend',
    headWeight: FontWeight.w400,
    corner: 24,
    light: _light(
      0xFFF4F8F6,
      0xFFFFFFFF,
      0xFF0D2B28,
      0xFF4A645F,
      0xFFC6D6D1,
      0xFF0F5C55,
    ),
    dark: _dark(
      0xFF0D2523,
      0xFF143230,
      0xFFE6F2EE,
      0xFFA0BDB6,
      0xFF2C514C,
      0xFF8ED6C6,
    ),
    black: _black(0xFF0C1A18, 0xFFD3E2DD, 0xFF93ADA7, 0xFF23403C, 0xFF82C9B9),
  );

  static final manuscript = AppLook._(
    id: 'manuscript',
    name: 'Manuscript',
    startPicture: StartPicture.medallion,
    bodyFont: 'SourceSerif4',
    headFont: 'EBGaramond',
    headWeight: FontWeight.w500,
    corner: 2,
    light: _light(
      0xFFFFFFFF,
      0xFFF5F6FA,
      0xFF14203F,
      0xFF525C78,
      0xFFD3D8E4,
      0xFF1D3F94,
    ),
    dark: _dark(
      0xFF111A35,
      0xFF18244A,
      0xFFEFE9D9,
      0xFFB0B5C9,
      0xFF36426C,
      0xFFD9B04F,
    ),
    black: _black(0xFF0E1428, 0xFFDDD7C7, 0xFFA0A5B8, 0xFF2A3354, 0xFFCDA549),
  );

  static final desert = AppLook._(
    id: 'desert',
    name: 'Desert',
    startPicture: StartPicture.dunes,
    bodyFont: 'WorkSans',
    headWeight: FontWeight.w400,
    corner: 8,
    light: _light(
      0xFFF3E3CD,
      0xFFFAF1E3,
      0xFF3B2113,
      0xFF6D4C39,
      0xFFD9C0A2,
      0xFF8C3F1D,
    ),
    dark: _dark(
      0xFF2A1C17,
      0xFF38261F,
      0xFFF5E6D3,
      0xFFC9AD97,
      0xFF5A4034,
      0xFFEEB083,
    ),
    black: _black(0xFF17100C, 0xFFE4D5C3, 0xFFB39A86, 0xFF3D2C24, 0xFFDFA277),
  );

  static final all = [standard, graph, ledger, geometric, manuscript, desert];

  /// The look saved under [id]; [standard] if there is none, or it no longer exists.
  static AppLook byId(String? id) =>
      all.firstWhere((l) => l.id == id, orElse: () => standard);

  final String id;

  /// What learners see in Settings > Reading.
  final String name;
  final AppColors light;
  final AppColors dark;
  final AppColors black;

  /// The typeface of all text. Null is the phone's own. Every one here has all letters used
  /// in transliteration, such as ḥ, ṣ and ʿ.
  final String? bodyFont;

  /// The typeface of titles, if it is another one.
  final String? headFont;
  final FontWeight headWeight;

  /// How round buttons, cards and chips are. Null keeps Flutter's own shapes.
  final double? corner;

  /// How much of the learner's extra letter spacing is added. Lexend is drawn wide and widely
  /// spaced already, for easier reading.
  final double letterGap;

  /// What My path begins with.
  final StartPicture startPicture;

  static AppLook of(BuildContext context) =>
      Theme.of(context).extension<AppLook>() ?? standard;

  /// The corners of a card or panel that has [usual] in the standard look.
  BorderRadius round(double usual) => BorderRadius.circular(corner ?? usual);

  /// [style] as a title in this look.
  TextStyle title(TextStyle style) => this == standard
      ? style
      : style.copyWith(
          fontFamily: headFont ?? bodyFont,
          fontWeight: headWeight,
          // Garamond is drawn small; this brings it to the size of the others.
          fontSize: headFont == null ? null : (style.fontSize ?? 18) * 1.15,
        );

  @override
  AppLook copyWith() => this;

  @override
  AppLook lerp(ThemeExtension<AppLook>? other, double t) =>
      other is AppLook && t >= 0.5 ? other : this;

  static AppColors _light(
    int page,
    int card,
    int ink,
    int note,
    int line,
    int accent,
  ) => _colors(page, card, ink, note, line, accent, Brightness.light);

  static AppColors _dark(
    int page,
    int card,
    int ink,
    int note,
    int line,
    int accent,
  ) => _colors(page, card, ink, note, line, accent, Brightness.dark);

  static AppColors _black(int card, int ink, int note, int line, int accent) =>
      _colors(
        0xFF000000,
        card,
        ink,
        note,
        line,
        accent,
        Brightness.dark,
        isBlack: true,
      );

  static AppColors _colors(
    int page,
    int card,
    int ink,
    int note,
    int line,
    int accent,
    Brightness brightness, {
    bool isBlack = false,
  }) {
    final isDark = brightness == Brightness.dark;
    Color blend(int top, double a, int under) =>
        Color.alphaBlend(Color(top).withValues(alpha: a), Color(under));
    return AppColors(
      canvas: Color(page),
      card: Color(card),
      ink: Color(ink),
      body: blend(ink, 0.8, card),
      muted: Color(note),
      line: Color(line),
      subtle: blend(ink, 0.05, card),
      link: Color(accent),
      isDark: isDark,
      isBlack: isBlack,
      accent: Color(accent),
      onAccent: isDark ? Color(page) : Colors.white,
      accentTint: blend(accent, isDark ? 0.14 : 0.1, card),
      accentLine: blend(accent, isDark ? 0.4 : 0.3, card),
      plainPages: true,
    );
  }
}
