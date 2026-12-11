import 'package:flutter/material.dart';
import 'damchin_tokens.dart';

@immutable
class DamchinThemeTokens extends ThemeExtension<DamchinThemeTokens> {
  final Color lightZoneBg;
  final Color lightZoneBgEnd;
  final Color darkZoneTopStart;
  final Color darkZoneTopEnd;
  final Color darkZoneBottomStart;
  final Color darkZoneBottomEnd;

  final Color neoCardBg;
  final Color neoCardBorder;
  final Color neoCardShadow;
  final Color recessedLightBg;

  final Color darkGlassBg;
  final Color darkGlassBorder;
  final Color recessedDarkBg;

  final Color lightZoneTextPrimary;
  final Color lightZoneTextSecondary;
  final Color seamHighlight;

  final Color urgentBadgeBg;
  final Color urgentBadgeText;
  final Color routineBadgeBg;
  final Color routineBadgeText;
  final Color doneBadgeBg;
  final Color doneBadgeText;

  final Color lightTabBarBg;
  final Color darkTabBarBg;

  const DamchinThemeTokens({
    required this.lightZoneBg,
    required this.lightZoneBgEnd,
    required this.darkZoneTopStart,
    required this.darkZoneTopEnd,
    required this.darkZoneBottomStart,
    required this.darkZoneBottomEnd,
    required this.neoCardBg,
    required this.neoCardBorder,
    required this.neoCardShadow,
    required this.recessedLightBg,
    required this.darkGlassBg,
    required this.darkGlassBorder,
    required this.recessedDarkBg,
    required this.lightZoneTextPrimary,
    required this.lightZoneTextSecondary,
    required this.seamHighlight,
    required this.urgentBadgeBg,
    required this.urgentBadgeText,
    required this.routineBadgeBg,
    required this.routineBadgeText,
    required this.doneBadgeBg,
    required this.doneBadgeText,
    required this.lightTabBarBg,
    required this.darkTabBarBg,
  });

  static const DamchinThemeTokens light = DamchinThemeTokens(
    lightZoneBg: DamchinColors.lavenderMist,
    lightZoneBgEnd: DamchinColors.lavenderSoft,
    darkZoneTopStart: DamchinColors.midnightDeep,
    darkZoneTopEnd: DamchinColors.midnightNavy,
    darkZoneBottomStart: DamchinColors.midnightSurfaceAlt,
    darkZoneBottomEnd: DamchinColors.midnightDeep,
    neoCardBg: DamchinColors.cardWhite,
    neoCardBorder: Color(0xE6FFFFFF),
    neoCardShadow: Color(0x14181E4A),
    recessedLightBg: DamchinColors.lavenderSoft,
    darkGlassBg: Color(0xA6202448),
    darkGlassBorder: Color(0x24FFFFFF),
    recessedDarkBg: Color(0xB80C0E1E),
    lightZoneTextPrimary: DamchinColors.inkNavy,
    lightZoneTextSecondary: DamchinColors.coolSlate,
    seamHighlight: Color(0x8CFFFFFF),
    urgentBadgeBg: DamchinColors.urgentBg,
    urgentBadgeText: DamchinColors.urgentText,
    routineBadgeBg: DamchinColors.routineBg,
    routineBadgeText: DamchinColors.routineText,
    doneBadgeBg: DamchinColors.doneBg,
    doneBadgeText: DamchinColors.doneText,
    lightTabBarBg: Color(0xE0FAFBFD),
    darkTabBarBg: Color(0xE014162E),
  );

  static const DamchinThemeTokens dark = DamchinThemeTokens(
    lightZoneBg: DamchinColors.darkSurfaceLow,
    lightZoneBgEnd: DamchinColors.darkSurfaceContainer,
    darkZoneTopStart: DamchinColors.darkSurfaceLowest,
    darkZoneTopEnd: DamchinColors.midnightDeep,
    darkZoneBottomStart: DamchinColors.midnightDeep,
    darkZoneBottomEnd: DamchinColors.darkSurfaceLowest,
    neoCardBg: DamchinColors.darkSurfaceContainer,
    neoCardBorder: Color(0x26FFFFFF),
    neoCardShadow: Color(0x55080A1A),
    recessedLightBg: DamchinColors.midnightDeep,
    darkGlassBg: Color(0xB31A1D38),
    darkGlassBorder: Color(0x24FFFFFF),
    recessedDarkBg: Color(0xCC0A0C1A),
    lightZoneTextPrimary: DamchinColors.pureWhite,
    lightZoneTextSecondary: DamchinColors.lavenderMuted,
    seamHighlight: Color(0x40A594FF),
    urgentBadgeBg: Color(0x33FF6B6B),
    urgentBadgeText: Color(0xFFFFB4AB),
    routineBadgeBg: Color(0x33F59E0B),
    routineBadgeText: Color(0xFFFCD34D),
    doneBadgeBg: Color(0x3310B981),
    doneBadgeText: Color(0xFF6EE7B7),
    lightTabBarBg: Color(0xE614162E),
    darkTabBarBg: Color(0xEB0E0E1E),
  );

