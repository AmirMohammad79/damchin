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
      if (!restored || !context.mounted) return;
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

  Future<void> _handleTestBackgroundNotification(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final ok = await ref
        .read(localAlarmServiceProvider)
        .scheduleBackgroundTestNotification(isPersian: isFa);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            ok
                ? (isFa
                    ? 'اعلان آزمایشی برای ۵ ثانیه دیگر تنظیم شد؛ می‌توانید برنامه را ببندید.'
                    : 'Test reminder scheduled in 5s; you can close the app now.')
                : (isFa
                    ? 'دسترسی اعلان فعال نیست. لطفاً مجوز اعلان را تایید کنید.'
                    : 'Notification permission is not granted.'),
          ),
        ),
      );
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
              const DamchinVectorIcon(DamchinAssets.brandVaultLogo, size: 24),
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
                  trailing: Text('.JSON', style: DamchinTypography.monoSmall(context.colorScheme.primary)),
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
                  iconAsset: DamchinAssets.taskAlarm,
                  title: isFa ? 'تست اعلان در پس‌زمینه' : 'Test Background Notification',
                  subtitle: isFa
                      ? 'ارسال یادآور آزمایشی ۵ ثانیه بعد (حتی با بستن برنامه)'
                      : 'Fires a test reminder in 5s even when app is closed',
                  trailing: Icon(
                    Icons.notifications_active_outlined,
                    size: 20,
                    color: context.colorScheme.primary,
                  ),
                  onTap: () => _handleTestBackgroundNotification(context, ref),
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
            child: _VaultSettingRow(
              iconAsset: DamchinAssets.brandVaultLogo,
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
          ),
        ],
      ),
    );
  }
}

class _VaultSettingRow extends StatelessWidget {
  final String iconAsset;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _VaultSettingRow({
    required this.iconAsset,
    required this.title,
    this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            DamchinVectorIcon(iconAsset, size: 40),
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isFa ? 'تنظیم پین ۴ رقمی' : 'Set 4-Digit PIN'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        maxLength: 4,
        obscureText: true,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.isFa ? 'مثلاً ۱۲۳۴' : 'e.g., 1234'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.isFa ? 'انصراف' : 'Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.length == 4) Navigator.of(context).pop(value);
          },
          child: Text(widget.isFa ? 'ذخیره' : 'Save'),
        ),
      ],
    );
  }
}
