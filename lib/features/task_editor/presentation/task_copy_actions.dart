import 'package:flutter/material.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../today/presentation/today_controller.dart';

enum TaskCopyOption {
  duplicateSameDay,
  duplicateTomorrow,
  copyToClipboard,
}

String formatTaskCopyTitle(String originalTitle, {required bool isFa}) {
  final trimmed = originalTitle.trim();
  if (trimmed.isEmpty) return trimmed;
  final suffix = isFa ? '(کپی)' : '(Copy)';
  if (trimmed.endsWith('(کپی)') || trimmed.endsWith('(Copy)')) {
    return trimmed;
  }
  return '$trimmed $suffix';
}

String buildTaskClipboardText({
  required String title,
  required String note,
  required List<({String title, bool isCompleted})> subtasks,
}) {
  final buffer = StringBuffer()..writeln(title.trim());
  if (note.trim().isNotEmpty) {
    buffer.writeln(note.trim());
  }
  if (subtasks.isNotEmpty) {
    for (final s in subtasks) {
      final mark = s.isCompleted ? '☑' : '☐';
      buffer.writeln('$mark ${s.title.trim()}');
    }
  }
  return buffer.toString().trim();
}

Future<TaskCopyOption?> showTaskCopyOptionsSheet(
  BuildContext context, {
  required String taskTitle,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.damchinTokens;
  final sheetBg = context.isDarkMode
      ? DamchinColors.darkSurfaceLow.withValues(alpha: 0.96)
      : DamchinColors.lavenderMist.withValues(alpha: 0.96);

  return showModalBottomSheet<TaskCopyOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.65),
    builder: (ctx) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(DamchinRadius.sheet),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(DamchinRadius.sheet),
                ),
                border: Border(
                  top: BorderSide(color: tokens.neoCardBorder, width: 1.2),
                ),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  DamchinSpacing.pageMargin,
                  12,
                  DamchinSpacing.pageMargin,
                  20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: context.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.content_copy_rounded,
                        size: 20,
                        color: DamchinColors.violetMid,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.copySheetTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    taskTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tokens.lightZoneTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _CopyOptionTile(
                    key: const ValueKey('copy_option_same_day'),
                    icon: Icons.copy_all_rounded,
                    accent: DamchinColors.violetMid,
                    title: l10n.copyDuplicateSameDayTitle,
                    subtitle: l10n.copyDuplicateSameDaySubtitle,
                    onTap: () => Navigator.of(ctx).pop(TaskCopyOption.duplicateSameDay),
                  ),
                  const SizedBox(height: 10),
                  _CopyOptionTile(
                    key: const ValueKey('copy_option_tomorrow'),
                    icon: Icons.event_repeat_rounded,
                    accent: DamchinColors.cyanTint,
                    title: l10n.copyDuplicateTomorrowTitle,
                    subtitle: l10n.copyDuplicateTomorrowSubtitle,
                    onTap: () => Navigator.of(ctx).pop(TaskCopyOption.duplicateTomorrow),
                  ),
                  const SizedBox(height: 10),
                  _CopyOptionTile(
                    key: const ValueKey('copy_option_clipboard'),
                    icon: Icons.assignment_outlined,
                    accent: DamchinColors.doneEmerald,
                    title: l10n.copyClipboardTitle,
                    subtitle: l10n.copyClipboardSubtitle,
                    onTap: () => Navigator.of(ctx).pop(TaskCopyOption.copyToClipboard),
                  ),
                ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _CopyOptionTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CopyOptionTile({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return NeoCard(
      borderRadius: DamchinRadius.lg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(DamchinRadius.md),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: tokens.lightZoneTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            size: 18,
            color: tokens.lightZoneTextSecondary,
          ),
        ],
      ),
    );
  }
}

void showDamchinTaskFeedbackSnackBar(
  BuildContext context, {
  required DamchinTaskSaveResult result,
  ScaffoldMessengerState? messenger,
}) {
  final state = messenger ?? ScaffoldMessenger.maybeOf(context);
  if (state == null) return;

  final l10n = AppLocalizations.of(context);
  final isFa = Localizations.localeOf(context).languageCode == 'fa';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));

  final String message;
  final IconData icon;
  final Color iconColor;

  if (result.isDeleted) {
    message = isFa
        ? 'کار «${result.title}» حذف شد'
        : 'Deleted "${result.title}"';
    icon = Icons.delete_outline_rounded;
    iconColor = DamchinColors.urgentCoral;
  } else {
    final d = result.scheduledDate!;
    final targetDay = DateTime(d.year, d.month, d.day);
    final isToday = targetDay == today;
    final isTomorrowDay = result.isForTomorrow || targetDay == tomorrow;
    final minute = result.startMinuteOfDay;
    final groupName = minute == null || minute < 12 * 60
        ? l10n.groupMorning
        : minute < 17 * 60
            ? l10n.groupAfternoon
            : l10n.groupEvening;

    if (result.isDuplicate) {
      icon = Icons.content_copy_rounded;
      iconColor = DamchinColors.violetBloom;
      if (isTomorrowDay) {
        message = isFa
            ? 'کپی کار «${result.title}» برای فردا ساخته شد'
            : 'Copied "${result.title}" to tomorrow';
      } else if (isToday) {
        message = isFa
            ? 'کپی کار «${result.title}» در لیست امروز ($groupName) ساخته شد'
            : 'Duplicated "${result.title}" to Today ($groupName)';
      } else {
        final dateText = DamchinFormatters.formatFullDayDate(context, targetDay);
        message = isFa
            ? 'کپی کار «${result.title}» برای $dateText ساخته شد'
            : 'Copied "${result.title}" for $dateText';
      }
    } else {
      icon = Icons.check_circle_rounded;
      iconColor = DamchinColors.doneEmerald;
      if (isToday) {
        message = isFa
            ? '«${result.title}» در لیست امروز ($groupName) ثبت شد'
            : 'Saved "${result.title}" to Today ($groupName)';
      } else {
        final dateText = DamchinFormatters.formatFullDayDate(context, targetDay);
        message = isFa
            ? '«${result.title}» برای $dateText ثبت شد'
            : 'Scheduled "${result.title}" for $dateText';
      }
    }
  }

  _showFloatingSnackBar(state, message: message, icon: icon, iconColor: iconColor);
}

void showClipboardCopiedSnackBar(
  BuildContext context, {
  required String title,
  ScaffoldMessengerState? messenger,
}) {
  final state = messenger ?? ScaffoldMessenger.maybeOf(context);
  if (state == null) return;
  final l10n = AppLocalizations.of(context);
  _showFloatingSnackBar(
    state,
    message: l10n.copyClipboardSuccess(title),
    icon: Icons.assignment_turned_in_rounded,
    iconColor: DamchinColors.doneEmerald,
  );
}

void _showFloatingSnackBar(
  ScaffoldMessengerState state, {
  required String message,
  required IconData icon,
  required Color iconColor,
}) {
  state
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        duration: const Duration(milliseconds: 2800),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DamchinRadius.lg),
        ),
        backgroundColor: DamchinColors.midnightNavy,
        content: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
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
