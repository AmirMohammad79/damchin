import 'package:flutter/material.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../task_editor/presentation/task_editor_sheet.dart';
import 'today_controller.dart';

class TodayScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenVault;
  final Widget bottomNavigationBar;

  const TodayScreen({
    super.key,
    required this.onOpenVault,
    required this.bottomNavigationBar,
  });

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleTask(TaskWithDetails item, bool nextDone) async {
    final db = ref.read(damchinDatabaseProvider);
    final alarms = ref.read(localAlarmServiceProvider);
    await db.toggleTaskCompletion(item.task.id, nextDone);
    if (nextDone) {
      await alarms.cancelTaskAlarm(item.task.id);
    } else if (item.task.alarmTime != null) {
      await alarms.scheduleTaskAlarm(
        taskId: item.task.id,
        title: item.task.title,
        body: item.task.note,
        alarmTime: item.task.alarmTime!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(todayOverviewProvider);
    final topThree = ref.watch(topThreePrioritiesProvider);
    final groupedAsync = ref.watch(groupedTodayTasksProvider);
    final filterState = ref.watch(todayFilterProvider);

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.darkTopLightBottom,
      bottomSafePadding: 136,
      bottomNavigationBar: widget.bottomNavigationBar,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.todayTitle,
                      style: context.textTheme.headlineLarge?.copyWith(
                        color: DamchinColors.pureWhite,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          size: 14,
                          color: DamchinColors.doneEmerald,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${DamchinFormatters.formatFullDayDate(context, DateTime.now())} • ${l10n.onDeviceOnly}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: DamchinColors.lavenderMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DamchinSpacing.gutterSm),
              DamchinCircleIconButton(
                isDarkGlass: true,
                tooltip: l10n.priorityLabel,
                onTap: () => ref.read(todayFilterProvider.notifier).cycleFilterMode(),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: filterState.mode == TodayFilterMode.all
                      ? DamchinColors.pureWhite
                      : DamchinColors.violetBloom,
                ),
              ),
              const SizedBox(width: DamchinSpacing.gutterSm),
              DamchinCircleIconButton(
                isDarkGlass: true,
                tooltip: l10n.navVault,
                onTap: widget.onOpenVault,
                icon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: DamchinColors.pureWhite,
                ),
              ),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          RecessedContainer(
            isDarkSurface: true,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: DamchinColors.lavenderMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) =>
                        ref.read(todayFilterProvider.notifier).setSearchQuery(v),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: DamchinColors.pureWhite,
                    ),
                    cursorColor: DamchinColors.violetBloom,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      border: InputBorder.none,
                      hintText: l10n.todaySearchHint,
                      hintStyle: context.textTheme.bodySmall?.copyWith(
                        color: DamchinColors.lavenderMuted,
                      ),
                    ),
                  ),
                ),
                if (filterState.searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      ref.read(todayFilterProvider.notifier).setSearchQuery('');
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: DamchinColors.lavenderMuted,
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () =>
                        ref.read(todayFilterProvider.notifier).cycleFilterMode(),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.filter_list_rounded,
                        size: 18,
                        color: DamchinColors.lavenderMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          _DailyOverviewHeroCard(overview: overview),
        ],
      ),
      bottomZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (topThree.isNotEmpty) ...[
            _TopThreePrioritiesStrip(
              items: topThree,
              onItemTap: (item) => showDamchinTaskEditorSheet(
                context,
                existingTask: item,
              ),
            ),
            const SizedBox(height: DamchinSpacing.gutterLg),
          ],
          if (filterState.mode != TodayFilterMode.all) ...[
            _ActiveFilterBanner(
              mode: filterState.mode,
              onClear: () => ref
                  .read(todayFilterProvider.notifier)
                  .setFilterMode(TodayFilterMode.all),
            ),
            const SizedBox(height: DamchinSpacing.gutterMd),
          ],
          groupedAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => NeoCard(
              child: Text(
                err.toString(),
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ),
            data: (grouped) {
              if (grouped.isEmpty) {
                return _EmptyTodayState(
                  onCreateTask: () => showDamchinTaskEditorSheet(context),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (grouped.morning.isNotEmpty)
                    _TaskTimeGroup(
                      label: l10n.groupMorning,
                      tasks: grouped.morning,
                      onToggle: _toggleTask,
                      onTapTask: (t) => showDamchinTaskEditorSheet(
                        context,
                        existingTask: t,
                      ),
                    ),
                  if (grouped.afternoon.isNotEmpty) ...[
                    const SizedBox(height: DamchinSpacing.gutterLg),
                    _TaskTimeGroup(
                      label: l10n.groupAfternoon,
                      tasks: grouped.afternoon,
                      onToggle: _toggleTask,
                      onTapTask: (t) => showDamchinTaskEditorSheet(
                        context,
                        existingTask: t,
                      ),
                    ),
                  ],
                  if (grouped.evening.isNotEmpty) ...[
                    const SizedBox(height: DamchinSpacing.gutterLg),
                    _TaskTimeGroup(
                      label: l10n.groupEvening,
                      tasks: grouped.evening,
                      onToggle: _toggleTask,
                      onTapTask: (t) => showDamchinTaskEditorSheet(
                        context,
                        existingTask: t,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DailyOverviewHeroCard extends StatelessWidget {
  final TodayOverviewSummary overview;

  const _DailyOverviewHeroCard({required this.overview});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final percentText = DamchinFormatters.formatDigits(
      context,
      '${(overview.progress * 100).round()}%',
    );

    return DarkGlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          DamchinAnimatedProgressRing(
            progress: overview.progress,
            size: 80,
            strokeWidth: 8,
            centerChild: Text(
              percentText,
              style: context.textTheme.titleLarge?.copyWith(
                color: DamchinColors.pureWhite,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.todayCompletedSummary(
                          DamchinFormatters.formatDigits(context, overview.completedCount),
                          DamchinFormatters.formatDigits(context, overview.totalCount),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: DamchinColors.pureWhite,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: DamchinColors.midnightDeep,
                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                        border: Border.all(color: DamchinColors.darkOutlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DamchinVectorIcon(DamchinAssets.streakFlame, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            l10n.streakDays(
                              DamchinFormatters.formatDigits(
                                context,
                                overview.activeStreakDays,
                              ),
                            ),
                            style: context.textTheme.labelSmall?.copyWith(
                              color: DamchinColors.pureWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.todayPlannedDuration(
                    DamchinFormatters.formatDigits(context, overview.plannedHours),
                    DamchinFormatters.formatDigits(context, overview.plannedRemainderMinutes),
                  ),
                  style: context.textTheme.bodySmall?.copyWith(
                    color: DamchinColors.lavenderMuted,
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Container(
                      height: 8,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: DamchinColors.midnightDeep,
                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        width: constraints.maxWidth * overview.progress,
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: DamchinColors.brandGradient,
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                          boxShadow: [
                            BoxShadow(
                              color: DamchinColors.violetBloom.withValues(alpha: 0.7),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopThreePrioritiesStrip extends StatelessWidget {
  final List<TaskWithDetails> items;
  final ValueChanged<TaskWithDetails> onItemTap;

  const _TopThreePrioritiesStrip({
    required this.items,
    required this.onItemTap,
  });

  Color _dotColor(TaskWithDetails item) {
    if (item.task.priority == TaskPriority.urgent) return DamchinColors.urgentCoral;
    if (item.task.isRoutine) return DamchinColors.routineAmber;
    return Color(item.space.accentColorHex);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.topThreePriorities,
              style: context.textTheme.titleMedium?.copyWith(
                color: tokens.lightZoneTextPrimary,
              ),
            ),
            Text(
              l10n.storedLocally,
              style: context.textTheme.labelSmall?.copyWith(
                color: context.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: items.map((item) {
              final accent = _dotColor(item);
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8, bottom: 4),
                child: NeoCard(
                  borderRadius: DamchinRadius.full,
                  accentStripColor: accent,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  onTap: () => onItemTap(item),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.task.title,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: tokens.lightZoneTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _TaskTimeGroup extends StatelessWidget {
  final String label;
  final List<TaskWithDetails> tasks;
  final Future<void> Function(TaskWithDetails, bool) onToggle;
  final ValueChanged<TaskWithDetails> onTapTask;

  const _TaskTimeGroup({
    required this.label,
    required this.tasks,
    required this.onToggle,
    required this.onTapTask,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: tokens.lightZoneTextSecondary,
          ),
        ),
        const SizedBox(height: 10),
        ...tasks.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TodayTaskCard(
              item: item,
              onToggle: (done) => onToggle(item, done),
              onTap: () => onTapTask(item),
            ),
          ),
        ),
      ],
    );
  }
}

class _TodayTaskCard extends StatelessWidget {
  final TaskWithDetails item;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  const _TodayTaskCard({
    required this.item,
    required this.onToggle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final task = item.task;
    final spaceTitle = isFa ? item.space.titleFa : item.space.titleEn;

    return NeoCard(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 12, 14, 12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          NeoCheckbox(
            isChecked: task.isCompleted,
            onChanged: onToggle,
            semanticsLabel: task.title,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: task.isCompleted
                              ? tokens.lightZoneTextSecondary
                              : tokens.lightZoneTextPrimary,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                    if (!task.isCompleted && task.priority == TaskPriority.urgent) ...[
                      const SizedBox(width: 8),
                      DamchinSemanticBadge(
                        label: l10n.priorityUrgent,
                        tone: DamchinBadgeTone.urgent,
                      ),
                    ] else if (!task.isCompleted && task.isRoutine) ...[
                      const SizedBox(width: 8),
                      DamchinSemanticBadge(
                        label: l10n.badgeRoutine,
                        tone: DamchinBadgeTone.routine,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                if (task.isCompleted)
                  Text(
                    task.completedAt != null
                        ? '$spaceTitle • ${l10n.completedAtTime(DamchinFormatters.formatTime(context, task.completedAt!))}'
                        : spaceTitle,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tokens.doneBadgeText,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        spaceTitle,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: tokens.lightZoneTextSecondary,
                        ),
                      ),
                      if (task.alarmTime != null) ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const DamchinVectorIcon(DamchinAssets.taskAlarm, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              DamchinFormatters.formatTime(context, task.alarmTime!),
                              style: context.textTheme.bodySmall?.copyWith(
                                color: tokens.lightZoneTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.subtasks.isNotEmpty) ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Text(
                          l10n.subtasksProgress(
                            DamchinFormatters.formatDigits(context, item.completedSubtasksCount),
                            DamchinFormatters.formatDigits(context, item.subtasks.length),
                          ),
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.lightZoneTextSecondary,
                          ),
                        ),
                      ],
                      if (task.repeatRule != 'none') ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const DamchinVectorIcon(DamchinAssets.taskRepeat, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              l10n.repeatDaily,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: tokens.routineBadgeText,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Text(
                          l10n.durationMinutesShort(
                            DamchinFormatters.formatDigits(context, task.durationMinutes),
                          ),
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.lightZoneTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterBanner extends StatelessWidget {
  final TodayFilterMode mode;
  final VoidCallback onClear;

  const _ActiveFilterBanner({required this.mode, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (mode) {
      TodayFilterMode.active => l10n.todayTitle,
      TodayFilterMode.urgent => l10n.priorityUrgent,
      TodayFilterMode.completed => l10n.spaceArchive,
      TodayFilterMode.all => '',
    };

    return Row(
      children: [
        DamchinSemanticBadge(label: label, tone: DamchinBadgeTone.neutral),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onClear,
          child: Icon(
            Icons.close_rounded,
            size: 16,
            color: context.damchinTokens.lightZoneTextSecondary,
          ),
        ),
      ],
    );
  }
}

class _EmptyTodayState extends StatelessWidget {
  final VoidCallback onCreateTask;

  const _EmptyTodayState({required this.onCreateTask});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    return NeoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          const DamchinVectorIcon(DamchinAssets.brandVaultLogo, size: 48),
          const SizedBox(height: 12),
          Text(
            l10n.taskTitleHint,
            textAlign: TextAlign.center,
            style: context.textTheme.titleMedium?.copyWith(
              color: tokens.lightZoneTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Damchin3DButton(
            label: l10n.newButton,
            expand: false,
            onPressed: onCreateTask,
          ),
        ],
      ),
    );
  }
}
