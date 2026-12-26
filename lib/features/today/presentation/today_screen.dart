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
import '../../../core/widgets/damchin_app_tour_dialog.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_date_picker_dialog.dart';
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
          final horizon = ref.read(todayHorizonProvider);
          final entries = horizon.isUpcoming
              ? _flattenUpcomingSections(
                  ref.read(upcomingDaySectionsProvider).valueOrNull ?? const [],
                )
              : () {
                  final grouped = ref.read(groupedHorizonTasksProvider).valueOrNull;
                  if (grouped == null || grouped.isEmpty) {
                    return const <_TodaySliverEntry>[];
                  }
                  return _flattenGroupedTasks(AppLocalizations.of(context), grouped);
                }();
          if (entries.isEmpty) return;

          final idx = entries.indexWhere((e) => e.task?.task.id == next.taskId);
          if (idx == -1) return;

          final targetOffset = (320.0 + idx * 72.0).clamp(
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
    final alarms = ref.read(localAlarmServiceProvider);
    final status = await alarms.checkPermissionsStatus();
    if (!mounted || !status.platformSupported) return;

    if (!settings.hasPromptedStartupPermissions && settings.localAlarmsEnabled) {
      if (status.allGranted) {
        await ref.read(appSettingsProvider.notifier).markStartupPermissionsPrompted();
      } else {
        await showAppPermissionsDialog(context, initialStatus: status);
      }
    }

    if (!mounted) return;
    if (!ref.read(appSettingsProvider).hasSeenAppTour) {
      await showDamchinAppTourDialog(context);
    }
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
        snoozeMinutes: item.task.snoozeMinutes,
        repeatRule: item.task.repeatRule,
        isPersian: isFa,
      );
    }
  }

  String _resolveHeaderTitle(
    BuildContext context,
    AppLocalizations l10n,
    TodayHorizonState horizon,
    DateTime today,
  ) {
    if (horizon.isUpcoming) return l10n.upcomingHeaderTitle;
    final diff = horizon.selectedDate.difference(today).inDays;
    if (diff == 0) return l10n.todayTitle;
    if (diff == 1) return l10n.tomorrowLabel;
    if (diff == 2) return l10n.dayAfterTomorrowLabel;
    return DamchinFormatters.formatFullDayDate(context, horizon.selectedDate);
  }

  String _resolveHeaderSubtitle(
    BuildContext context,
    AppLocalizations l10n,
    TodayHorizonState horizon,
    TodayOverviewSummary overview,
    DateTime today,
  ) {
    if (horizon.isUpcoming) {
      return l10n.upcomingDaysOverviewSummary(
        DamchinFormatters.formatDigits(context, overview.totalCount),
        DamchinFormatters.formatDigits(context, overview.upcomingDayCount),
      );
    }
    final diff = horizon.selectedDate.difference(today).inDays;
    if (diff <= 2) {
      return DamchinFormatters.formatFullDayDate(context, horizon.selectedDate);
    }
    return l10n.inDaysCount(DamchinFormatters.formatDigits(context, diff));
  }

  Future<void> _pickCustomDate(BuildContext context, DateTime today) async {
    final horizon = ref.read(todayHorizonProvider);
    final initial = horizon.selectedDate.isBefore(today)
        ? today.add(const Duration(days: 1))
        : horizon.selectedDate;
    final picked = await showDamchinDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      ref.read(todayHorizonProvider.notifier).selectDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = TodayHorizonState.normalize(ref.watch(currentDayProvider));
    final horizon = ref.watch(todayHorizonProvider);
    final overview = ref.watch(horizonOverviewProvider);
    final topThree = ref.watch(horizonTopThreePrioritiesProvider);
    final groupedAsync = ref.watch(groupedHorizonTasksProvider);
    final upcomingAsync = ref.watch(upcomingDaySectionsProvider);
    final filter = ref.watch(todayFilterProvider);
    final hasSearchQuery = filter.searchQuery.isNotEmpty;
    final hasActiveFilters = filter.hasActiveFilters;
    final recentlySavedId = ref.watch(recentlySavedTaskProvider.select((s) => s?.taskId));
    final isDefaultToday = horizon.isSameSelectedDay(today);
    final headerTitle = _resolveHeaderTitle(context, l10n, horizon, today);
    final headerSubtitle =
        _resolveHeaderSubtitle(context, l10n, horizon, overview, today);
    final newTaskInitialDate = ref.watch(preferredTaskCreationDateProvider);

    final topThreeTitle = isDefaultToday
        ? l10n.topThreePriorities
        : horizon.isUpcoming
            ? l10n.topUpcomingPriorities
            : l10n.topPrioritiesForDay(headerTitle);

    final bottomSlivers = <Widget>[
      if (topThree.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: DamchinSpacing.gutterLg),
            child: RepaintBoundary(
              child: _TopThreePrioritiesStrip(
                title: topThreeTitle,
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
      if (horizon.isUpcoming)
        ...upcomingAsync.when(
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
          data: (sections) {
            if (sections.isEmpty) {
              return [
                SliverToBoxAdapter(
                  child: _EmptyTodayState(
                    hasActiveFilterOrSearch: hasActiveFilters || hasSearchQuery,
                    emptyTitle: l10n.emptyUpcomingTitle,
                    createButtonLabel: l10n.addForThisDay,
                    onResetFilters: () {
                      _searchController.clear();
                      ref.read(todayFilterProvider.notifier).resetFilters(clearSearch: true);
                    },
                    onCreateTask: () => showDamchinTaskEditorSheet(
                      context,
                      initialDate: newTaskInitialDate,
                    ),
                  ),
                ),
              ];
            }

            final entries = _flattenUpcomingSections(sections);
            return [
              SliverList.builder(
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  if (entry.upcomingDay != null) {
                    return Padding(
                      padding: EdgeInsets.only(
                        top: entry.hasTopGap ? 14 : 0,
                        bottom: 10,
                      ),
                      child: _UpcomingDayHeader(
                        date: entry.upcomingDay!,
                        today: today,
                        taskCount: entry.upcomingDayCount,
                        onSelectDay: () => ref
                            .read(todayHorizonProvider.notifier)
                            .selectDate(entry.upcomingDay!),
                        onAddForDay: () => showDamchinTaskEditorSheet(
                          context,
                          initialDate: entry.upcomingDay!,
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
                        today: today,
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
        )
      else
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
                    emptyTitle: isDefaultToday ? l10n.taskTitleHint : l10n.emptyDayTitle,
                    createButtonLabel: isDefaultToday ? l10n.newButton : l10n.addForThisDay,
                    onResetFilters: () {
                      _searchController.clear();
                      ref.read(todayFilterProvider.notifier).resetFilters(clearSearch: true);
                    },
                    onCreateTask: () => showDamchinTaskEditorSheet(
                      context,
                      initialDate: newTaskInitialDate,
                    ),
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
                        today: today,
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
                        const DamchinAppLogo(size: 26),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: AnimatedSwitcher(
                              duration: DamchinMotion.tabSwitch,
                              child: Text(
                                headerTitle,
                                key: ValueKey(headerTitle),
                                maxLines: 1,
                                style: context.textTheme.headlineLarge?.copyWith(
                                  color: DamchinColors.pureWhite,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          horizon.isUpcoming
                              ? Icons.upcoming_rounded
                              : Icons.calendar_today_rounded,
                          size: 13,
                          color: DamchinColors.lavenderMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            headerSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: DamchinColors.lavenderMuted,
                            ),
                          ),
                        ),
                        if (!isDefaultToday) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () =>
                                ref.read(todayHorizonProvider.notifier).selectToday(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: DamchinColors.violetMid.withValues(alpha: 0.35),
                                borderRadius:
                                    BorderRadius.circular(DamchinRadius.full),
                                border: Border.all(
                                  color: DamchinColors.violetBloom.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                l10n.backToToday,
                                maxLines: 1,
                                style: context.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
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
          const SizedBox(height: 12),
          _DayHorizonStrip(
            onPickCustomDate: () => _pickCustomDate(context, today),
          ),
          const SizedBox(height: 12),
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

  List<_TodaySliverEntry> _flattenUpcomingSections(
    List<UpcomingDaySection> sections,
  ) {
    final entries = <_TodaySliverEntry>[];
    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      entries.add(
        _TodaySliverEntry.upcomingHeader(
          section.date,
          section.tasks.length,
          hasTopGap: i > 0,
        ),
      );
      for (final task in section.tasks) {
        entries.add(_TodaySliverEntry.task(task));
      }
    }
    return entries;
  }
}

class _TodaySliverEntry {
  final String? headerLabel;
  final DateTime? upcomingDay;
  final int upcomingDayCount;
  final bool hasTopGap;
  final TaskWithDetails? task;

  const _TodaySliverEntry.header(this.headerLabel, {required this.hasTopGap})
      : upcomingDay = null,
        upcomingDayCount = 0,
        task = null;

  const _TodaySliverEntry.upcomingHeader(
    this.upcomingDay,
    this.upcomingDayCount, {
    required this.hasTopGap,
  })  : headerLabel = null,
        task = null;

  const _TodaySliverEntry.task(this.task)
      : headerLabel = null,
        upcomingDay = null,
        upcomingDayCount = 0,
        hasTopGap = false;
}

class _DailyOverviewHeroCard extends ConsumerWidget {
  const _DailyOverviewHeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(horizonOverviewProvider);
    final horizon = ref.watch(todayHorizonProvider);
    final today = TodayHorizonState.normalize(ref.watch(currentDayProvider));
    final l10n = AppLocalizations.of(context);
    final percentText = DamchinFormatters.formatDigits(
      context,
      '${(overview.progress * 100).round()}%',
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final ringSize = screenWidth < 360 ? 68.0 : 80.0;
    final isToday = horizon.isSameSelectedDay(today);

    final summaryTitle = horizon.isUpcoming
        ? l10n.upcomingDaysOverviewSummary(
            DamchinFormatters.formatDigits(context, overview.totalCount),
            DamchinFormatters.formatDigits(context, overview.upcomingDayCount),
          )
        : l10n.todayCompletedSummary(
            DamchinFormatters.formatDigits(context, overview.completedCount),
            DamchinFormatters.formatDigits(context, overview.totalCount),
          );

    final plannedText = isToday
        ? l10n.todayPlannedDuration(
            DamchinFormatters.formatDigits(context, overview.plannedHours),
            DamchinFormatters.formatDigits(context, overview.plannedRemainderMinutes),
          )
        : l10n.dayPlannedDuration(
            DamchinFormatters.formatDigits(context, overview.plannedHours),
            DamchinFormatters.formatDigits(context, overview.plannedRemainderMinutes),
          );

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
                      summaryTitle,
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
                  plannedText,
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

class _DayHorizonStrip extends ConsumerWidget {
  final VoidCallback onPickCustomDate;

  const _DayHorizonStrip({required this.onPickCustomDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(dayStripSummaryProvider);
    final horizon = ref.watch(todayHorizonProvider);
    final notifier = ref.read(todayHorizonProvider.notifier);

    final slots = summary.slots;
    final hasCustomBeyondStrip = horizon.isSingleDay &&
        !slots.any((s) => TodayHorizonState.normalize(s.date) == horizon.selectedDate);

    return ShaderMask(
      shaderCallback: (bounds) {
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        return LinearGradient(
          begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
          end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
          colors: const [
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: const [0.0, 0.93, 1.0],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsetsDirectional.only(end: 12),
        child: Row(
          children: [
            if (slots.isNotEmpty)
              _buildDayPill(
                context,
                slot: slots[0],
                topLabel: l10n.todayTitle,
                isSelected: horizon.isSameSelectedDay(slots[0].date),
                onTap: () => notifier.selectDate(slots[0].date),
              ),
            if (slots.length > 1) ...[
              const SizedBox(width: 7),
              _buildDayPill(
                context,
                slot: slots[1],
                topLabel: l10n.tomorrowLabel,
                isSelected: horizon.isSameSelectedDay(slots[1].date),
                onTap: () => notifier.selectDate(slots[1].date),
              ),
            ],
            const SizedBox(width: 7),
            _UpcomingModePill(
              label: l10n.upcomingTabLabel,
              count: summary.upcomingRemainingCount,
              isSelected: horizon.isUpcoming,
              onTap: notifier.selectUpcoming,
            ),
            for (var i = 2; i < slots.length; i++) ...[
              const SizedBox(width: 7),
              _buildDayPill(
                context,
                slot: slots[i],
                topLabel: DamchinFormatters.formatWeekdayShort(context, slots[i].date),
                isSelected: horizon.isSameSelectedDay(slots[i].date),
                onTap: () => notifier.selectDate(slots[i].date),
              ),
            ],
            if (hasCustomBeyondStrip) ...[
              const SizedBox(width: 7),
              _DayPill(
                topLabel: DamchinFormatters.formatWeekdayShort(
                  context,
                  horizon.selectedDate,
                ),
                dayNumber: DamchinFormatters.formatDayNumber(
                  context,
                  horizon.selectedDate,
                ),
                count: 0,
                hasUrgent: false,
                isSelected: true,
                onTap: onPickCustomDate,
              ),
            ],
            const SizedBox(width: 7),
            DamchinTapScale(
              onTap: onPickCustomDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: DamchinColors.midnightNavy.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(DamchinRadius.lg),
                  border: Border.all(color: DamchinColors.darkOutlineVariant),
                ),
                child: const Icon(
                  Icons.date_range_rounded,
                  size: 18,
                  color: DamchinColors.lavenderMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayPill(
    BuildContext context, {
    required DayStripSlot slot,
    required String topLabel,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return _DayPill(
      key: ValueKey('day_pill_${slot.dayOffset}'),
      topLabel: topLabel,
      dayNumber: DamchinFormatters.formatDayNumber(context, slot.date),
      count: slot.remainingCount,
      hasUrgent: slot.hasUrgent,
      isSelected: isSelected,
      onTap: onTap,
    );
  }
}

class _DayPill extends StatelessWidget {
  final String topLabel;
  final String dayNumber;
  final int count;
  final bool hasUrgent;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayPill({
    super.key,
    required this.topLabel,
    required this.dayNumber,
    required this.count,
    required this.hasUrgent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final countText = DamchinFormatters.formatDigits(context, count);

    return DamchinTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minWidth: 56),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? DamchinColors.brandGradient : null,
          color: isSelected
              ? null
              : DamchinColors.midnightNavy.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(DamchinRadius.lg),
          border: Border.all(
            color: isSelected
                ? DamchinColors.violetBloom.withValues(alpha: 0.75)
                : DamchinColors.darkOutlineVariant,
            width: isSelected ? 1.3 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: DamchinColors.violetMid.withValues(alpha: 0.42),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              topLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: isSelected
                    ? DamchinColors.pureWhite.withValues(alpha: 0.92)
                    : DamchinColors.lavenderMuted,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dayNumber,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? DamchinColors.pureWhite.withValues(alpha: 0.24)
                          : (hasUrgent
                              ? DamchinColors.urgentCoral.withValues(alpha: 0.28)
                              : DamchinColors.violetMid.withValues(alpha: 0.35)),
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                    ),
                    child: Text(
                      countText,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected || !hasUrgent
                            ? DamchinColors.pureWhite
                            : DamchinColors.urgentCoral,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingModePill extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _UpcomingModePill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final countText = DamchinFormatters.formatDigits(context, count);
    return DamchinTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        key: const ValueKey('upcoming_mode_pill'),
        duration: DamchinMotion.tabSwitch,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? DamchinColors.brandGradient : null,
          color: isSelected
              ? null
              : DamchinColors.midnightNavy.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(DamchinRadius.lg),
          border: Border.all(
            color: isSelected
                ? DamchinColors.violetBloom.withValues(alpha: 0.75)
                : DamchinColors.violetMid.withValues(alpha: 0.42),
            width: isSelected ? 1.3 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: DamchinColors.violetMid.withValues(alpha: 0.42),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.upcoming_rounded,
                  size: 13,
                  color: isSelected
                      ? DamchinColors.pureWhite
                      : DamchinColors.violetBloom,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: context.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    color: isSelected
                        ? DamchinColors.pureWhite
                        : DamchinColors.lavenderMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              count > 0 ? countText : '•••',
              style: context.textTheme.titleSmall?.copyWith(
                color: DamchinColors.pureWhite,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingDayHeader extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final int taskCount;
  final VoidCallback onSelectDay;
  final VoidCallback onAddForDay;

  const _UpcomingDayHeader({
    required this.date,
    required this.today,
    required this.taskCount,
    required this.onSelectDay,
    required this.onAddForDay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final diff = date.difference(today).inDays;
    final relativeLabel = diff == 1
        ? l10n.tomorrowLabel
        : diff == 2
            ? l10n.dayAfterTomorrowLabel
            : l10n.inDaysCount(DamchinFormatters.formatDigits(context, diff));
    final dateText = DamchinFormatters.formatFullDayDate(context, date);
    final countText = l10n.tasksCount(
      DamchinFormatters.formatDigits(context, taskCount),
    );

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onSelectDay,
            behavior: HitTestBehavior.opaque,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: DamchinColors.violetMid.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                  ),
                  child: Text(
                    relativeLabel,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: DamchinColors.violetMid,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  dateText,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  countText,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: tokens.lightZoneTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: onAddForDay,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: tokens.recessedLightBg,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.neoCardBorder),
            ),
            child: const Icon(
              Icons.add_rounded,
              size: 16,
              color: DamchinColors.violetMid,
            ),
          ),
        ),
      ],
    );
  }
}

class _TopThreePrioritiesStrip extends StatelessWidget {
  final String title;
  final List<TaskWithDetails> items;
  final ValueChanged<TaskWithDetails> onItemTap;

  const _TopThreePrioritiesStrip({
    required this.title,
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
    final tokens = context.damchinTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleMedium?.copyWith(
            color: tokens.lightZoneTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 8,
          children: items.map((item) {
            final accent = _dotColor(item);
            return NeoCard(
              borderRadius: DamchinRadius.full,
              accentStripColor: accent,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              onTap: () => onItemTap(item),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    item.task.title,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.lightZoneTextPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TodayTaskCard extends StatelessWidget {
  final TaskWithDetails item;
  final DateTime today;
  final bool isHighlighted;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  const _TodayTaskCard({
    super.key,
    required this.item,
    required this.today,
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
    final isOverdue = !task.isCompleted &&
        task.repeatRule == 'none' &&
        task.scheduledDate != null &&
        TodayHorizonState.normalize(task.scheduledDate!).isBefore(today);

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
                      if (isOverdue) ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        DamchinSemanticBadge(
                          label: l10n.overdueBadge,
                          tone: DamchinBadgeTone.urgent,
                        ),
                      ],
                      if (task.startMinuteOfDay != null &&
                          (task.alarmTime == null ||
                              (task.alarmTime!.hour * 60 + task.alarmTime!.minute) !=
                                  task.startMinuteOfDay!)) ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 13.5,
                              color: tokens.lightZoneTextSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              DamchinFormatters.formatDigits(
                                context,
                                '${(task.startMinuteOfDay! ~/ 60).toString().padLeft(2, '0')}:${(task.startMinuteOfDay! % 60).toString().padLeft(2, '0')}',
                              ),
                              textDirection: TextDirection.ltr,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: tokens.lightZoneTextSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (task.alarmTime != null) ...[
                        Text('•', style: TextStyle(color: tokens.lightZoneTextSecondary)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const DamchinVectorIcon(DamchinAssets.taskAlarm, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              DamchinFormatters.formatTime(context, task.alarmTime!),
                              textDirection: TextDirection.ltr,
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
                          DamchinFormatters.formatDurationReadable(
                            context,
                            task.durationMinutes,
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
  final String emptyTitle;
  final String createButtonLabel;
  final VoidCallback onResetFilters;
  final VoidCallback onCreateTask;

  const _EmptyTodayState({
    required this.hasActiveFilterOrSearch,
    required this.emptyTitle,
    required this.createButtonLabel,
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
            const DamchinAppLogo(size: 52),
          const SizedBox(height: 12),
          Text(
            hasActiveFilterOrSearch ? l10n.filterEmptyResults : emptyTitle,
            textAlign: TextAlign.center,
            style: context.textTheme.titleMedium?.copyWith(
              color: tokens.lightZoneTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Damchin3DButton(
            label: hasActiveFilterOrSearch ? l10n.filtersResetAll : createButtonLabel,
            expand: false,
            onPressed: hasActiveFilterOrSearch ? onResetFilters : onCreateTask,
          ),
        ],
      ),
    );
  }
}
