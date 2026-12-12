import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';

class VaultStatsScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const VaultStatsScreen({super.key, required this.bottomNavigationBar});

  static const _faWeekLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
  static const _faWeekFullNames = [
    'شنبه',
    'یکشنبه',
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنج‌شنبه',
    'جمعه',
  ];
  static const _enWeekLetters = ['S', 'S', 'M', 'T', 'W', 'T', 'F'];
  static const _enWeekFullNames = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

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

  String _formatFocusDuration(BuildContext context, int totalMinutes) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final h = DamchinFormatters.formatDigits(context, totalMinutes ~/ 60);
    final m = DamchinFormatters.formatDigits(context, totalMinutes % 60);
    return isFa ? '$hس $mد' : '${h}h ${m}m';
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

  Future<void> _handleToggleAppLock(BuildContext context, WidgetRef ref, bool nextValue) async {
    final auth = ref.read(biometricAuthServiceProvider);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    if (!nextValue) {
      await ref.read(appSettingsProvider.notifier).toggleAppLock(false);
      return;
    }

    final hasBio = await auth.canCheckBiometrics();
    if (hasBio) {
      final ok = await auth.authenticateBiometric(
        localizedReason: isFa
            ? 'برای فعال‌سازی قفل برنامه هویت خود را تایید کنید'
            : 'Authenticate to enable app lock',
      );
      if (ok) {
        await ref.read(appSettingsProvider.notifier).toggleAppLock(true);
      }
      return;
    }

    if (!context.mounted) return;
    final pin = await _showSetPinDialog(context, isFa: isFa);
    if (pin != null && pin.length == 4) {
      await auth.saveLocalPin(pin);
      await ref.read(appSettingsProvider.notifier).toggleAppLock(true);
    }
  }

  Future<String?> _showSetPinDialog(BuildContext context, {required bool isFa}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'تنظیم پین ۴ رقمی' : 'Set 4-Digit PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(hintText: isFa ? 'مثلاً ۱۲۳۴' : 'e.g., 1234'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isFa ? 'انصراف' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.length == 4) Navigator.of(ctx).pop(value);
            },
            child: Text(isFa ? 'ذخیره' : 'Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final stats = ref.watch(localVaultStatsProvider);
    final spaces = (ref.watch(spacesWithCountsProvider).valueOrNull ?? const [])
        .where((s) => s.space.systemKey != 'archive')
        .toList();
    final dbBytesAsync = ref.watch(databaseSizeBytesProvider);

    final completionPercent = DamchinFormatters.formatDigits(
      context,
      '${(stats.weeklyCompletionRate * 100).round()}%',
    );
    final weekLetters = isFa ? _faWeekLetters : _enWeekLetters;
    final peakDayName =
        (isFa ? _faWeekFullNames : _enWeekFullNames)[stats.peakDayIndex.clamp(0, 6)];

    final maxDailyCount = stats.dailyCompletedCounts.fold<int>(1, (best, v) => v > best ? v : best);
    final maxSpaceMinutes =
        stats.minutesBySpaceId.values.fold<int>(1, (best, v) => v > best ? v : best);

    final lastBackupText = settings.lastBackupAt == null
        ? (isFa ? 'هنوز ثبت نشده' : 'Not backed up yet')
        : DamchinFormatters.formatTime(context, settings.lastBackupAt!);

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

              final completionCard = DarkGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.weeklyCompletion,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          completionPercent,
                          style: context.textTheme.headlineLarge?.copyWith(color: DamchinColors.pureWhite),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.trending_up_rounded, size: 14, color: DamchinColors.doneEmerald),
                            const SizedBox(width: 2),
                            Text(
                              DamchinFormatters.formatDigits(context, '+12%'),
                              style: context.textTheme.labelSmall?.copyWith(
                                color: DamchinColors.doneEmerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final focusCard = DarkGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.totalFocusTime,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            _formatFocusDuration(context, stats.totalFocusMinutes),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleLarge?.copyWith(color: DamchinColors.pureWhite),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.schedule_rounded, size: 18, color: DamchinColors.violetBloom),
                      ],
                    ),
                  ],
                ),
              );

              if (stackVertically) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    completionCard,
                    const SizedBox(height: 12),
                    focusCard,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: completionCard),
                    const SizedBox(width: 12),
                    Expanded(child: focusCard),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          RepaintBoundary(
            child: DarkGlassCard(
              padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.weeklyProductivityTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(color: DamchinColors.pureWhite),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.peakDayLabel(peakDayName),
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 102,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (i) {
                      final count = stats.dailyCompletedCounts[i];
                      final ratio = (count / maxDailyCount).clamp(0.18, 1.0);
                      final isPeak = i == stats.peakDayIndex && count > 0;
                      final barHeight = 20 + (ratio * 58);

                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 360),
                              curve: Curves.easeOutCubic,
                              width: 14,
                              height: barHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(DamchinRadius.full),
                                gradient: isPeak
                                    ? const LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          DamchinColors.periwinkleStart,
                                          DamchinColors.violetMid,
                                          DamchinColors.violetBloom,
                                        ],
                                      )
                                    : null,
                                color: isPeak
                                    ? null
                                    : (count > 0 ? DamchinColors.periwinkleStart : DamchinColors.midnightNavy),
                                boxShadow: isPeak
                                    ? [
                                        BoxShadow(
                                          color: DamchinColors.violetBloom.withValues(alpha: 0.75),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              weekLetters[i],
                              style: context.textTheme.labelSmall?.copyWith(
                                color: isPeak ? DamchinColors.pureWhite : DamchinColors.lavenderMuted,
                                fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
            ),
          ),
        ],
      ),
      bottomZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.timeBySpaceTitle,
                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 12),
                ...spaces.take(4).map((entry) {
                  final sp = entry.space;
                  final mins = stats.minutesBySpaceId[sp.id] ?? 0;
                  final ratio = mins == 0 ? 0.06 : (mins / maxSpaceMinutes);
                  final hoursStr = (mins / 60).toStringAsFixed(1);
                  final unit = isFa ? 'س' : 'h';

                  final textScale =
                      (MediaQuery.textScalerOf(context).scale(14) / 14.0).clamp(1.0, 1.35);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 58 * textScale,
                          child: Text(
                            isFa ? sp.titleFa : sp.titleEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(color: tokens.lightZoneTextSecondary),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(DamchinRadius.full),
                            child: Container(
                              height: 8,
                              color: tokens.recessedLightBg,
                              alignment: AlignmentDirectional.centerStart,
                              child: FractionallySizedBox(
                                widthFactor: ratio.clamp(0.06, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Color(sp.accentColorHex),
                                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 44 * textScale,
                          child: Text(
                            '${DamchinFormatters.formatDigits(context, hoursStr)} $unit',
                            maxLines: 1,
                            textAlign: TextAlign.end,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: tokens.lightZoneTextPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                  iconAsset: DamchinAssets.vaultFingerprint,
                  title: l10n.appLockTitle,
                  subtitle: l10n.appLockSubtitle,
                  trailing: Switch.adaptive(
                    value: settings.appLockEnabled,
                    activeTrackColor: context.colorScheme.primary,
                    onChanged: (v) => _handleToggleAppLock(context, ref, v),
                  ),
                ),
                const _VaultDivider(),
                _VaultSettingRow(
                  iconAsset: DamchinAssets.vaultShieldLock,
                  title: l10n.localAlarmsTitle,
                  subtitle: l10n.localAlarmsSubtitle,
                  trailing: Switch.adaptive(
                    value: settings.localAlarmsEnabled,
                    activeTrackColor: DamchinColors.doneEmerald,
                    onChanged: (v) => settingsNotifier.toggleLocalAlarms(v),
                  ),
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