  @override
  DamchinThemeTokens copyWith({
    Color? lightZoneBg,
    Color? lightZoneBgEnd,
    Color? darkZoneTopStart,
    Color? darkZoneTopEnd,
    Color? darkZoneBottomStart,
    Color? darkZoneBottomEnd,
    Color? neoCardBg,
    Color? neoCardBorder,
    Color? neoCardShadow,
    Color? recessedLightBg,
    Color? darkGlassBg,
    Color? darkGlassBorder,
    Color? recessedDarkBg,
    Color? lightZoneTextPrimary,
    Color? lightZoneTextSecondary,
    Color? seamHighlight,
    Color? urgentBadgeBg,
    Color? urgentBadgeText,
    Color? routineBadgeBg,
    Color? routineBadgeText,
    Color? doneBadgeBg,
    Color? doneBadgeText,
    Color? lightTabBarBg,
    Color? darkTabBarBg,
  }) {
    return DamchinThemeTokens(
      lightZoneBg: lightZoneBg ?? this.lightZoneBg,
      lightZoneBgEnd: lightZoneBgEnd ?? this.lightZoneBgEnd,
      darkZoneTopStart: darkZoneTopStart ?? this.darkZoneTopStart,
      darkZoneTopEnd: darkZoneTopEnd ?? this.darkZoneTopEnd,
      darkZoneBottomStart: darkZoneBottomStart ?? this.darkZoneBottomStart,
      darkZoneBottomEnd: darkZoneBottomEnd ?? this.darkZoneBottomEnd,
      neoCardBg: neoCardBg ?? this.neoCardBg,
      neoCardBorder: neoCardBorder ?? this.neoCardBorder,
      neoCardShadow: neoCardShadow ?? this.neoCardShadow,
      recessedLightBg: recessedLightBg ?? this.recessedLightBg,
      darkGlassBg: darkGlassBg ?? this.darkGlassBg,
      darkGlassBorder: darkGlassBorder ?? this.darkGlassBorder,
      recessedDarkBg: recessedDarkBg ?? this.recessedDarkBg,
      lightZoneTextPrimary: lightZoneTextPrimary ?? this.lightZoneTextPrimary,
      lightZoneTextSecondary: lightZoneTextSecondary ?? this.lightZoneTextSecondary,
      seamHighlight: seamHighlight ?? this.seamHighlight,
      urgentBadgeBg: urgentBadgeBg ?? this.urgentBadgeBg,
      urgentBadgeText: urgentBadgeText ?? this.urgentBadgeText,
      routineBadgeBg: routineBadgeBg ?? this.routineBadgeBg,
      routineBadgeText: routineBadgeText ?? this.routineBadgeText,
      doneBadgeBg: doneBadgeBg ?? this.doneBadgeBg,
      doneBadgeText: doneBadgeText ?? this.doneBadgeText,
      lightTabBarBg: lightTabBarBg ?? this.lightTabBarBg,
      darkTabBarBg: darkTabBarBg ?? this.darkTabBarBg,
    );
  }

  @override
  DamchinThemeTokens lerp(covariant ThemeExtension<DamchinThemeTokens>? other, double t) {
    if (other is! DamchinThemeTokens) return this;
    return DamchinThemeTokens(
      lightZoneBg: Color.lerp(lightZoneBg, other.lightZoneBg, t)!,
      lightZoneBgEnd: Color.lerp(lightZoneBgEnd, other.lightZoneBgEnd, t)!,
      darkZoneTopStart: Color.lerp(darkZoneTopStart, other.darkZoneTopStart, t)!,
      darkZoneTopEnd: Color.lerp(darkZoneTopEnd, other.darkZoneTopEnd, t)!,
      darkZoneBottomStart: Color.lerp(darkZoneBottomStart, other.darkZoneBottomStart, t)!,
      darkZoneBottomEnd: Color.lerp(darkZoneBottomEnd, other.darkZoneBottomEnd, t)!,
      neoCardBg: Color.lerp(neoCardBg, other.neoCardBg, t)!,
      neoCardBorder: Color.lerp(neoCardBorder, other.neoCardBorder, t)!,
      neoCardShadow: Color.lerp(neoCardShadow, other.neoCardShadow, t)!,
      recessedLightBg: Color.lerp(recessedLightBg, other.recessedLightBg, t)!,
      darkGlassBg: Color.lerp(darkGlassBg, other.darkGlassBg, t)!,
      darkGlassBorder: Color.lerp(darkGlassBorder, other.darkGlassBorder, t)!,
      recessedDarkBg: Color.lerp(recessedDarkBg, other.recessedDarkBg, t)!,
      lightZoneTextPrimary: Color.lerp(lightZoneTextPrimary, other.lightZoneTextPrimary, t)!,
      lightZoneTextSecondary: Color.lerp(lightZoneTextSecondary, other.lightZoneTextSecondary, t)!,
      seamHighlight: Color.lerp(seamHighlight, other.seamHighlight, t)!,
      urgentBadgeBg: Color.lerp(urgentBadgeBg, other.urgentBadgeBg, t)!,
      urgentBadgeText: Color.lerp(urgentBadgeText, other.urgentBadgeText, t)!,
      routineBadgeBg: Color.lerp(routineBadgeBg, other.routineBadgeBg, t)!,
      routineBadgeText: Color.lerp(routineBadgeText, other.routineBadgeText, t)!,
      doneBadgeBg: Color.lerp(doneBadgeBg, other.doneBadgeBg, t)!,
      doneBadgeText: Color.lerp(doneBadgeText, other.doneBadgeText, t)!,
      lightTabBarBg: Color.lerp(lightTabBarBg, other.lightTabBarBg, t)!,
      darkTabBarBg: Color.lerp(darkTabBarBg, other.darkTabBarBg, t)!,
    );
  }
}

