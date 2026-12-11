import 'package:flutter/material.dart';

abstract final class DamchinColors {
  static const Color midnightDeep = Color(0xFF121428);
  static const Color midnightNavy = Color(0xFF21244A);
  static const Color midnightGlow = Color(0xFF36337A);
  static const Color midnightSurfaceAlt = Color(0xFF161834);

  static const Color lavenderMist = Color(0xFFF5F6FC);
  static const Color lavenderSoft = Color(0xFFE6E9F6);
  static const Color cardWhite = Color(0xFFFAFBFD);

  static const Color periwinkleStart = Color(0xFF5E60CE);
  static const Color violetMid = Color(0xFF7B74FF);
  static const Color violetBloom = Color(0xFFA594FF);

  static const Color inkNavy = Color(0xFF191C38);
  static const Color coolSlate = Color(0xFF5E6482);
  static const Color lavenderMuted = Color(0xFF9EA3C7);
  static const Color pureWhite = Color(0xFFFFFFFF);

  static const Color urgentCoral = Color(0xFFFF6B6B);
  static const Color urgentBg = Color(0xFFFFF0F0);
  static const Color urgentText = Color(0xFFB91C1C);

  static const Color routineAmber = Color(0xFFF59E0B);
  static const Color routineBg = Color(0xFFFFF7E6);
  static const Color routineText = Color(0xFFB45309);

  static const Color doneEmerald = Color(0xFF10B981);
  static const Color doneBg = Color(0xFFECFDF5);
  static const Color doneText = Color(0xFF047857);

  static const Color cyanTint = Color(0xFF06B6D4);
  static const Color peachTint = Color(0xFFFB923C);
  static const Color mintTint = Color(0xFF34D399);

  static const Color lightPrimary = Color(0xFF4546B4);
  static const Color lightPrimaryContainer = Color(0xFF5E60CE);
  static const Color lightOnPrimaryContainer = Color(0xFFF1EEFF);
  static const Color lightSecondary = Color(0xFF5A5A86);
  static const Color lightSecondaryContainer = Color(0xFFCECDFF);
  static const Color lightOnSecondaryContainer = Color(0xFF2B2C55);
  static const Color lightSurfaceLowest = Color(0xFFFAFBFD);
  static const Color lightSurfaceLow = Color(0xFFEFF1FA);
  static const Color lightSurfaceContainer = Color(0xFFE6E9F6);
  static const Color lightOutline = Color(0xFF777684);
  static const Color lightOutlineVariant = Color(0xFFC7C5D5);
  static const Color lightError = Color(0xFFBA1A1A);

  static const Color darkPrimary = Color(0xFFC1C1FF);
  static const Color darkOnPrimary = Color(0xFF1D1A8F);
  static const Color darkSecondary = Color(0xFFC2C2F4);
  static const Color darkSecondaryContainer = Color(0xFF44456F);
  static const Color darkOnSecondaryContainer = Color(0xFFE1DFFF);
  static const Color darkSurfaceLowest = Color(0xFF0E0E1E);
  static const Color darkSurfaceLow = Color(0xFF1A1D38);
  static const Color darkSurfaceContainer = Color(0xFF21244A);
  static const Color darkOutline = Color(0xFF918F9E);
  static const Color darkOutlineVariant = Color(0xFF464553);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);

  static const LinearGradient brandGradient = LinearGradient(
    begin: AlignmentDirectional.centerEnd,
    end: AlignmentDirectional.centerStart,
    colors: [periwinkleStart, violetMid, violetBloom],
  );

  static const LinearGradient primary3dButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightPrimary, periwinkleStart, violetMid],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient darkAmbientTopGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [midnightDeep, midnightNavy],
  );

  static const LinearGradient darkAmbientBottomGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [midnightSurfaceAlt, midnightDeep],
  );
}

abstract final class DamchinSpacing {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;
  static const double section = 32;
  static const double pageMargin = 20;
  static const double minTouchTarget = 44;
}

abstract final class DamchinRadius {
  static const double sm = 8;
  static const double regular = 14;
  static const double md = 18;
  static const double lg = 22;
  static const double xl = 26;
  static const double sheet = 32;
  static const double full = 9999;
}

abstract final class DamchinMotion {
  static const Duration tapFeedback = Duration(milliseconds: 120);
  static const Duration tabSwitch = Duration(milliseconds: 180);
  static const Duration sheetEnter = Duration(milliseconds: 280);

  static const Curve tapCurve = Curves.easeOut;
  static const Curve tabCurve = Curves.easeInOut;
  static const Curve sheetCurve = Cubic(0.2, 0.0, 0.0, 1.0);
}
