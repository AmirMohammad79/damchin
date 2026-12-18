import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../task_editor/presentation/task_editor_sheet.dart';
import 'calendar_controller.dart';

class CalendarScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const CalendarScreen({super.key, required this.bottomNavigationBar});

  List<int> _resolveTimelineHours(List<TaskWithDetails> scheduled) {
    final hours = <int>{9, 11, 14, 17};
    for (final item in scheduled) {
      final m = item.task.startMinuteOfDay;
      if (m != null) hours.add(m ~/ 60);
    }
    return hours.toList()..sort();
  }

  Future<void> _assignTaskToHour(
    WidgetRef ref,
    TaskWithDetails item,
    DateTime date,
    int hour,
  ) async {
    HapticFeedback.mediumImpact();
    final oldAlarm = item.task.alarmTime;
    final updatedAlarm = oldAlarm == null
        ? null
        : DateTime(
            date.year,
            date.month,
            date.day,
            oldAlarm.hour,
            oldAlarm.minute,
          );
    await ref.read(damchinDatabaseProvider).scheduleTaskOnTimeline(
          taskId: item.task.id,
          date: date,
          startMinuteOfDay: hour * 60,
          alarmTime: updatedAlarm,
        );
    if (updatedAlarm != null &&
        !item.task.isCompleted &&
        ref.read(appSettingsProvider).localAlarmsEnabled) {
      final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
      await ref.read(localAlarmServiceProvider).scheduleTaskAlarm(
            taskId: item.task.id,
            title: item.task.title,
            body: item.task.note,
            alarmTime: updatedAlarm,
            snoozeMinutes: item.task.snoozeMinutes,
            repeatRule: item.task.repeatRule,
            isPersian: isFa,
          );
    }
  }

  Future<void> _openQuickHourPicker(
    BuildContext context,
    WidgetRef ref,
    TaskWithDetails item,
    DateTime date,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked == null) return;
    final oldAlarm = item.task.alarmTime;
    final updatedAlarm = oldAlarm == null
        ? null
        : DateTime(
            date.year,
            date.month,
            date.day,
            oldAlarm.hour,
            oldAlarm.minute,
          );
    await ref.read(damchinDatabaseProvider).scheduleTaskOnTimeline(
          taskId: item.task.id,
          date: date,
          startMinuteOfDay: picked.hour * 60 + picked.minute,
          alarmTime: updatedAlarm,
        );
    if (updatedAlarm != null &&
        !item.task.isCompleted &&
        ref.read(appSettingsProvider).localAlarmsEnabled) {
      final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
      await ref.read(localAlarmServiceProvider).scheduleTaskAlarm(
            taskId: item.task.id,
            title: item.task.title,
            body: item.task.note,
            alarmTime: updatedAlarm,
            snoozeMinutes: item.task.snoozeMinutes,
            repeatRule: item.task.repeatRule,
            isPersian: isFa,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final calState = ref.watch(calendarControllerProvider);
    final calNotifier = ref.read(calendarControllerProvider.notifier);
    final calendarCells = ref.watch(calendarCellsProvider(isFa));
    final scheduledTasks = ref.watch(selectedDayScheduledTasksProvider);
    final unscheduledTasks = ref.watch(unscheduledTasksProvider);
    final inboxCount = ref.watch(inboxCountProvider);

    final timelineHours = _resolveTimelineHours(scheduledTasks);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
    final isCompactHeader = screenWidth < 460 || textScale > 1.15;

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final monthHeaderControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            DamchinFormatters.formatMonthYear(context, calState.selectedDate),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.headlineLarge?.copyWith(color: tokens.lightZoneTextPrimary),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => calNotifier.shiftPeriod(-1, isJalali: isFa),
          icon: Icon(
            isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
            size: 20,
            color: tokens.lightZoneTextSecondary,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => calNotifier.shiftPeriod(1, isJalali: isFa),
          icon: Icon(
            isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            size: 20,
            color: tokens.lightZoneTextSecondary,
          ),
        ),
      ],
    );

    final viewModeAndInboxControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: tokens.neoCardBg,
            borderRadius: BorderRadius.circular(DamchinRadius.full),
            border: Border.all(color: tokens.neoCardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ViewModeTab(
                label: l10n.calendarMonthView,
                isActive: calState.viewMode == CalendarViewMode.month,
                onTap: () => calNotifier.setViewMode(CalendarViewMode.month),
              ),
              _ViewModeTab(
                label: l10n.calendarWeekView,
                isActive: calState.viewMode == CalendarViewMode.week,
                onTap: () => calNotifier.setViewMode(CalendarViewMode.week),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        NeoCard(
          borderRadius: DamchinRadius.full,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          onTap: () => showDamchinTaskEditorSheet(
            context,
            initialDate: calState.selectedDate,
            initialSpaceId: 'space_inbox',
          ),
          child: Text(
            l10n.calendarInboxButton(DamchinFormatters.formatDigits(context, inboxCount)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: context.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.lightTopDarkBottom,
      bottomSafePadding: 124,
      bottomNavigationBar: bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isCompactHeader) ...[
            monthHeaderControls,
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: viewModeAndInboxControls,
              ),
            ),
          ] else
            Row(
              children: [
                Expanded(child: monthHeaderControls),
                const SizedBox(width: 8),
                viewModeAndInboxControls,
              ],
            ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          RepaintBoundary(
            child: NeoCard(
              borderRadius: DamchinRadius.xl,
              padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: DamchinCalendarGridBuilder.weekdayHeaders(isFa: isFa)
                      .asMap()
                      .entries
                      .map((entry) {
                    final isWeekendHeader = isFa ? entry.key == 6 : entry.key >= 5;
                    return Expanded(
                      child: Center(
                        child: Text(
                          entry.value,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: isWeekendHeader
                                ? tokens.urgentBadgeText
                                : tokens.lightZoneTextSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                AnimatedSize(
                  duration: DamchinMotion.sheetEnter,
                  curve: DamchinMotion.sheetCurve,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: calendarCells.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      mainAxisExtent: (textScale * 30 + 18).clamp(44.0, 68.0),
                    ),
                    itemBuilder: (context, index) {
                      final cell = calendarCells[index];
                      final isSelected = DateUtils.isSameDay(cell.date, calState.selectedDate);

                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          calNotifier.selectDate(cell.date);
                        },
                        child: AnimatedContainer(
                          duration: DamchinMotion.tabSwitch,
                          decoration: BoxDecoration(
                            color: isSelected ? context.colorScheme.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(DamchinRadius.md),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: DamchinColors.lightPrimary.withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DamchinFormatters.formatDigits(context, cell.displayDay),
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: isSelected
                                      ? context.colorScheme.onPrimary
                                      : !cell.isCurrentMonth
                                          ? tokens.lightZoneTextSecondary.withValues(alpha: 0.4)
                                          : cell.isWeekend
                                              ? tokens.urgentBadgeText
                                              : tokens.lightZoneTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: cell.indicatorDotColor == null
                                      ? Colors.transparent
                                      : (isSelected ? DamchinColors.pureWhite : cell.indicatorDotColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          Text(
            l10n.hourlyScheduleTitle,
            style: context.textTheme.labelMedium?.copyWith(color: tokens.lightZoneTextSecondary),
          ),
          const SizedBox(height: 10),
          ...timelineHours.map((hour) {
            final hourTasks = scheduledTasks
                .where((t) => (t.task.startMinuteOfDay ?? 0) ~/ 60 == hour)
                .toList();
            final hourLabel = DamchinFormatters.formatDigits(
              context,
              '${hour.toString().padLeft(2, '0')}:00',
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DragTarget<TaskWithDetails>(
                onWillAcceptWithDetails: (_) => true,
                onAcceptWithDetails: (details) =>
                    _assignTaskToHour(ref, details.data, calState.selectedDate, hour),
                builder: (context, candidateData, _) {
                  final isHovering = candidateData.isNotEmpty;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: (48 * textScale.clamp(1.0, 1.35)),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            hourLabel,
                            maxLines: 1,
                            softWrap: false,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: isHovering
                                  ? context.colorScheme.primary
                                  : tokens.lightZoneTextSecondary,
                              fontWeight: isHovering ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: hourTasks.isEmpty
                            ? AnimatedContainer(
                                duration: DamchinMotion.tapFeedback,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: isHovering
                                      ? context.colorScheme.primary.withValues(alpha: 0.14)
                                      : tokens.neoCardBg.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(DamchinRadius.lg),
                                  border: Border.all(
                                    color: isHovering
                                        ? context.colorScheme.primary
                                        : context.colorScheme.outlineVariant.withValues(alpha: 0.45),
                                    width: isHovering ? 1.6 : 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  isHovering ? '+' : '—',
                                  style: context.textTheme.labelMedium?.copyWith(
                                    color: isHovering
                                        ? context.colorScheme.primary
                                        : tokens.lightZoneTextSecondary.withValues(alpha: 0.5),
                                  ),
                                ),
                              )
                            : Column(
                                children: hourTasks
                                    .map(
                                      (item) => Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: _HourlyScheduleBlock(
                                          item: item,
                                          isHighlighted: isHovering,
                                          onTap: () => showDamchinTaskEditorSheet(
                                            context,
                                            existingTask: item,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                      ),
                    ],
                  );
                },
              ),
            );
          }),
        ],
      ),
      bottomZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            child: _VerticalDateRibbon(
              selectedDate: calState.selectedDate,
              isFa: isFa,
              onSelectDate: calNotifier.selectDate,
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          DarkGlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.unscheduledDragTitle,
                        style: context.textTheme.labelMedium?.copyWith(color: DamchinColors.pureWhite),
                      ),
                    ),
                    Text(
                      l10n.itemsCount(DamchinFormatters.formatDigits(context, unscheduledTasks.length)),
                      style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (unscheduledTasks.isEmpty)
                  RecessedContainer(
                    isDarkSurface: true,
                    borderRadius: DamchinRadius.lg,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Center(
                      child: Text(
                        isFa ? 'همه کارها زمان‌بندی شده‌اند' : 'All tasks are scheduled',
                        style: context.textTheme.bodySmall?.copyWith(color: DamchinColors.lavenderMuted),
                      ),
                    ),
                  )
                else
                  ...unscheduledTasks.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LongPressDraggable<TaskWithDetails>(
                        data: item,
                        onDragStarted: () => HapticFeedback.lightImpact(),
                        feedback: Material(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: (screenWidth - 64).clamp(200.0, 480.0),
                            child: DarkGlassCard(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              borderRadius: DamchinRadius.lg,
                              child: Text(
                                item.task.title,
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.35,
                          child: _UnscheduledTaskTile(title: item.task.title),
                        ),
                        child: GestureDetector(
                          onTap: () => _openQuickHourPicker(context, ref, item, calState.selectedDate),
                          child: _UnscheduledTaskTile(title: item.task.title),
                        ),
                      ),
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

class _ViewModeTab extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ViewModeTab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? context.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
        ),
        child: Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: isActive ? context.colorScheme.onPrimary : tokens.lightZoneTextSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _HourlyScheduleBlock extends StatelessWidget {
  final TaskWithDetails item;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _HourlyScheduleBlock({
    required this.item,
    required this.isHighlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final task = item.task;
    final spaceTitle = isFa ? item.space.titleFa : item.space.titleEn;

    final Color accent;
    final IconData trailingIcon;
    if (task.isCompleted) {
      accent = DamchinColors.doneEmerald;
      trailingIcon = Icons.check_circle_rounded;
    } else if (task.priority == TaskPriority.urgent) {
      accent = DamchinColors.urgentCoral;
      trailingIcon = Icons.notifications_active_rounded;
    } else {
      accent = Color(item.space.accentColorHex);
      trailingIcon = Icons.alarm_rounded;
    }

    return NeoCard(
      borderRadius: DamchinRadius.lg,
      accentStripColor: accent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$spaceTitle • ${l10n.durationMinutesShort(DamchinFormatters.formatDigits(context, task.durationMinutes))}',
                      style: context.textTheme.bodySmall?.copyWith(color: tokens.lightZoneTextSecondary),
                    ),
                    if (task.startMinuteOfDay != null)
                      Text(
                        DamchinFormatters.formatDigits(
                          context,
                          '${(task.startMinuteOfDay! ~/ 60).toString().padLeft(2, '0')}:${(task.startMinuteOfDay! % 60).toString().padLeft(2, '0')}',
                        ),
                        textDirection: TextDirection.ltr,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (task.alarmTime != null)
                      Text(
                        l10n.alarmPrefix(DamchinFormatters.formatTime(context, task.alarmTime!)),
                        style: context.textTheme.labelSmall?.copyWith(
                          color: tokens.lightZoneTextSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(trailingIcon, size: 19, color: accent),
        ],
      ),
    );
  }
}

class _VerticalDateRibbon extends StatelessWidget {
  final DateTime selectedDate;
  final bool isFa;
  final ValueChanged<DateTime> onSelectDate;

  const _VerticalDateRibbon({
    required this.selectedDate,
    required this.isFa,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalGap = screenWidth < 360 ? 2.5 : 4.0;
    final days = List.generate(
      5,
      (i) => DateTime(selectedDate.year, selectedDate.month, selectedDate.day + (i - 2)),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: days.map((date) {
        final isCenter = DateUtils.isSameDay(date, selectedDate);
        final dayNum = DamchinFormatters.formatDigits(
          context,
          DamchinCalendarGridBuilder.localizedDayNumber(date, isFa: isFa),
        );
        final weekdayName = DamchinCalendarGridBuilder.shortWeekdayName(date, isFa: isFa);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalGap),
            child: DamchinTapScale(
              onTap: () => onSelectDate(date),
              child: Transform.translate(
                offset: Offset(0, isCenter ? -6 : 0),
                child: AnimatedContainer(
                  duration: DamchinMotion.tabSwitch,
                  padding: EdgeInsets.symmetric(vertical: isCenter ? 16 : 12, horizontal: 4),
                  decoration: isCenter
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF635EE8), Color(0xFF504EC4), Color(0xFF3F40A8)],
                          ),
                          border: Border.all(
                            color: DamchinColors.pureWhite.withValues(alpha: 0.35),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: DamchinColors.violetMid.withValues(alpha: 0.45),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        )
                      : BoxDecoration(
                          color: const Color(0xC70A0C1C),
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                          border: Border.all(color: const Color(0x14FFFFFF), width: 1),
                        ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        dayNum,
                        style: (isCenter ? context.textTheme.titleLarge : context.textTheme.titleMedium)?.copyWith(
                          color: isCenter ? DamchinColors.pureWhite : DamchinColors.lavenderMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          weekdayName,
                          maxLines: 1,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: isCenter ? DamchinColors.pureWhite : DamchinColors.lavenderMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _UnscheduledTaskTile extends StatelessWidget {
  final String title;
  const _UnscheduledTaskTile({required this.title});

  @override
  Widget build(BuildContext context) {
    return RecessedContainer(
      isDarkSurface: true,
      borderRadius: DamchinRadius.lg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodySmall?.copyWith(color: DamchinColors.pureWhite),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.drag_indicator_rounded, size: 18, color: DamchinColors.lavenderMuted),
        ],
      ),
    );
  }
}
