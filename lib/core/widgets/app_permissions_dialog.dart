import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../providers/damchin_providers.dart';
import '../services/local_alarm_service.dart';
import '../settings/app_settings_provider.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';
import 'damchin_surfaces.dart';

Future<bool?> showAppPermissionsDialog(
  BuildContext context, {
  AlarmPermissionStatus? initialStatus,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => AppPermissionsDialog(initialStatus: initialStatus),
  );
}

class AppPermissionsDialog extends ConsumerStatefulWidget {
  final AlarmPermissionStatus? initialStatus;

  const AppPermissionsDialog({super.key, this.initialStatus});

  @override
  ConsumerState<AppPermissionsDialog> createState() =>
      _AppPermissionsDialogState();
}

class _AppPermissionsDialogState extends ConsumerState<AppPermissionsDialog> {
  bool _isRequesting = false;

  Future<void> _grantPermissions() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final alarms = ref.read(localAlarmServiceProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final nav = Navigator.of(context);

    final granted = await alarms.ensurePermissions(requestExact: true);
    await ref.read(appSettingsProvider.notifier).markStartupPermissionsPrompted();

    if (granted) {
      final tasks = ref.read(allActiveTasksProvider).valueOrNull ?? const [];
      unawaited(alarms.syncAllTaskAlarms(tasks, isPersian: isFa));
    }

    if (!mounted) return;
    nav.pop(granted);

    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
            backgroundColor: DamchinColors.midnightNavy,
            content: Row(
              children: [
                Icon(
                  granted
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                  size: 20,
                  color: granted
                      ? DamchinColors.doneEmerald
                      : DamchinColors.routineAmber,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    granted
                        ? (isFa
                            ? 'مجوزهای یادآور با موفقیت فعال شدند.'
                            : 'Reminder permissions enabled successfully.')
                        : (isFa
                            ? 'مجوز اعلان تایید نشد؛ هر زمان از تنظیمات می‌توانید آن را فعال کنید.'
                            : 'Notification access was not granted; you can enable it later in Settings.'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: DamchinColors.pureWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }

  Future<void> _skipForNow() async {
    await ref.read(appSettingsProvider.notifier).markStartupPermissionsPrompted();
    if (!mounted) return;
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final status = widget.initialStatus;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.neoCardBg,
            borderRadius: BorderRadius.circular(DamchinRadius.sheet),
            border: Border.all(color: tokens.neoCardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DamchinRadius.sheet),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: DamchinColors.brandGradient,
                                borderRadius:
                                    BorderRadius.circular(DamchinRadius.md),
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                size: 22,
                                color: DamchinColors.pureWhite,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                l10n.permissionsDialogTitle,
                                style: context.textTheme.titleLarge?.copyWith(
                                  color: tokens.lightZoneTextPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.permissionsDialogSubtitle,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.lightZoneTextSecondary,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _PermissionReasonTile(
                          icon: Icons.notifications_active_rounded,
                          accent: DamchinColors.violetMid,
                          title: l10n.permNotificationsTitle,
                          reason: l10n.permNotificationsReason,
                          isGranted: status?.notificationsGranted ?? false,
                          grantedLabel: l10n.permStatusGranted,
                        ),
                        const SizedBox(height: 10),
                        _PermissionReasonTile(
                          icon: Icons.alarm_on_rounded,
                          accent: DamchinColors.cyanTint,
                          title: l10n.permExactAlarmsTitle,
                          reason: l10n.permExactAlarmsReason,
                          isGranted: status?.exactAlarmsGranted ?? false,
                          grantedLabel: l10n.permStatusGranted,
                        ),
                        const SizedBox(height: 10),
                        _PermissionReasonTile(
                          icon: Icons.fingerprint_rounded,
                          accent: DamchinColors.doneEmerald,
                          title: l10n.permBiometricsTitle,
                          reason: l10n.permBiometricsReason,
                          isGranted: false,
                          grantedLabel: l10n.permStatusGranted,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: tokens.recessedLightBg, width: 1),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale =
                          MediaQuery.textScalerOf(context).scale(14) / 14.0;
                      final stackActions =
                          constraints.maxWidth < 300 || textScale >= 1.25;

                      final notNowBtn = OutlinedButton(
                        key: const ValueKey('permissions_not_now_btn'),
                        onPressed: _isRequesting ? null : _skipForNow,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: tokens.lightZoneTextSecondary,
                          side: BorderSide(color: tokens.neoCardBorder, width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(DamchinRadius.lg),
                          ),
                        ),
                        child: Text(
                          l10n.permissionsNotNow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );

                      final allowBtn = Damchin3DButton(
                        key: const ValueKey('permissions_allow_btn'),
                        label: l10n.permissionsAllowCta,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                          color: DamchinColors.pureWhite,
                        ),
                        onPressed: _isRequesting ? null : _grantPermissions,
                      );

                      if (stackActions) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            allowBtn,
                            const SizedBox(height: 8),
                            notNowBtn,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(flex: 2, child: notNowBtn),
                          const SizedBox(width: 10),
                          Expanded(flex: 3, child: allowBtn),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionReasonTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String reason;
  final bool isGranted;
  final String grantedLabel;

  const _PermissionReasonTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.reason,
    required this.isGranted,
    required this.grantedLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.recessedLightBg,
        borderRadius: BorderRadius.circular(DamchinRadius.lg),
        border: Border.all(
          color: isGranted
              ? DamchinColors.doneEmerald.withValues(alpha: 0.4)
              : tokens.neoCardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(DamchinRadius.md),
            ),
            child: Icon(icon, size: 19, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: context.textTheme.titleSmall?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isGranted) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.doneBadgeBg,
                          borderRadius:
                              BorderRadius.circular(DamchinRadius.full),
                        ),
                        child: Text(
                          grantedLabel,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: tokens.doneBadgeText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: tokens.lightZoneTextSecondary,
                    height: 1.45,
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
