import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/app_permissions_dialog.dart';
import '../../../core/widgets/damchin_app_tour_dialog.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../onboarding/presentation/onboarding_screen.dart';

class VaultStatsScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const VaultStatsScreen({super.key, required this.bottomNavigationBar});

  String _formatStorageSize(BuildContext context, int bytes) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (bytes < 1024) {
      final v = DamchinFormatters.formatDigits(context, bytes);
      return isFa ? '$v بایت' : '$v B';
    }
    if (bytes < 1024 * 1024) {
      final kb = (bytes / 1024).toStringAsFixed(1);
      final v = DamchinFormatters.formatDigits(context, kb);
      return isFa ? '$v کیلوبایت' : '$v KB';
    }
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
    final v = DamchinFormatters.formatDigits(context, mb);
    return isFa ? '$v مگابایت' : '$v MB';
  }

  Future<void> _handleExportBackup(BuildContext context, WidgetRef ref) async {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    try {
      await ref.read(localBackupServiceProvider).exportLocalJsonBackup();
      await ref.read(appSettingsProvider.notifier).recordBackupTimestamp(DateTime.now());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFa
                  ? 'فایل پشتیبان با موفقیت ذخیره شد.'
                  : 'Backup file saved successfully.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFa ? 'خطا در تهیه نسخه پشتیبان.' : 'Could not export backup.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleRestoreBackup(BuildContext context, WidgetRef ref) async {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    try {
      final restored = await ref.read(localBackupServiceProvider).pickAndRestoreJsonBackup();
      if (!restored) return;
      final settings = ref.read(appSettingsProvider);
      if (settings.localAlarmsEnabled) {
        final tasks = await ref.read(damchinDatabaseProvider).watchAllActiveTasks().first;
        await ref.read(localAlarmServiceProvider).syncAllTaskAlarms(
              tasks,
              isPersian: settings.locale.languageCode == 'fa',
            );
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFa
                ? 'کارها، عادت‌ها و آمار با موفقیت بازیابی شدند.'
                : 'Tasks, habits, and stats restored.',
          ),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFa ? 'فایل انتخاب‌شده معتبر نیست.' : 'Selected backup file is invalid.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleToggleAlarms(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final alarms = ref.read(localAlarmServiceProvider);
    await ref.read(appSettingsProvider.notifier).toggleLocalAlarms(enabled);

    if (enabled) {
      final permitted = await alarms.ensurePermissions();
      final tasks = ref.read(allActiveTasksProvider).valueOrNull ?? const [];
      await alarms.syncAllTaskAlarms(tasks, isPersian: isFa);
      if (!permitted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFa
                  ? 'لطفاً دسترسی اعلان را در تنظیمات گوشی فعال کنید.'
                  : 'Please enable notification permission in system settings.',
            ),
          ),
        );
      }
    } else {
      await alarms.cancelAllAlarms();
    }
  }

  Future<void> _handleToggleAppLock(BuildContext context, WidgetRef ref, bool nextValue) async {
    final auth = ref.read(biometricAuthServiceProvider);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    if (!nextValue) {
      await ref.read(appSettingsProvider.notifier).toggleAppLock(false);
      return;
    }

    final hasPin = await auth.hasLocalPin();
    if (!hasPin) {
      if (!context.mounted) return;
      final pin = await _showSetPinDialog(context, isFa: isFa);
      if (pin == null || pin.length != 4) return;
      await auth.saveLocalPin(pin);
    }

    await ref.read(appSettingsProvider.notifier).toggleAppLock(true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isFa
                ? 'قفل امنیتی برنامه با پین ۴ رقمی فعال شد.'
                : 'App lock with 4-digit PIN enabled.',
          ),
        ),
      );
  }

  Future<void> _handleConfigurePin(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(biometricAuthServiceProvider);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final pin = await _showSetPinDialog(context, isFa: isFa);
    if (pin == null || pin.length != 4) return;
    await auth.saveLocalPin(pin);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isFa ? 'پین ۴ رقمی ذخیره شد.' : '4-digit PIN updated.',
          ),
        ),
      );
  }

  Future<String?> _showSetPinDialog(BuildContext context, {required bool isFa}) {
    return showDialog<String>(
      context: context,
      barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
      builder: (_) => _SetPinDialog(isFa: isFa),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final dbBytesAsync = ref.watch(databaseSizeBytesProvider);

    final lastBackupText = settings.lastBackupAt == null
        ? (isFa ? 'هنوز ثبت نشده' : 'Not backed up yet')
        : DamchinFormatters.formatTime(context, settings.lastBackupAt!);

    final storageText = dbBytesAsync.when(
      data: (b) => _formatStorageSize(context, b),
      loading: () => '...',
      error: (_, __) => '0 KB',
    );

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.darkTopLightBottom,
      bottomSafePadding: 118,
      bottomNavigationBar: bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DamchinOfflinePill(label: l10n.statusOffline, onDarkSurface: true),
              const DamchinAppLogo(size: 28),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.vaultTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineLarge?.copyWith(color: DamchinColors.pureWhite),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: DarkGlassCard(
                  borderRadius: DamchinRadius.full,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified_user_rounded, size: 14, color: DamchinColors.doneEmerald),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l10n.hundredPercentOnDevice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.pureWhite),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
              final stackVertically = constraints.maxWidth < 310 || textScale >= 1.35;

              final securityCard = DarkGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appLockTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          settings.appLockEnabled
                              ? Icons.lock_rounded
                              : Icons.lock_open_rounded,
                          size: 18,
                          color: settings.appLockEnabled
                              ? DamchinColors.doneEmerald
                              : DamchinColors.lavenderMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            settings.appLockEnabled
                                ? (isFa ? 'محافظت فعال' : 'Protected')
                                : (isFa ? 'بدون قفل' : 'Unlocked'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleMedium?.copyWith(
                              color: DamchinColors.pureWhite,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final storageCard = DarkGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.deviceStorageTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.storage_rounded,
                          size: 18,
                          color: DamchinColors.violetBloom,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            storageText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleMedium?.copyWith(
                              color: DamchinColors.pureWhite,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              if (stackVertically) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    securityCard,
                    const SizedBox(height: 12),
                    storageCard,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: securityCard),
                    const SizedBox(width: 12),
                    Expanded(child: storageCard),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      bottomZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultBackupExport,
                  title: l10n.exportBackupTitle,
                  subtitle: l10n.lastSavedSubtitle(lastBackupText),
                  trailing: Text(
                    '.JSON',
                    textDirection: TextDirection.ltr,
                    style: DamchinTypography.monoSmall(context.colorScheme.primary),
                  ),
                  onTap: () => _handleExportBackup(context, ref),
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultBackupRestore,
                  title: l10n.restoreBackupTitle,
                  subtitle: l10n.restoreBackupSubtitle,
                  trailing: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: tokens.lightZoneTextSecondary,
                  ),
                  onTap: () => _handleRestoreBackup(context, ref),
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultShieldLock,
                  title: l10n.localAlarmsTitle,
                  subtitle: l10n.localAlarmsSubtitle,
                  trailing: Switch.adaptive(
                    value: settings.localAlarmsEnabled,
                    activeTrackColor: DamchinColors.doneEmerald,
                    onChanged: (v) => _handleToggleAlarms(context, ref, v),
                  ),
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultFingerprint,
                  title: l10n.permManageSettingTitle,
                  subtitle: l10n.permManageSettingSubtitle,
                  trailing: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: tokens.lightZoneTextSecondary,
                  ),
                  onTap: () async {
                    final status = await ref
                        .read(localAlarmServiceProvider)
                        .checkPermissionsStatus();
                    if (!context.mounted) return;
                    await showAppPermissionsDialog(context, initialStatus: status);
                  },
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultLocalStorage,
                  title: l10n.deviceStorageTitle,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tokens.recessedLightBg,
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                    ),
                    child: Text(
                      dbBytesAsync.when(
                        data: (b) => _formatStorageSize(context, b),
                        loading: () => '...',
                        error: (_, __) => '0 KB',
                      ),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: tokens.lightZoneTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.securitySectionTitle,
                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 8),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultFingerprint,
                  title: l10n.appLockTitle,
                  subtitle: l10n.appLockSubtitle,
                  trailing: Switch.adaptive(
                    value: settings.appLockEnabled,
                    activeTrackColor: context.colorScheme.primary,
                    onChanged: (v) => _handleToggleAppLock(context, ref, v),
                  ),
                ),
                if (settings.appLockEnabled) ...[
                  const _VaultDivider(),
                  _VaultSettingRow(
                    iconAsset: DamchinAssets.vaultShieldLock,
                    title: l10n.changePinTitle,
                    subtitle: l10n.changePinSubtitle,
                    trailing: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 20,
                      color: tokens.lightZoneTextSecondary,
                    ),
                    onTap: () => _handleConfigurePin(context, ref),
                  ),
                  const _VaultDivider(),
                  _VaultSettingRow(
                    iconAsset: DamchinAssets.vaultFingerprint,
                    title: l10n.biometricUnlockTitle,
                    subtitle: l10n.biometricUnlockSubtitle,
                    trailing: Switch.adaptive(
                      value: settings.biometricLockEnabled,
                      activeTrackColor: context.colorScheme.primary,
                      onChanged: (v) => settingsNotifier.toggleBiometricLock(v),
                    ),
                  ),
                  if (settings.biometricLockEnabled) ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.lockUnlockPreferenceTitle,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: tokens.lightZoneTextSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RecessedContainer(
                      isDarkSurface: false,
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _SegmentOption(
                            label: l10n.lockUnlockChooseOnScreen,
                            isSelected: !settings.autoPromptBiometricOnLock,
                            onTap: () =>
                                settingsNotifier.setAutoPromptBiometricOnLock(false),
                          ),
                          _SegmentOption(
                            label: l10n.lockUnlockAutoBiometric,
                            isSelected: settings.autoPromptBiometricOnLock,
                            onTap: () =>
                                settingsNotifier.setAutoPromptBiometricOnLock(true),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    l10n.lockSessionTitle,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.lightZoneTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RecessedContainer(
                    isDarkSurface: false,
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        _SegmentOption(
                          label: l10n.lockSessionPerLaunch,
                          isSelected: settings.lockSessionMode == LockSessionMode.perSession,
                          onTap: () => settingsNotifier.setLockSessionMode(LockSessionMode.perSession),
                        ),
                        _SegmentOption(
                          label: l10n.lockSessionFiveMin,
                          isSelected: settings.lockSessionMode == LockSessionMode.fiveMinutes,
                          onTap: () => settingsNotifier.setLockSessionMode(LockSessionMode.fiveMinutes),
                        ),
                        _SegmentOption(
                          label: l10n.lockSessionImmediate,
                          isSelected: settings.lockSessionMode == LockSessionMode.immediate,
                          onTap: () => settingsNotifier.setLockSessionMode(LockSessionMode.immediate),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: tokens.recessedLightBg.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: context.colorScheme.primary,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            switch (settings.lockSessionMode) {
                              LockSessionMode.perSession => l10n.lockTimingDescPerLaunch,
                              LockSessionMode.fiveMinutes => l10n.lockTimingDescFiveMin,
                              LockSessionMode.immediate => l10n.lockTimingDescImmediate,
                            },
                            style: context.textTheme.bodySmall?.copyWith(
                              color: tokens.lightZoneTextSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.settingsAppearanceTitle,
                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 10),
                RecessedContainer(
                  isDarkSurface: false,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _SegmentOption(
                        label: l10n.themeLight,
                        isSelected: settings.themeMode == ThemeMode.light,
                        onTap: () => settingsNotifier.setThemeMode(ThemeMode.light),
                      ),
                      _SegmentOption(
                        label: l10n.themeDark,
                        isSelected: settings.themeMode == ThemeMode.dark,
                        onTap: () => settingsNotifier.setThemeMode(ThemeMode.dark),
                      ),
                      _SegmentOption(
                        label: l10n.themeSystem,
                        isSelected: settings.themeMode == ThemeMode.system,
                        onTap: () => settingsNotifier.setThemeMode(ThemeMode.system),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.settingsLanguageTitle,
                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 10),
                RecessedContainer(
                  isDarkSurface: false,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _SegmentOption(
                        label: l10n.languageFa,
                        isSelected: settings.locale.languageCode == 'fa',
                        onTap: () => settingsNotifier.setLocale(const Locale('fa')),
                      ),
                      _SegmentOption(
                        label: l10n.languageEn,
                        isSelected: settings.locale.languageCode == 'en',
                        onTap: () => settingsNotifier.setLocale(const Locale('en')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _VaultSettingRow(
                  leadingIcon: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(child: DamchinAppLogo(size: 34)),
                  ),
                  title: l10n.onboardingReplayTitle,
                  trailing: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: tokens.lightZoneTextSecondary,
                  ),
                  onTap: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push('/onboarding?replay=true');
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const OnboardingScreen(isReplay: true),
                        ),
                      );
                    }
                  },
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  leadingIcon: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: DamchinColors.violetMid.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(DamchinRadius.regular),
                    ),
                    child: const Icon(
                      Icons.explore_outlined,
                      size: 20,
                      color: DamchinColors.violetMid,
                    ),
                  ),
                  title: l10n.tourReplayTitle,
                  trailing: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: tokens.lightZoneTextSecondary,
                  ),
                  onTap: () => showDamchinAppTourDialog(context, isReplay: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VaultSettingRow extends StatelessWidget {
  final String? iconAsset;
  final Widget? leadingIcon;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _VaultSettingRow({
    this.iconAsset,
    this.leadingIcon,
    required this.title,
    this.subtitle,
    required this.trailing,
    this.onTap,
  }) : assert(iconAsset != null || leadingIcon != null);

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            leadingIcon ?? DamchinVectorIcon(iconAsset!, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: context.textTheme.bodySmall?.copyWith(color: tokens.lightZoneTextSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _VaultDivider extends StatelessWidget {
  const _VaultDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, thickness: 1, color: context.damchinTokens.recessedLightBg);
  }
}

class _SegmentOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: DamchinMotion.tabSwitch,
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? tokens.neoCardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(DamchinRadius.full),
            boxShadow: isSelected
                ? [BoxShadow(color: tokens.neoCardShadow, blurRadius: 8, offset: const Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.textTheme.labelSmall?.copyWith(
              color: isSelected ? context.colorScheme.primary : tokens.lightZoneTextSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _SetPinDialog extends StatefulWidget {
  final bool isFa;

  const _SetPinDialog({required this.isFa});

  @override
  State<_SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<_SetPinDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _obscurePin = true;
  String _errorText = '';
  int _enteredLength = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = DamchinFormatters.normalizeAsciiDigits(
      _controller.text.trim(),
    );
    if (value.length == 4 && int.tryParse(value) != null) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(value);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _errorText = widget.isFa
          ? 'لطفاً دقیقاً ۴ رقم وارد کنید'
          : 'Please enter a valid 4-digit PIN';
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final isDark = context.isDarkMode;
    final cardBg = isDark ? DamchinColors.darkSurfaceLow : tokens.lightZoneBg;
    final normalized = DamchinFormatters.normalizeAsciiDigits(
      _controller.text.trim(),
    );

    final dialogShapeRadius = BorderRadius.circular(DamchinRadius.xl);
    final outerBorderColor = isDark
        ? DamchinColors.darkOutlineVariant
        : tokens.neoCardBorder;
    final fieldBorderRadius = BorderRadius.circular(DamchinRadius.lg);
    final defaultFieldBorder = OutlineInputBorder(
      borderRadius: fieldBorderRadius,
      borderSide: BorderSide(
        color: _errorText.isNotEmpty
            ? DamchinColors.urgentCoral
            : tokens.neoCardBorder,
        width: 1.2,
      ),
    );
    final focusedFieldBorder = OutlineInputBorder(
      borderRadius: fieldBorderRadius,
      borderSide: BorderSide(
        color: _errorText.isNotEmpty
            ? DamchinColors.urgentCoral
            : DamchinColors.violetMid,
        width: 1.6,
      ),
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          key: const ValueKey('set_pin_dialog_container'),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: dialogShapeRadius,
            boxShadow: [
              BoxShadow(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.45),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: dialogShapeRadius,
            border: Border.all(color: outerBorderColor, width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: dialogShapeRadius,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Midnight Indigo Header matching Damchin Dual-Tone identity
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: DamchinColors.violetBloom.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: DamchinColors.brandGradient,
                            borderRadius: BorderRadius.circular(DamchinRadius.md),
                            boxShadow: [
                              BoxShadow(
                                color: DamchinColors.violetMid.withValues(alpha: 0.45),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            color: DamchinColors.pureWhite,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isFa ? 'تنظیم پین ۴ رقمی' : 'Set 4-Digit PIN',
                                style: context.textTheme.titleLarge?.copyWith(
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.isFa
                                    ? 'یک رمز ۴ رقمی برای ورود به برنامه انتخاب کنید'
                                    : 'Choose a 4-digit passcode to unlock Damchin',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: DamchinColors.lavenderMuted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: DamchinColors.lavenderMuted,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 4 animated live PIN indicator slots (always Left-to-Right)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              key: const ValueKey('set_pin_slots_row'),
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(4, (i) {
                                final isFilled = i < _enteredLength;
                                final isCurrent = i == _enteredLength;
                                final char = isFilled && i < normalized.length
                                    ? (_obscurePin
                                        ? '•'
                                        : DamchinFormatters.formatDigits(
                                            context,
                                            normalized[i],
                                          ))
                                    : '';
                                return AnimatedContainer(
                                  key: ValueKey('set_pin_slot_$i'),
                                  duration: DamchinMotion.tabSwitch,
                                  margin: const EdgeInsets.symmetric(horizontal: 5),
                                  width: 48,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: isFilled
                                        ? DamchinColors.violetMid.withValues(alpha: 0.14)
                                        : tokens.recessedLightBg,
                                    borderRadius: BorderRadius.circular(DamchinRadius.regular),
                                    border: Border.all(
                                      color: _errorText.isNotEmpty
                                          ? DamchinColors.urgentCoral
                                          : (isFilled || isCurrent
                                              ? DamchinColors.violetMid
                                              : tokens.neoCardBorder),
                                      width: (isFilled || isCurrent) ? 1.6 : 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    char,
                                    style: context.textTheme.headlineSmall?.copyWith(
                                      color: DamchinColors.violetMid,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const ValueKey('set_pin_text_field'),
                          controller: _controller,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          obscureText: _obscurePin,
                          autofocus: true,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                          style: context.textTheme.titleLarge?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            letterSpacing: 8,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: tokens.neoCardBg,
                            hintText: widget.isFa ? 'مثلاً ۱۲۳۴' : 'e.g., 1234',
                            hintStyle: context.textTheme.bodyMedium?.copyWith(
                              color: tokens.lightZoneTextSecondary,
                              letterSpacing: 0,
                            ),
                            prefixIcon: const Icon(
                              Icons.dialpad_rounded,
                              size: 18,
                              color: DamchinColors.violetMid,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscurePin = !_obscurePin),
                              icon: Icon(
                                _obscurePin
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 19,
                                color: tokens.lightZoneTextSecondary,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            border: defaultFieldBorder,
                            enabledBorder: defaultFieldBorder,
                            focusedBorder: focusedFieldBorder,
                            errorBorder: defaultFieldBorder,
                            focusedErrorBorder: focusedFieldBorder,
                          ),
                          onChanged: (v) {
                            final digits = DamchinFormatters.normalizeAsciiDigits(
                              v.trim(),
                            );
                            setState(() {
                              _enteredLength = digits.length.clamp(0, 4);
                              if (_errorText.isNotEmpty) _errorText = '';
                            });
                          },
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_errorText.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorText,
                            textAlign: TextAlign.center,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: DamchinColors.urgentCoral,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final textScale =
                                MediaQuery.textScalerOf(context).scale(14) / 14.0;
                            final stackVertically =
                                constraints.maxWidth < 260 || textScale >= 1.3;

                            final cancelBtn = OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                foregroundColor: tokens.lightZoneTextPrimary,
                                side: BorderSide(
                                  color: tokens.neoCardBorder,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(DamchinRadius.lg),
                                ),
                              ),
                              child: Text(widget.isFa ? 'انصراف' : 'Cancel'),
                            );

                            final saveBtn = Damchin3DButton(
                              label: widget.isFa ? 'ذخیره' : 'Save',
                              icon: const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: DamchinColors.pureWhite,
                              ),
                              onPressed: _submit,
                            );

                            if (stackVertically) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  saveBtn,
                                  const SizedBox(height: 10),
                                  cancelBtn,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: cancelBtn),
                                const SizedBox(width: 12),
                                Expanded(flex: 2, child: saveBtn),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
