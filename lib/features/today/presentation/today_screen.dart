import 'package:flutter/material.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/app_permissions_dialog.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../task_editor/presentation/task_editor_sheet.dart';
import 'stats_analytics_screen.dart';
import 'task_detail_dialog.dart';
import 'today_controller.dart';
import 'today_filter_sheet.dart';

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
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    ref.listenManual<DamchinTaskSaveResult?>(
      recentlySavedTaskProvider,
      (previous, next) {
        if (next == null || next.isDeleted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;
          final grouped = ref.read(groupedTodayTasksProvider).valueOrNull;
          if (grouped == null || grouped.isEmpty) return;

          final l10n = AppLocalizations.of(context);
          final entries = _flattenGroupedTasks(l10n, grouped);
          final idx = entries.indexWhere((e) => e.task?.task.id == next.taskId);
          if (idx == -1) return;

          final targetOffset = (280.0 + idx * 72.0).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
          );
        });
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _checkStartupPermissions());
  }

  Future<void> _checkStartupPermissions() async {
    if (!mounted) return;
    final settings = ref.read(appSettingsProvider);
    if (settings.hasPromptedStartupPermissions || !settings.localAlarmsEnabled) {
      return;
    }

    final alarms = ref.read(localAlarmServiceProvider);
    final status = await alarms.checkPermissionsStatus();
    if (!mounted || !status.platformSupported) return;

    if (status.allGranted) {
      await ref.read(appSettingsProvider.notifier).markStartupPermissionsPrompted();
      return;
    }

    await showAppPermissionsDialog(context, initialStatus: status);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleTask(TaskWithDetails item, bool nextDone) async {
    final db = ref.read(damchinDatabaseProvider);
    final alarms = ref.read(localAlarmServiceProvider);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topThree = ref.watch(topThreePrioritiesProvider);
    final groupedAsync = ref.watch(groupedTodayTasksProvider);
    final filter = ref.watch(todayFilterProvider);
    final hasSearchQuery = filter.searchQuery.isNotEmpty;
    final hasActiveFilters = filter.hasActiveFilters;
    final recentlySavedId = ref.watch(recentlySavedTaskProvider.select((s) => s?.taskId));
    final dateSubtitle = DamchinFormatters.formatFullDayDate(context, DateTime.now());

    final bottomSlivers = <Widget>[
      if (topThree.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: DamchinSpacing.gutterLg),
            child: RepaintBoundary(
              child: _TopThreePrioritiesStrip(
                items: topThree,
                onItemTap: (item) => showDamchinTaskDetailDialog(
                  context,
                  taskId: item.task.id,
                  initialItem: item,
                ),
              ),
            ),
          ),
        ),
      if (hasActiveFilters)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: DamchinSpacing.gutterMd),
            child: _ActiveFilterBanner(filter: filter),
          ),
        ),
      ...groupedAsync.when(
        loading: () => const [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
        error: (err, _) => [
          SliverToBoxAdapter(
            child: NeoCard(
              child: Text(
                err.toString(),
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ),
          ),
        ],
        data: (grouped) {
          if (grouped.isEmpty) {
            return [
              SliverToBoxAdapter(
                child: _EmptyTodayState(
                  hasActiveFilterOrSearch: hasActiveFilters || hasSearchQuery,
                  onResetFilters: () {
                    _searchController.clear();
                    ref.read(todayFilterProvider.notifier).resetFilters(clearSearch: true);
                  },
                  onCreateTask: () => showDamchinTaskEditorSheet(context),
                ),
              ),
            ];
          }

          final entries = _flattenGroupedTasks(l10n, grouped);
          return [
            SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                if (entry.headerLabel != null) {
                  return Padding(
                    padding: EdgeInsets.only(
                      top: entry.hasTopGap ? DamchinSpacing.gutterLg - 10 : 0,
                      bottom: 10,
                    ),
                    child: Text(
                      entry.headerLabel!,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.damchinTokens.lightZoneTextSecondary,
                      ),
                    ),
                  );
                }
                final item = entry.task!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RepaintBoundary(
                    child: _TodayTaskCard(
                      key: ValueKey(item.task.id),
                      item: item,
                      isHighlighted: recentlySavedId == item.task.id,
                      onToggle: (done) => _toggleTask(item, done),
                      onTap: () => showDamchinTaskDetailDialog(
                        context,
                        taskId: item.task.id,
                        initialItem: item,
                      ),
                    ),
                  ),
                );
              },
            ),
          ];
        },
      ),
    ];

    final screenWidth = MediaQuery.sizeOf(context).width;
    final headerButtonSize = screenWidth < 360 ? 38.0 : DamchinSpacing.minTouchTarget;

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.darkTopLightBottom,
      bottomSafePadding: 136,
      scrollController: _scrollController,
      bottomNavigationBar: widget.bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const DamchinVectorIcon(DamchinAssets.brandVaultLogo, size: 22),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              l10n.todayTitle,
                              maxLines: 1,
                              style: context.textTheme.headlineLarge?.copyWith(
                                color: DamchinColors.pureWhite,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: DamchinColors.lavenderMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            dateSubtitle,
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
              const SizedBox(width: 6),
              DamchinCircleIconButton(
                size: headerButtonSize,
                isDarkGlass: true,
                tooltip: l10n.statsButtonTooltip,
                onTap: () => showStatsAnalyticsScreen(context),
                icon: Icon(
                  Icons.insights_rounded,
                  size: screenWidth < 360 ? 18 : 20,
                  color: DamchinColors.violetBloom,
                ),
              ),
              const SizedBox(width: 6),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  DamchinCircleIconButton(
                    size: headerButtonSize,
                    isDarkGlass: true,
                    tooltip: l10n.filtersTooltip,
                    onTap: () => showTodayFilterSheet(context),
                    icon: Icon(
                      Icons.tune_rounded,
                      size: screenWidth < 360 ? 18 : 20,
                      color: hasActiveFilters
                          ? DamchinColors.violetBloom
                          : DamchinColors.pureWhite,
                    ),
                  ),
                  if (hasActiveFilters)
                    PositionedDirectional(
                      top: -2,
                      end: -2,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: DamchinColors.violetMid,
                            borderRadius: BorderRadius.circular(DamchinRadius.full),
                            border: Border.all(
                              color: DamchinColors.midnightDeep,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            DamchinFormatters.formatDigits(
                              context,
                              filter.activeFilterCount,
                            ),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: DamchinColors.pureWhite,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
              DamchinCircleIconButton(
                size: headerButtonSize,
                isDarkGlass: true,
                tooltip: l10n.navVault,
                onTap: widget.onOpenVault,
                icon: Icon(
                  Icons.settings_outlined,
                  size: screenWidth < 360 ? 18 : 20,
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
                if (hasSearchQuery)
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
                    onTap: () => showTodayFilterSheet(context),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.filter_list_rounded,
                        size: 18,
                        color: hasActiveFilters
                            ? DamchinColors.violetBloom
                            : DamchinColors.lavenderMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          const RepaintBoundary(child: _DailyOverviewHeroCard()),
          const SizedBox(height: 12),
          RepaintBoundary(
            child: WeeklyOverviewMiniChartCard(
              onOpenFullStats: () => showStatsAnalyticsScreen(context),
            ),
          ),
        ],
      ),
      bottomSlivers: bottomSlivers,
    );
  }

  List<_TodaySliverEntry> _flattenGroupedTasks(
    AppLocalizations l10n,
    GroupedTodayTasks grouped,
  ) {
    final entries = <_TodaySliverEntry>[];
    void addGroup(String label, List<TaskWithDetails> items) {
      if (items.isEmpty) return;
      entries.add(_TodaySliverEntry.header(label, hasTopGap: entries.isNotEmpty));
      for (final item in items) {
        entries.add(_TodaySliverEntry.task(item));
      }
    }

    addGroup(l10n.groupMorning, grouped.morning);
    addGroup(l10n.groupAfternoon, grouped.afternoon);
    addGroup(l10n.groupEvening, grouped.evening);
    return entries;
  }
}

