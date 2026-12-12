import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';

Future<void> showStatsAnalyticsScreen(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => const StatsAnalyticsScreen(),
    ),
  );
}

const _faWeekLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const _faWeekFullNames = [
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنج‌شنبه',
  'جمعه',
];
const _enWeekLetters = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];
const _enWeekFullNames = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

int _faWeekdayIndex(DateTime date) => (date.weekday + 1) % 7;

String _dayLetterFor(DateTime date, bool isFa) {
  final idx = _faWeekdayIndex(date);
  return (isFa ? _faWeekLetters : _enWeekLetters)[idx];
}

String _dayFullNameFor(DateTime date, bool isFa) {
  final idx = _faWeekdayIndex(date);
  return (isFa ? _faWeekFullNames : _enWeekFullNames)[idx];
}

class WeeklyOverviewMiniChartCard extends ConsumerStatefulWidget {
  final VoidCallback onOpenFullStats;

  const WeeklyOverviewMiniChartCard({
    super.key,
    required this.onOpenFullStats,
  });

  @override
  ConsumerState<WeeklyOverviewMiniChartCard> createState() =>
      _WeeklyOverviewMiniChartCardState();
}

class _WeeklyOverviewMiniChartCardState
    extends ConsumerState<WeeklyOverviewMiniChartCard> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final stats = ref.watch(localVaultStatsProvider);
    final points = stats.last7Days;

    final maxMetric = points.fold<int>(1, (best, p) {
      final larger = p.completedTasks > p.completedHabits
          ? p.completedTasks
          : p.completedHabits;
      return larger > best ? larger : best;
    });

    final activeIdx = (_selectedIndex ?? (points.length - 1)).clamp(0, points.length - 1);
    final selectedPoint = points[activeIdx];
    final selectedDayName = activeIdx == points.length - 1
        ? l10n.todayTitle
        : _dayFullNameFor(selectedPoint.date, isFa);
    final tasksPct = DamchinFormatters.formatDigits(
      context,
      '${(stats.weeklyCompletionRate * 100).round()}%',
    );
    final habitsPct = DamchinFormatters.formatDigits(
      context,
      '${(stats.habitConsistencyRate * 100).round()}%',
    );

    return DarkGlassCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 17,
                color: DamchinColors.violetBloom,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.statsOverviewChartTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              DamchinTapScale(
                onTap: widget.onOpenFullStats,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: DamchinColors.violetMid.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                    border: Border.all(
                      color: DamchinColors.violetBloom.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.statsViewFull,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: DamchinColors.pureWhite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: 15,
                        color: DamchinColors.violetBloom,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MiniAnalyticalChip(
                dotColor: DamchinColors.violetBloom,
                label: '${l10n.statsTasksLegend}: $tasksPct',
              ),
              _MiniAnalyticalChip(
                dotColor: DamchinColors.doneEmerald,
                label: '${l10n.statsHabitsLegend}: $habitsPct',
              ),
              _MiniAnalyticalChip(
                dotColor: DamchinColors.routineAmber,
                label:
                    '${l10n.statsPeakDayTitle}: ${_dayFullNameFor(points[stats.peakDayIndex.clamp(0, points.length - 1)].date, isFa)}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 118,
            child: Stack(
              children: [
                // Subtle horizontal reference grid lines for visual scale
                Positioned.fill(
                  bottom: 24,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _GridLineRow(
                        label: DamchinFormatters.formatDigits(context, maxMetric),
                      ),
                      const _GridLineRow(),
                      const _GridLineRow(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(points.length, (i) {
                      final p = points[i];
                      final isSelected = i == activeIdx;
                      final isToday = i == points.length - 1;
                      final taskH = p.completedTasks == 0
                          ? 6.0
                          : 12.0 + ((p.completedTasks / maxMetric) * 58.0);
                      final habitH = p.completedHabits == 0
                          ? 6.0
                          : 12.0 + ((p.completedHabits / maxMetric) * 58.0);

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedIndex = i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                DamchinFormatters.formatDigits(context, p.totalActions),
                                style: context.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: isSelected
                                      ? DamchinColors.pureWhite
                                      : DamchinColors.lavenderMuted
                                          .withValues(alpha: p.totalActions > 0 ? 0.9 : 0.45),
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    width: isSelected ? 10 : 8,
                                    height: taskH,
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(DamchinRadius.full),
                                      gradient: p.completedTasks > 0
                                          ? DamchinColors.brandGradient
                                          : null,
                                      color: p.completedTasks > 0
                                          ? null
                                          : DamchinColors.midnightNavy
                                              .withValues(alpha: 0.85),
                                      boxShadow: isSelected && p.completedTasks > 0
                                          ? [
                                              BoxShadow(
                                                color: DamchinColors.violetBloom
                                                    .withValues(alpha: 0.6),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    width: isSelected ? 10 : 8,
                                    height: habitH,
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(DamchinRadius.full),
                                      color: p.completedHabits > 0
                                          ? DamchinColors.doneEmerald
                                          : DamchinColors.midnightNavy
                                              .withValues(alpha: 0.85),
                                      boxShadow: isSelected && p.completedHabits > 0
                                          ? [
                                              BoxShadow(
                                                color: DamchinColors.doneEmerald
                                                    .withValues(alpha: 0.45),
                                                blurRadius: 8,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              AnimatedContainer(
                                duration: DamchinMotion.tabSwitch,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? DamchinColors.violetMid.withValues(alpha: 0.42)
                                      : (isToday
                                          ? DamchinColors.midnightNavy
                                          : Colors.transparent),
                                  borderRadius:
                                      BorderRadius.circular(DamchinRadius.full),
                                ),
                                child: Text(
                                  _dayLetterFor(p.date, isFa),
                                  style: context.textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: isSelected || isToday
                                        ? DamchinColors.pureWhite
                                        : DamchinColors.lavenderMuted,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: DamchinColors.midnightDeep.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(DamchinRadius.md),
              border: Border.all(color: DamchinColors.darkOutlineVariant),
            ),
            child: Row(
              children: [
                Text(
                  selectedDayName,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: DamchinColors.violetBloom,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isFa
                        ? '${DamchinFormatters.formatDigits(context, selectedPoint.completedTasks)} کار • ${DamchinFormatters.formatDigits(context, selectedPoint.completedHabits)} عادت • ${DamchinFormatters.formatDigits(context, selectedPoint.focusMinutes)} د تمرکز'
                        : '${selectedPoint.completedTasks} tasks • ${selectedPoint.completedHabits} habits • ${selectedPoint.focusMinutes}m focus',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: DamchinColors.lavenderMuted,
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

class _MiniAnalyticalChip extends StatelessWidget {
  final Color dotColor;
  final String label;

  const _MiniAnalyticalChip({
    required this.dotColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: DamchinColors.midnightDeep.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        border: Border.all(color: DamchinColors.darkOutlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendDot(color: dotColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              color: DamchinColors.pureWhite,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GridLineRow extends StatelessWidget {
  final String? label;

  const _GridLineRow({this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: label == null
              ? null
              : Text(
                  label!,
                  maxLines: 1,
                  style: context.textTheme.labelSmall?.copyWith(
                    fontSize: 9.5,
                    color: DamchinColors.lavenderMuted.withValues(alpha: 0.7),
                  ),
                ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            height: 1,
            color: DamchinColors.darkOutlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

class StatsAnalyticsScreen extends ConsumerWidget {
  const StatsAnalyticsScreen({super.key});

  String _formatFocusDuration(BuildContext context, int totalMinutes) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final h = DamchinFormatters.formatDigits(context, totalMinutes ~/ 60);
    final m = DamchinFormatters.formatDigits(context, totalMinutes % 60);
    return isFa ? '$hس $mد' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final stats = ref.watch(localVaultStatsProvider);
    final habits = ref.watch(habitsWithLogsProvider).valueOrNull ?? const [];
    final spaces = (ref.watch(spacesWithCountsProvider).valueOrNull ?? const [])
        .where((s) => s.space.systemKey != 'archive')
        .toList();

    final completionPercent = DamchinFormatters.formatDigits(
      context,
      '${(stats.weeklyCompletionRate * 100).round()}%',
    );
    final habitPercent = DamchinFormatters.formatDigits(
      context,
      '${(stats.habitConsistencyRate * 100).round()}%',
    );

    final points = stats.last7Days;
    final peakPoint = points[stats.peakDayIndex.clamp(0, points.length - 1)];
    final peakDayName = _dayFullNameFor(peakPoint.date, isFa);

    final maxBarValue = points.fold<int>(1, (best, p) {
      final larger = p.completedTasks > p.completedHabits
          ? p.completedTasks
          : p.completedHabits;
      return larger > best ? larger : best;
    });

    final maxSpaceMinutes = stats.minutesBySpaceId.values
        .fold<int>(1, (best, v) => v > best ? v : best);

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.darkTopLightBottom,
      bottomSafePadding: 36,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DamchinCircleIconButton(
                isDarkGlass: true,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: DamchinColors.pureWhite,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.statsScreenTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineMedium?.copyWith(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: DamchinColors.violetMid.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: DamchinColors.violetBloom.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  size: 18,
                  color: DamchinColors.violetBloom,
                ),
              ),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
              final stackVertically = constraints.maxWidth < 310 || textScale >= 1.35;

              final tasksCard = _KpiStatCard(
                label: l10n.weeklyCompletion,
                value: completionPercent,
                subtitle:
                    '${DamchinFormatters.formatDigits(context, stats.completedTasksCount)} / ${DamchinFormatters.formatDigits(context, stats.totalTasksCount)}',
                icon: Icons.task_alt_rounded,
                accentColor: DamchinColors.violetBloom,
              );

              final habitsCard = _KpiStatCard(
                label: l10n.statsHabitConsistency,
                value: habitPercent,
                subtitle: l10n.streakDays(
                  DamchinFormatters.formatDigits(context, stats.bestHabitStreak),
                ),
                icon: Icons.local_fire_department_rounded,
                accentColor: DamchinColors.doneEmerald,
              );

              final focusCard = _KpiStatCard(
                label: l10n.totalFocusTime,
                value: _formatFocusDuration(context, stats.totalFocusMinutes),
                subtitle: l10n.focusLocalBadge,
                icon: Icons.schedule_rounded,
                accentColor: DamchinColors.cyanTint,
              );

              final peakCard = _KpiStatCard(
                label: l10n.statsPeakDayTitle,
                value: peakDayName,
                subtitle: l10n.itemsCount(
                  DamchinFormatters.formatDigits(context, peakPoint.totalActions),
                ),
                icon: Icons.auto_awesome_rounded,
                accentColor: DamchinColors.routineAmber,
              );

              if (stackVertically) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    tasksCard,
                    const SizedBox(height: 10),
                    habitsCard,
                    const SizedBox(height: 10),
                    focusCard,
                    const SizedBox(height: 10),
                    peakCard,
                  ],
                );
              }

              return Column(
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: tasksCard),
                        const SizedBox(width: 10),
                        Expanded(child: habitsCard),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: focusCard),
                        const SizedBox(width: 10),
                        Expanded(child: peakCard),
                      ],
                    ),
                  ),
                ],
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
                    children: [
                      Expanded(
                        child: Text(
                          l10n.weeklyProductivityTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleMedium?.copyWith(
                            color: DamchinColors.pureWhite,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _LegendDot(color: DamchinColors.violetBloom),
                      const SizedBox(width: 4),
                      Text(
                        l10n.statsTasksLegend,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: DamchinColors.lavenderMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const _LegendDot(color: DamchinColors.doneEmerald),
                      const SizedBox(width: 4),
                      Text(
                        l10n.statsHabitsLegend,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: DamchinColors.lavenderMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 128,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(points.length, (i) {
                        final p = points[i];
                        final isPeak = i == stats.peakDayIndex && p.totalActions > 0;
                        final isToday = i == points.length - 1;
                        final taskH = p.completedTasks == 0
                            ? 6.0
                            : 14.0 + ((p.completedTasks / maxBarValue) * 64.0);
                        final habitH = p.completedHabits == 0
                            ? 6.0
                            : 14.0 + ((p.completedHabits / maxBarValue) * 64.0);

                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                DamchinFormatters.formatDigits(context, p.totalActions),
                                style: context.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: p.totalActions > 0
                                      ? DamchinColors.pureWhite
                                      : DamchinColors.lavenderMuted.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutCubic,
                                    width: 9,
                                    height: taskH,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                                      gradient: p.completedTasks > 0
                                          ? DamchinColors.brandGradient
                                          : null,
                                      color: p.completedTasks > 0
                                          ? null
                                          : DamchinColors.midnightNavy,
                                      boxShadow: isPeak && p.completedTasks > 0
                                          ? [
                                              BoxShadow(
                                                color: DamchinColors.violetBloom
                                                    .withValues(alpha: 0.6),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutCubic,
                                    width: 9,
                                    height: habitH,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                                      color: p.completedHabits > 0
                                          ? DamchinColors.doneEmerald
                                          : DamchinColors.midnightNavy,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: isToday
                                    ? BoxDecoration(
                                        color: DamchinColors.violetMid.withValues(alpha: 0.35),
                                        borderRadius:
                                            BorderRadius.circular(DamchinRadius.full),
                                      )
                                    : null,
                                child: Text(
                                  _dayLetterFor(p.date, isFa),
                                  style: context.textTheme.labelSmall?.copyWith(
                                    color: (isToday || isPeak)
                                        ? DamchinColors.pureWhite
                                        : DamchinColors.lavenderMuted,
                                    fontWeight: (isToday || isPeak)
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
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
                  l10n.statsHabitsBreakdownTitle,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (habits.isEmpty)
                  Text(
                    l10n.statsNoHabitsYet,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tokens.lightZoneTextSecondary,
                    ),
                  )
                else
                  ...habits.map((h) {
                    final accent = Color(h.habit.accentColorHex);
                    final completed7d = points
                        .where((p) => h.isCompletedOn(p.date))
                        .length;
                    final ratePct = DamchinFormatters.formatDigits(
                      context,
                      '${((completed7d / 7) * 100).round()}%',
                    );

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  h.habit.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.labelMedium?.copyWith(
                                    color: tokens.lightZoneTextPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.streakDays(
                                  DamchinFormatters.formatDigits(
                                    context,
                                    h.habit.streakDays,
                                  ),
                                ),
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: DamchinColors.routineAmber,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                ratePct,
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: tokens.lightZoneTextSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: points.map((p) {
                              final done = h.isCompletedOn(p.date);
                              return Column(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: done ? accent : tokens.recessedLightBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: done
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: DamchinColors.pureWhite,
                                          )
                                        : Center(
                                            child: Text(
                                              _dayLetterFor(p.date, isFa),
                                              style: context.textTheme.labelSmall?.copyWith(
                                                fontSize: 10,
                                                color: tokens.lightZoneTextSecondary,
                                              ),
                                            ),
                                          ),
                                  ),
                                ],
                              );
                            }).toList(),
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.timeBySpaceTitle,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...spaces.map((entry) {
                  final sp = entry.space;
                  final mins = stats.minutesBySpaceId[sp.id] ?? 0;
                  final doneInSpace = stats.completedCountBySpaceId[sp.id] ?? 0;
                  final totalInSpace = stats.totalCountBySpaceId[sp.id] ?? 0;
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
                          width: 66 * textScale,
                          child: Text(
                            isFa ? sp.titleFa : sp.titleEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: tokens.lightZoneTextPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                        const SizedBox(width: 8),
                        Text(
                          '${DamchinFormatters.formatDigits(context, doneInSpace)}/${DamchinFormatters.formatDigits(context, totalInSpace)}',
                          style: context.textTheme.labelSmall?.copyWith(
                            color: tokens.lightZoneTextSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.statsRecentHistoryTitle,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (stats.recentCompletedTasks.isEmpty)
                  Text(
                    l10n.statsNoCompletedHistory,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tokens.lightZoneTextSecondary,
                    ),
                  )
                else
                  ...stats.recentCompletedTasks.map((item) => _HistoryTaskRow(item: item)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return DarkGlassCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: DamchinColors.lavenderMuted,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 16, color: accentColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.headlineSmall?.copyWith(
              color: DamchinColors.pureWhite,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTaskRow extends StatelessWidget {
  final TaskWithDetails item;

  const _HistoryTaskRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final task = item.task;
    final spaceTitle = isFa ? item.space.titleFa : item.space.titleEn;
    final doneAt = task.completedAt ?? task.createdAt;
    final dateText = DamchinFormatters.formatFullDayDate(context, doneAt);
    final timeText = DamchinFormatters.formatTime(context, doneAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.recessedLightBg,
          borderRadius: BorderRadius.circular(DamchinRadius.md),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: DamchinColors.doneEmerald,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 15,
                color: DamchinColors.pureWhite,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleSmall?.copyWith(
                      color: tokens.lightZoneTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$spaceTitle • $dateText ($timeText)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tokens.lightZoneTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.durationMinutesShort(
                DamchinFormatters.formatDigits(context, task.durationMinutes),
              ),
              style: context.textTheme.labelSmall?.copyWith(
                color: DamchinColors.doneEmerald,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;

  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