abstract final class DamchinTypography {
  static const String primaryFont = 'Vazirmatn';
  static const String monoFont = 'monospace';

  static TextTheme buildTextTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: primaryFont,
        fontSize: 36,
        fontWeight: FontWeight.w800,
        height: 44 / 36,
        color: onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: TextStyle(
        fontFamily: primaryFont,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        height: 38 / 30,
        color: onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineLarge: TextStyle(
        fontFamily: primaryFont,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 32 / 24,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: primaryFont,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 28 / 20,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: primaryFont,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 24 / 16,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: primaryFont,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 22 / 15,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: primaryFont,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 20 / 13,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: primaryFont,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 18 / 12,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: primaryFont,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: primaryFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        color: onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: primaryFont,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 14 / 11,
        color: onSurfaceVariant,
      ),
    );
  }

  static TextStyle monoSmall(Color color) => TextStyle(
        fontFamily: monoFont,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 16 / 11,
        color: color,
      );
}

abstract final class DamchinTheme {
  static final ThemeData _lightTheme = _buildLight();
  static final ThemeData _darkTheme = _buildDark();

  static ThemeData light() => _lightTheme;
  static ThemeData dark() => _darkTheme;

  static ThemeData _buildLight() {
    const colorScheme = ColorScheme.light(
      primary: DamchinColors.lightPrimary,
      onPrimary: DamchinColors.pureWhite,
      primaryContainer: DamchinColors.lightPrimaryContainer,
      onPrimaryContainer: DamchinColors.lightOnPrimaryContainer,
      secondary: DamchinColors.lightSecondary,
      onSecondary: DamchinColors.pureWhite,
      secondaryContainer: DamchinColors.lightSecondaryContainer,
      onSecondaryContainer: DamchinColors.lightOnSecondaryContainer,
      surface: DamchinColors.lavenderMist,
      onSurface: DamchinColors.inkNavy,
      onSurfaceVariant: DamchinColors.coolSlate,
      outline: DamchinColors.lightOutline,
      outlineVariant: DamchinColors.lightOutlineVariant,
      error: DamchinColors.lightError,
      onError: DamchinColors.pureWhite,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamily: DamchinTypography.primaryFont,
      scaffoldBackgroundColor: DamchinColors.lavenderMist,
      textTheme: DamchinTypography.buildTextTheme(
        DamchinColors.inkNavy,
        DamchinColors.coolSlate,
      ),
      extensions: const [DamchinThemeTokens.light],
    );
  }

  static ThemeData _buildDark() {
    const colorScheme = ColorScheme.dark(
      primary: DamchinColors.darkPrimary,
      onPrimary: DamchinColors.darkOnPrimary,
      primaryContainer: DamchinColors.lightPrimaryContainer,
      onPrimaryContainer: DamchinColors.lightOnPrimaryContainer,
      secondary: DamchinColors.darkSecondary,
      onSecondary: DamchinColors.lightOnSecondaryContainer,
      secondaryContainer: DamchinColors.darkSecondaryContainer,
      onSecondaryContainer: DamchinColors.darkOnSecondaryContainer,
      surface: DamchinColors.midnightDeep,
      onSurface: DamchinColors.pureWhite,
      onSurfaceVariant: DamchinColors.lavenderMuted,
      outline: DamchinColors.darkOutline,
      outlineVariant: DamchinColors.darkOutlineVariant,
      error: DamchinColors.darkError,
      onError: DamchinColors.darkOnError,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      fontFamily: DamchinTypography.primaryFont,
      scaffoldBackgroundColor: DamchinColors.midnightDeep,
      textTheme: DamchinTypography.buildTextTheme(
        DamchinColors.pureWhite,
        DamchinColors.lavenderMuted,
      ),
      extensions: const [DamchinThemeTokens.dark],
    );
  }
}

extension DamchinThemeContext on BuildContext {
  DamchinThemeTokens get damchinTokens =>
      Theme.of(this).extension<DamchinThemeTokens>() ?? DamchinThemeTokens.light;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