class _TodaySliverEntry {
  final String? headerLabel;
  final bool hasTopGap;
  final TaskWithDetails? task;

  const _TodaySliverEntry.header(this.headerLabel, {required this.hasTopGap})
      : task = null;

  const _TodaySliverEntry.task(this.task)
      : headerLabel = null,
        hasTopGap = false;
}

class _DailyOverviewHeroCard extends ConsumerWidget {
  const _DailyOverviewHeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(todayOverviewProvider);
    final l10n = AppLocalizations.of(context);
    final percentText = DamchinFormatters.formatDigits(
      context,
      '${(overview.progress * 100).round()}%',
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final ringSize = screenWidth < 360 ? 68.0 : 80.0;

    return DarkGlassCard(
      padding: EdgeInsets.all(screenWidth < 360 ? 12 : 16),
      child: Row(
        children: [
          DamchinAnimatedProgressRing(
            progress: overview.progress,
            size: ringSize,
            strokeWidth: screenWidth < 360 ? 7 : 8,
            centerChild: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                percentText,
                style: context.textTheme.titleLarge?.copyWith(
                  color: DamchinColors.pureWhite,
                ),
              ),
            ),
          ),
          SizedBox(width: screenWidth < 360 ? 12 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.todayCompletedSummary(
                        DamchinFormatters.formatDigits(context, overview.completedCount),
                        DamchinFormatters.formatDigits(context, overview.totalCount),
                      ),
                      style: context.textTheme.titleMedium?.copyWith(
                        color: DamchinColors.pureWhite,
                      ),
                    ),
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
        Text(
          l10n.topThreePriorities,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleMedium?.copyWith(
            color: tokens.lightZoneTextPrimary,
          ),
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

class _TodayTaskCard extends StatelessWidget {
  final TaskWithDetails item;
  final bool isHighlighted;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  const _TodayTaskCard({
    super.key,
    required this.item,
    this.isHighlighted = false,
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
    final pct = item.progressPercent;
    final ratio = item.progressRatio;
    final pctText = DamchinFormatters.formatDigits(context, '$pct%');
    final isCompleteProgress = task.isCompleted || pct == 100;

    final card = NeoCard(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 12, 14, 12),
      accentStripColor: isHighlighted ? DamchinColors.violetMid : null,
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
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isCompleteProgress
                            ? tokens.doneBadgeBg
                            : (pct > 0
                                ? DamchinColors.violetMid.withValues(alpha: 0.14)
                                : tokens.recessedLightBg),
                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                      ),
                      child: Text(
                        pctText,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: isCompleteProgress
                              ? tokens.doneBadgeText
                              : (pct > 0
                                  ? DamchinColors.violetMid
                                  : tokens.lightZoneTextSecondary),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!task.isCompleted && task.priority == TaskPriority.urgent) ...[
                      const SizedBox(width: 6),
                      DamchinSemanticBadge(
                        label: l10n.priorityUrgent,
                        tone: DamchinBadgeTone.urgent,
                      ),
                    ] else if (!task.isCompleted && task.isRoutine) ...[
                      const SizedBox(width: 6),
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
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(DamchinRadius.full),
                  child: Container(
                    height: 4.5,
                    color: tokens.recessedLightBg,
                    alignment: AlignmentDirectional.centerStart,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      widthFactor: ratio.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: isCompleteProgress ? null : DamchinColors.brandGradient,
                          color: isCompleteProgress ? DamchinColors.doneEmerald : null,
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                        ),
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

    if (!isHighlighted) return card;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.94, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DamchinRadius.lg),
              boxShadow: [
                BoxShadow(
                  color: DamchinColors.violetMid.withValues(alpha: 0.28),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}

class _ActiveFilterBanner extends ConsumerWidget {
  final TodayFilterState filter;

  const _ActiveFilterBanner({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final notifier = ref.read(todayFilterProvider.notifier);
    final spaces = ref.watch(spacesWithCountsProvider).valueOrNull ?? const [];

    final chips = <Widget>[];

    if (filter.mode != TodayFilterMode.all) {
      final modeLabel = switch (filter.mode) {
        TodayFilterMode.active => l10n.filterRemaining,
        TodayFilterMode.completed => l10n.filterCompleted,
        TodayFilterMode.routine => l10n.filterRoutine,
        TodayFilterMode.all => '',
      };
      chips.add(
        _RemovableFilterPill(
          label: modeLabel,
          onRemove: () => notifier.setFilterMode(TodayFilterMode.all),
        ),
      );
    }

    if (filter.priority != null) {
      final priorityLabel = switch (filter.priority!) {
        TaskPriority.urgent => l10n.priorityUrgent,
        TaskPriority.high => l10n.priorityHigh,
        TaskPriority.medium => l10n.priorityMedium,
        TaskPriority.low => l10n.priorityLow,
      };
      chips.add(
        _RemovableFilterPill(
          label: '${l10n.priorityLabel}: $priorityLabel',
          tone: filter.priority == TaskPriority.urgent
              ? DamchinBadgeTone.urgent
              : DamchinBadgeTone.neutral,
          onRemove: () => notifier.setPriority(null),
        ),
      );
    }

    if (filter.spaceId != null) {
      String spaceTitle = filter.spaceId!;
      for (final s in spaces) {
        if (s.space.id == filter.spaceId) {
          spaceTitle = isFa ? s.space.titleFa : s.space.titleEn;
          break;
        }
      }
      chips.add(
        _RemovableFilterPill(
          label: spaceTitle,
          onRemove: () => notifier.setSpaceId(null),
        ),
      );
    }

    if (filter.onlyWithReminder) {
      chips.add(
        _RemovableFilterPill(
          label: l10n.filterWithReminder,
          onRemove: notifier.toggleOnlyWithReminder,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...chips,
        GestureDetector(
          onTap: () => notifier.resetFilters(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              l10n.filtersResetAll,
              style: context.textTheme.labelSmall?.copyWith(
                color: DamchinColors.urgentCoral,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RemovableFilterPill extends StatelessWidget {
  final String label;
  final DamchinBadgeTone tone;
  final VoidCallback onRemove;

  const _RemovableFilterPill({
    required this.label,
    this.tone = DamchinBadgeTone.neutral,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final (Color bg, Color fg) = switch (tone) {
      DamchinBadgeTone.urgent => (tokens.urgentBadgeBg, tokens.urgentBadgeText),
      DamchinBadgeTone.routine => (tokens.routineBadgeBg, tokens.routineBadgeText),
      DamchinBadgeTone.done => (tokens.doneBadgeBg, tokens.doneBadgeText),
      DamchinBadgeTone.neutral => (tokens.recessedLightBg, tokens.lightZoneTextPrimary),
    };

    return GestureDetector(
      onTap: onRemove,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
          border: Border.all(color: tokens.neoCardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: context.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.close_rounded, size: 14, color: fg),
          ],
        ),
      ),
    );
  }
}

class _EmptyTodayState extends StatelessWidget {
  final bool hasActiveFilterOrSearch;
  final VoidCallback onResetFilters;
  final VoidCallback onCreateTask;

  const _EmptyTodayState({
    required this.hasActiveFilterOrSearch,
    required this.onResetFilters,
    required this.onCreateTask,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    return NeoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          if (hasActiveFilterOrSearch)
            const Icon(
              Icons.filter_alt_off_rounded,
              size: 44,
              color: DamchinColors.violetMid,
            )
          else
            const DamchinVectorIcon(DamchinAssets.brandVaultLogo, size: 48),
          const SizedBox(height: 12),
          Text(
            hasActiveFilterOrSearch ? l10n.filterEmptyResults : l10n.taskTitleHint,
            textAlign: TextAlign.center,
            style: context.textTheme.titleMedium?.copyWith(
              color: tokens.lightZoneTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Damchin3DButton(
            label: hasActiveFilterOrSearch ? l10n.filtersResetAll : l10n.newButton,
            expand: false,
            onPressed: hasActiveFilterOrSearch ? onResetFilters : onCreateTask,
          ),
        ],
      ),
    );
  }
}
