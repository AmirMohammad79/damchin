import 'dart:async';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../task_editor/presentation/task_copy_actions.dart';
import '../../task_editor/presentation/task_editor_sheet.dart';
import 'today_controller.dart';

Future<void> showDamchinTaskDetailDialog(
  BuildContext context, {
  required String taskId,
  TaskWithDetails? initialItem,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => DamchinTaskDetailDialog(
      taskId: taskId,
      initialItem: initialItem,
    ),
  );
}

class DamchinTaskDetailDialog extends ConsumerStatefulWidget {
  final String taskId;
  final TaskWithDetails? initialItem;

  const DamchinTaskDetailDialog({
    super.key,
    required this.taskId,
    this.initialItem,
  });

  @override
  ConsumerState<DamchinTaskDetailDialog> createState() =>
      _DamchinTaskDetailDialogState();
}

class _DamchinTaskDetailDialogState
    extends ConsumerState<DamchinTaskDetailDialog> {
  static const _uuid = Uuid();
  String? _inlineCopyNotice;

  Future<void> _toggleMainCompletion(
    WidgetRef ref,
    TaskWithDetails item,
  ) async {
    final db = ref.read(damchinDatabaseProvider);
    final alarms = ref.read(localAlarmServiceProvider);
    final nextDone = !item.task.isCompleted;
    await db.toggleTaskCompletion(item.task.id, nextDone);

    if (nextDone) {
      await alarms.cancelTaskAlarm(item.task.id);
    } else if (item.task.alarmTime != null &&
        ref.read(appSettingsProvider).localAlarmsEnabled) {
      final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
      await alarms.scheduleTaskAlarm(
        taskId: item.task.id,
        title: item.task.title,
        body: item.task.note,
        alarmTime: item.task.alarmTime!,
        repeatRule: item.task.repeatRule,
        isPersian: isFa,
      );
    }
  }

  Future<void> _handleCopyAction(TaskWithDetails item) async {
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final task = item.task;

    final option = await showTaskCopyOptionsSheet(
      context,
      taskTitle: task.title,
    );
    if (option == null || !mounted) return;

    if (option == TaskCopyOption.copyToClipboard) {
      final clipboardText = buildTaskClipboardText(
        title: task.title,
        note: task.note,
        subtasks: item.subtasks
            .map((s) => (title: s.title, isCompleted: s.isCompleted))
            .toList(),
      );
      await Clipboard.setData(ClipboardData(text: clipboardText));
      HapticFeedback.lightImpact();
      if (!mounted) return;
      setState(() {
        _inlineCopyNotice = l10n.copyClipboardSuccess(task.title);
      });
      return;
    }

    final forTomorrow = option == TaskCopyOption.duplicateTomorrow;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = forTomorrow
        ? today.add(const Duration(days: 1))
        : (task.scheduledDate ?? today);
    final newTitle = forTomorrow
        ? task.title
        : formatTaskCopyTitle(task.title, isFa: isFa);
    final newTaskId = _uuid.v4();

    DateTime? alarmDateTime;
    int? startMinute = task.startMinuteOfDay;
    if (task.alarmTime != null) {
      alarmDateTime = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        task.alarmTime!.hour,
        task.alarmTime!.minute,
      );
      startMinute = task.alarmTime!.hour * 60 + task.alarmTime!.minute;
    }

    final companion = TasksCompanion(
      id: drift.Value(newTaskId),
      title: drift.Value(newTitle),
      note: drift.Value(task.note),
      spaceId: drift.Value(task.spaceId),
      priority: drift.Value(task.priority),
      isPinnedTop3: drift.Value(task.isPinnedTop3),
      isRoutine: drift.Value(task.repeatRule != 'none'),
      isCompleted: const drift.Value(false),
      scheduledDate: drift.Value(targetDate),
      startMinuteOfDay: drift.Value(startMinute),
      durationMinutes: drift.Value(task.durationMinutes),
      alarmTime: drift.Value(alarmDateTime),
      snoozeMinutes: drift.Value(task.snoozeMinutes),
      repeatRule: drift.Value(task.repeatRule),
      linkedToPomodoro: drift.Value(task.linkedToPomodoro),
      localAttachmentPath: drift.Value(task.localAttachmentPath),
    );

    final subCompanions = List.generate(item.subtasks.length, (i) {
      final s = item.subtasks[i];
      return SubtasksCompanion.insert(
        id: _uuid.v4(),
        taskId: newTaskId,
        title: s.title,
        isCompleted: const drift.Value(false),
        sortOrder: drift.Value(i),
      );
    });

    final db = ref.read(damchinDatabaseProvider);
    final alarms = ref.read(localAlarmServiceProvider);
    final alarmsEnabled = ref.read(appSettingsProvider).localAlarmsEnabled;

    await db.upsertTaskWithSubtasks(companion, subCompanions);
    if (alarmsEnabled && alarmDateTime != null) {
      unawaited(
        alarms.scheduleTaskAlarm(
          taskId: newTaskId,
          title: newTitle,
          body: task.note,
          alarmTime: alarmDateTime,
          repeatRule: task.repeatRule,
          isPersian: isFa,
        ),
      );
    }

    HapticFeedback.mediumImpact();
    if (!mounted) return;

    final saveResult = DamchinTaskSaveResult(
      taskId: newTaskId,
      title: newTitle,
      scheduledDate: targetDate,
      startMinuteOfDay: startMinute,
      spaceId: task.spaceId,
      isNew: true,
      isDuplicate: true,
      isForTomorrow: forTomorrow,
    );

    ref.read(recentlySavedTaskProvider.notifier).notifySaved(saveResult);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final nav = Navigator.of(context);
    nav.pop();
    showDamchinTaskFeedbackSnackBar(
      nav.context,
      result: saveResult,
      messenger: messenger,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final allTasks = ref.watch(allActiveTasksProvider).valueOrNull;
    TaskWithDetails? current = widget.initialItem;
    if (allTasks != null) {
      for (final t in allTasks) {
        if (t.task.id == widget.taskId) {
          current = t;
          break;
        }
      }
    }

    if (current == null) {
      return const SizedBox.shrink();
    }

    final item = current;
    final task = item.task;
    final spaceColor = Color(item.space.accentColorHex);
    final spaceTitle = isFa ? item.space.titleFa : item.space.titleEn;
    final ratio = item.progressRatio;
    final pct = item.progressPercent;
    final pctText = DamchinFormatters.formatDigits(context, '$pct%');
    final isCompleteLook = task.isCompleted || pct == 100;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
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
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: spaceColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: spaceColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            spaceTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.textTheme.labelSmall?.copyWith(
                                              color: spaceColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (task.priority == TaskPriority.urgent)
                                    DamchinSemanticBadge(
                                      label: l10n.priorityUrgent,
                                      tone: DamchinBadgeTone.urgent,
                                    )
                                  else if (task.isRoutine)
                                    DamchinSemanticBadge(
                                      label: l10n.badgeRoutine,
                                      tone: DamchinBadgeTone.routine,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            DamchinCircleIconButton(
                              key: const ValueKey('task_detail_copy_btn'),
                              size: 36,
                              isDarkGlass: false,
                              tooltip: l10n.copyTaskTooltip,
                              onTap: () => _handleCopyAction(item),
                              icon: const Icon(
                                Icons.content_copy_rounded,
                                size: 17,
                                color: DamchinColors.violetMid,
                              ),
                            ),
                            const SizedBox(width: 6),
                            DamchinCircleIconButton(
                              size: 36,
                              isDarkGlass: false,
                              onTap: () => Navigator.of(context).pop(),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: tokens.lightZoneTextSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (_inlineCopyNotice != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.doneBadgeBg,
                              borderRadius: BorderRadius.circular(DamchinRadius.md),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.assignment_turned_in_rounded,
                                  size: 16,
                                  color: tokens.doneBadgeText,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _inlineCopyNotice!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.labelSmall?.copyWith(
                                      color: tokens.doneBadgeText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NeoCheckbox(
                              isChecked: task.isCompleted,
                              semanticsLabel: task.title,
                              onChanged: (_) => _toggleMainCompletion(ref, item),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  task.title,
                                  style: context.textTheme.titleLarge?.copyWith(
                                    color: task.isCompleted
                                        ? tokens.lightZoneTextSecondary
                                        : tokens.lightZoneTextPrimary,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (task.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.recessedLightBg,
                              borderRadius: BorderRadius.circular(DamchinRadius.md),
                            ),
                            child: Text(
                              task.note,
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: tokens.lightZoneTextSecondary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.recessedLightBg,
                            borderRadius: BorderRadius.circular(DamchinRadius.lg),
                            border: Border.all(color: tokens.neoCardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          l10n.taskProgressLabel,
                                          style: context.textTheme.labelMedium?.copyWith(
                                            color: tokens.lightZoneTextPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (item.subtasks.isNotEmpty)
                                          Text(
                                            l10n.subtasksDoneOfTotal(
                                              DamchinFormatters.formatDigits(
                                                context,
                                                item.completedSubtasksCount,
                                              ),
                                              DamchinFormatters.formatDigits(
                                                context,
                                                item.subtasks.length,
                                              ),
                                            ),
                                            style: context.textTheme.labelSmall?.copyWith(
                                              color: tokens.lightZoneTextSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCompleteLook
                                          ? tokens.doneBadgeBg
                                          : DamchinColors.violetMid.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                                    ),
                                    child: Text(
                                      pctText,
                                      style: context.textTheme.labelSmall?.copyWith(
                                        color: isCompleteLook
                                            ? tokens.doneBadgeText
                                            : DamchinColors.violetMid,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: ratio),
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                builder: (context, animatedRatio, _) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                                    child: Container(
                                      height: 9,
                                      color: tokens.neoCardBg,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: FractionallySizedBox(
                                        widthFactor: animatedRatio.clamp(0.0, 1.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: isCompleteLook
                                                ? null
                                                : DamchinColors.brandGradient,
                                            color: isCompleteLook
                                                ? DamchinColors.doneEmerald
                                                : null,
                                            borderRadius: BorderRadius.circular(DamchinRadius.full),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.subtasksHeader(
                            DamchinFormatters.formatDigits(
                              context,
                              item.subtasks.length,
                            ),
                          ),
                          style: context.textTheme.labelMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (item.subtasks.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.recessedLightBg,
                              borderRadius: BorderRadius.circular(DamchinRadius.md),
                            ),
                            child: Text(
                              l10n.noSubtasksMessage,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: tokens.lightZoneTextSecondary,
                              ),
                            ),
                          )
                        else
                          ...item.subtasks.map((sub) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(DamchinRadius.md),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(damchinDatabaseProvider)
                                        .toggleSubtaskCompletion(
                                          sub.id,
                                          !sub.isCompleted,
                                        );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.recessedLightBg,
                                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                                      border: Border.all(
                                        color: sub.isCompleted
                                            ? DamchinColors.doneEmerald.withValues(alpha: 0.4)
                                            : tokens.neoCardBorder,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        AnimatedContainer(
                                          duration: DamchinMotion.tabSwitch,
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: sub.isCompleted
                                                ? DamchinColors.doneEmerald
                                                : tokens.neoCardBg,
                                            border: Border.all(
                                              color: sub.isCompleted
                                                  ? DamchinColors.doneEmerald
                                                  : context.colorScheme.outlineVariant,
                                            ),
                                          ),
                                          child: sub.isCompleted
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  size: 14,
                                                  color: DamchinColors.pureWhite,
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            sub.title,
                                            style: context.textTheme.bodyMedium?.copyWith(
                                              color: sub.isCompleted
                                                  ? tokens.lightZoneTextSecondary
                                                  : tokens.lightZoneTextPrimary,
                                              decoration: sub.isCompleted
                                                  ? TextDecoration.lineThrough
                                                  : TextDecoration.none,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (task.scheduledDate != null)
                              _MetaPill(
                                icon: Icons.calendar_today_rounded,
                                label: DamchinFormatters.formatFullDayDate(
                                  context,
                                  task.scheduledDate!,
                                ),
                              ),
                            if (task.alarmTime != null)
                              _MetaPill(
                                icon: Icons.alarm_rounded,
                                label: DamchinFormatters.formatTime(
                                  context,
                                  task.alarmTime!,
                                ),
                              ),
                            _MetaPill(
                              icon: Icons.schedule_rounded,
                              label: l10n.durationMinutesShort(
                                DamchinFormatters.formatDigits(
                                  context,
                                  task.durationMinutes,
                                ),
                              ),
                            ),
                            if (task.repeatRule != 'none')
                              _MetaPill(
                                icon: Icons.repeat_rounded,
                                label: l10n.repeatDaily,
                              ),
                          ],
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

                      final editButton = OutlinedButton.icon(
                        onPressed: () {
                          final nav = Navigator.of(context);
                          nav.pop();
                          showDamchinTaskEditorSheet(
                            nav.context,
                            existingTask: item,
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: Text(
                          l10n.editTaskButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: tokens.lightZoneTextPrimary,
                          side: BorderSide(color: tokens.neoCardBorder, width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(DamchinRadius.lg),
                          ),
                        ),
                      );

                      final completeButton = Damchin3DButton(
                        label: task.isCompleted
                            ? l10n.markUndoneButton
                            : l10n.markDoneButton,
                        icon: Icon(
                          task.isCompleted
                              ? Icons.undo_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18,
                          color: DamchinColors.pureWhite,
                        ),
                        onPressed: () => _toggleMainCompletion(ref, item),
                      );

                      if (stackActions) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            completeButton,
                            const SizedBox(height: 8),
                            editButton,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: editButton),
                          const SizedBox(width: 10),
                          Expanded(child: completeButton),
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

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tokens.recessedLightBg,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tokens.lightZoneTextSecondary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: tokens.lightZoneTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
