import 'package:flutter/cupertino.dart';

/// iOS-like palette shared by every screen.
///
/// The app deliberately stays close to Apple's grouped-list language:
/// soft grouped backgrounds, white cards, hairline separators and a single
/// blue accent.
class AppColors {
  const AppColors(this.brightness);

  final Brightness brightness;

  bool get isDark => brightness == Brightness.dark;

  Color get background =>
      isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

  Color get card => isDark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);

  Color get cardElevated =>
      isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF7F7FA);

  Color get separator =>
      isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA);

  Color get label => isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

  Color get secondaryLabel =>
      isDark ? const Color(0xFF9A9AA0) : const Color(0xFF6C6C70);

  Color get tertiaryLabel =>
      isDark ? const Color(0xFF636366) : const Color(0xFFAEAEB2);

  Color get accent =>
      isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);

  Color get green => isDark ? const Color(0xFF30D158) : const Color(0xFF34C759);

  Color get orange =>
      isDark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500);

  Color get red => isDark ? const Color(0xFFFF453A) : const Color(0xFFFF3B30);

  Color get purple =>
      isDark ? const Color(0xFFBF5AF2) : const Color(0xFFAF52DE);

  Color get searchField =>
      isDark ? const Color(0xFF1C1C1E) : const Color(0xFFE9E9EB);

  Color get bar => isDark ? const Color(0xE6000000) : const Color(0xF2F9F9F9);

  Color tint(Color color, [double alpha = 0.12]) =>
      color.withValues(alpha: alpha);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => AppColors(CupertinoTheme.brightnessOf(this));
}

/// Geometry tokens shared by every screen.
///
/// Screens used to hard-code dozens of radii (6, 8, 9, 12, 13, 14, 16, 20, 22)
/// which made the interface feel inconsistent. Everything now snaps to this
/// short scale.
class AppRadius {
  const AppRadius._();

  /// Chips, small badges and inline value pills.
  static const double chip = 10;

  /// Inputs, compact buttons, nested surfaces.
  static const double control = 12;

  /// Standard grouped cards.
  static const double card = 16;

  /// Hero cards, headers, empty-state art.
  static const double cardLarge = 20;

  /// Bottom sheets and full-height surfaces.
  static const double sheet = 24;

  /// Fully rounded pills.
  static const double pill = 999;
}

class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Standard horizontal page padding.
  static const EdgeInsets page = EdgeInsets.fromLTRB(lg, sm, lg, xxxl);
  static const EdgeInsets card = EdgeInsets.all(lg);
  static const EdgeInsets row = EdgeInsets.symmetric(
    horizontal: md,
    vertical: 10,
  );
}

/// Text styles for content that is not driven by [CupertinoThemeData].
class AppText {
  const AppText._();

  static const double caption = 11.5;
  static const double footnote = 12.5;
  static const double subhead = 13.5;
  static const double body = 15;
  static const double headline = 17;
  static const double title = 22;
  static const double largeTitle = 30;
}

/// Colour swatches offered by editors for projects, tags and habits.
///
/// Values are stored as hex strings, so the palette stays comparable with the
/// records that already live in the database.
class AppPalette {
  const AppPalette._();

  static const List<String> colors = <String>[
    '#007AFF',
    '#34C759',
    '#AF52DE',
    '#FF9500',
    '#FF3B30',
    '#5856D6',
    '#00C7BE',
    '#FF2D55',
    '#A2845E',
    '#32ADE6',
  ];
}

/// Parses stored color values (`#RGB`, `#RRGGBB`, `#AARRGGBB`).
///
/// Records come from the sync backend and older local rows, so malformed
/// values must not crash the UI: fall back to the accent blue.
Color colorFromHex(String hex, {Color fallback = const Color(0xFF007AFF)}) {
  var cleaned = hex.trim().replaceAll('#', '');
  if (cleaned.length == 3) {
    cleaned = cleaned.split('').map((c) => '$c$c').join();
  }
  if (cleaned.length != 6 && cleaned.length != 8) return fallback;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return fallback;
  return Color(cleaned.length == 6 ? 0xFF000000 | value : value);
}

CupertinoThemeData buildCupertinoTheme(Brightness brightness) {
  final colors = AppColors(brightness);

  return CupertinoThemeData(
    brightness: brightness,
    primaryColor: colors.accent,
    primaryContrastingColor: const Color(0xFFFFFFFF),
    scaffoldBackgroundColor: colors.background,
    barBackgroundColor: colors.bar,
    textTheme: CupertinoTextThemeData(
      textStyle: TextStyle(
        color: colors.label,
        fontSize: 17,
        letterSpacing: -0.2,
      ),
      navTitleTextStyle: TextStyle(
        color: colors.label,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      navLargeTitleTextStyle: TextStyle(
        color: colors.label,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      navActionTextStyle: TextStyle(
        color: colors.accent,
        fontSize: 17,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
      ),
      tabLabelTextStyle: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: colors.label,
      ),
      actionTextStyle: TextStyle(
        color: colors.accent,
        fontSize: 17,
        letterSpacing: -0.2,
      ),
      pickerTextStyle: TextStyle(color: colors.label, fontSize: 21),
      dateTimePickerTextStyle: TextStyle(color: colors.label, fontSize: 21),
    ),
  );
}
