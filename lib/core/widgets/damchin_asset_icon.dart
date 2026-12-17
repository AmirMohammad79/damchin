import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

abstract final class DamchinAssets {
  static const String _base = 'assets/vectors';

  static const String sCurveDarkTop = '$_base/01_s_curve_dark_top.svg';
  static const String sCurveLightTop = '$_base/02_s_curve_light_top.svg';
  static const String progressRing3d = '$_base/03_progress_ring_3d.svg';
  static const String brandVaultLogo = '$_base/04_brand_vault_logo.svg';
  static const String appLogoTransparent = 'assets/icon/damchin_logo_transparent.png';
  static const String appIcon = 'assets/icon/app_icon.png';
  static const String plusOrbGlyph = '$_base/05_plus_orb_glyph.svg';

  static const String spaceInbox = '$_base/06_space_inbox.svg';
  static const String spaceWork = '$_base/07_space_work.svg';
  static const String spaceStudy = '$_base/08_space_study.svg';
  static const String spaceHealth = '$_base/09_space_health.svg';
  static const String spacePersonal = '$_base/10_space_personal.svg';
  static const String spaceArchive = '$_base/11_space_archive.svg';

  static const String navToday = '$_base/12_nav_today.svg';
  static const String navCalendar = '$_base/13_nav_calendar.svg';
  static const String navFocus = '$_base/14_nav_focus.svg';
  static const String navSpaces = '$_base/15_nav_spaces.svg';

  static const String vaultShieldLock = '$_base/16_vault_shield_lock.svg';
  static const String vaultFingerprint = '$_base/17_vault_fingerprint.svg';
  static const String vaultBackupExport = '$_base/18_vault_backup_export.svg';
  static const String vaultBackupRestore = '$_base/19_vault_backup_restore.svg';
  static const String vaultLocalStorage = '$_base/20_vault_local_storage.svg';

  static const String taskAlarm = '$_base/21_task_alarm.svg';
  static const String taskRepeat = '$_base/22_task_repeat.svg';
  static const String streakFlame = '$_base/23_streak_flame.svg';
  static const String focusRain = '$_base/24_focus_rain.svg';
  static const String priorityPin = '$_base/25_priority_pin.svg';

  static const String onboarding1Flow = '$_base/onboarding_1_flow.svg';
  static const String onboarding2Focus = '$_base/onboarding_2_focus.svg';
  static const String onboarding3Spaces = '$_base/onboarding_3_spaces.svg';
  static const String onboarding4Vault = '$_base/onboarding_4_vault.svg';

  static const String tour1Today = '$_base/tour_1_today.svg';
  static const String tour2Calendar = '$_base/tour_2_calendar.svg';
  static const String tour3Focus = '$_base/tour_3_focus.svg';
  static const String tour4Spaces = '$_base/tour_4_spaces.svg';
  static const String tour5Vault = '$_base/tour_5_vault.svg';

  static const List<String> _precacheList = [
    brandVaultLogo,
    navToday,
    navCalendar,
    navFocus,
    navSpaces,
    taskAlarm,
    taskRepeat,
    streakFlame,
    focusRain,
    spaceInbox,
    spaceWork,
    spaceStudy,
    spaceHealth,
    spacePersonal,
    spaceArchive,
    vaultShieldLock,
    vaultFingerprint,
    vaultBackupExport,
    vaultBackupRestore,
    vaultLocalStorage,
    onboarding1Flow,
    onboarding2Focus,
    onboarding3Spaces,
    onboarding4Vault,
    tour1Today,
    tour2Calendar,
    tour3Focus,
    tour4Spaces,
    tour5Vault,
  ];

  static bool _precached = false;

  static Future<void> precacheCoreVectors() async {
    if (_precached) return;
    _precached = true;
    await Future.wait(
      _precacheList.map((asset) => SvgAssetLoader(asset).loadBytes(null).catchError((_) => throw StateError('ignore'))).map(
        (f) => f.then<void>((_) {}, onError: (_) {}),
      ),
    );
  }
}

class DamchinVectorIcon extends StatelessWidget {
  final String assetPath;
  final double size;
  final Color? color;
  final bool matchTextDirection;
  final String? semanticsLabel;

  const DamchinVectorIcon(
    this.assetPath, {
    super.key,
    this.size = 24,
    this.color,
    this.matchTextDirection = false,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      matchTextDirection: matchTextDirection,
      semanticsLabel: semanticsLabel,
      colorFilter: color != null
          ? ColorFilter.mode(color!, BlendMode.srcIn)
          : null,
    );
  }
}

class DamchinAppLogo extends StatelessWidget {
  final double size;
  final String? semanticsLabel;

  const DamchinAppLogo({
    super.key,
    this.size = 26,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final decodedSize = (size * 3).round().clamp(48, 512);
    return Image.asset(
      DamchinAssets.appLogoTransparent,
      width: size,
      height: size,
      cacheWidth: decodedSize,
      cacheHeight: decodedSize,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      isAntiAlias: true,
      semanticLabel: semanticsLabel,
    );
  }
}
