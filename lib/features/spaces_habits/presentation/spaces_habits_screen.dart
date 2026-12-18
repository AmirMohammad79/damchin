import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../task_editor/presentation/task_editor_sheet.dart';

class SpacesHabitsScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const SpacesHabitsScreen({super.key, required this.bottomNavigationBar});

  static const _uuid = Uuid();

  Future<void> _openSpaceTasksSheet(BuildContext context, WidgetRef ref, Space space) async {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final allTasks = ref.read(allActiveTasksProvider).valueOrNull ?? const [];

    final filtered = space.systemKey == 'archive'
        ? allTasks.where((t) => t.task.isCompleted || t.task.isArchived).toList()
        : allTasks.where((t) => t.space.id == space.id && !t.task.isArchived).toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.sizeOf(context).height * 0.72,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: BoxDecoration(
                color: tokens.lightZoneBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(DamchinRadius.sheet)),
              ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: context.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    DamchinVectorIcon(space.iconAsset, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isFa ? space.titleFa : space.titleEn,
                        style: context.textTheme.headlineMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                      ),
                    ),
                    if (space.systemKey != 'archive')
                      Damchin3DButton(
                        label: l10n.newButton,
                        expand: false,
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          showDamchinTaskEditorSheet(context, initialSpaceId: space.id);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      isFa ? 'هنوز کاری در این فضا ثبت نشده است' : 'No tasks in this space yet',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final item = filtered[index];
                        return NeoCard(
                          padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 14, 10),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            showDamchinTaskEditorSheet(context, existingTask: item);
                          },
                          child: Row(
                            children: [
                              NeoCheckbox(
                                isChecked: item.task.isCompleted,
                                onChanged: (done) async {
                                  await ref
                                      .read(damchinDatabaseProvider)
                                      .toggleTaskCompletion(item.task.id, done);
                                  final alarms =
                                      ref.read(localAlarmServiceProvider);
                                  if (done) {
                                    await alarms.cancelTaskAlarm(item.task.id);
                                  } else if (item.task.alarmTime != null &&
                                      ref
                                          .read(appSettingsProvider)
                                          .localAlarmsEnabled) {
                                    final isFa = ref
                                            .read(appSettingsProvider)
                                            .locale
                                            .languageCode ==
                                        'fa';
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
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                },
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  item.task.title,
                                  style: context.textTheme.titleMedium?.copyWith(
                                    color: item.task.isCompleted
                                        ? tokens.lightZoneTextSecondary
                                        : tokens.lightZoneTextPrimary,
                                    decoration: item.task.isCompleted ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
      },
    );
  }

  Future<void> _openAddHabitSheet(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final savedTitle = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddHabitSheet(),
    );

    if (savedTitle != null && messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
            duration: const Duration(milliseconds: 2200),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DamchinRadius.lg),
            ),
            backgroundColor: DamchinColors.midnightNavy,
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: DamchinColors.doneEmerald,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isFa
                        ? 'عادت «$savedTitle» اضافه شد'
                        : 'Added habit "$savedTitle"',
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

  Future<void> _applyRoutineTemplate(
    BuildContext context,
    WidgetRef ref, {
    required bool isMorning,
  }) async {
    HapticFeedback.lightImpact();
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final title = isMorning
        ? (isFa ? 'نوشیدن آب و کشش صبحگاهی' : 'Morning hydration & stretch')
        : (isFa ? 'مرور روز و آرامش شبانه' : 'Evening journal & wind-down');

    await ref.read(damchinDatabaseProvider).addHabit(
          HabitsCompanion.insert(id: _uuid.v4(), title: title),
        );
  }

  List<DateTime> _currentWeekDates({
    required DateTime today,
    required bool isFa,
  }) {
    final offset = isFa ? (today.weekday + 1) % 7 : today.weekday - 1;
    final start = today.subtract(Duration(days: offset));
    return List.generate(7, (i) => start.add(Duration(days: i)));
  }

  String _dayLetterFor(DateTime d, {required bool isFa}) {
    const faLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    const enLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return isFa ? faLetters[(d.weekday + 1) % 7] : enLetters[d.weekday - 1];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final spacesAsync = ref.watch(spacesWithCountsProvider);
    final habitsAsync = ref.watch(habitsWithLogsProvider);
    final rawToday = ref.watch(currentDayProvider);
    final today = DateTime(rawToday.year, rawToday.month, rawToday.day);
    final weekDates = _currentWeekDates(today: today, isFa: isFa);

    final spacesCount = spacesAsync.valueOrNull?.length ?? 6;
    final habitsCount = habitsAsync.valueOrNull?.length ?? 0;

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.lightTopDarkBottom,
      bottomSafePadding: 128,
      bottomNavigationBar: bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.spacesHabitsTitle,
                      style: context.textTheme.headlineLarge?.copyWith(color: tokens.lightZoneTextPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.spacesSummary(
                        DamchinFormatters.formatDigits(context, spacesCount),
                        DamchinFormatters.formatDigits(context, habitsCount),
                      ),
                      style: context.textTheme.bodySmall?.copyWith(color: tokens.lightZoneTextSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DamchinTapScale(
                onTap: () => _openAddHabitSheet(context, ref),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: context.colorScheme.primary,
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                    boxShadow: [
                      BoxShadow(
                        color: DamchinColors.lightPrimary.withValues(alpha: 0.30),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.newButton,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: context.colorScheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          spacesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(e.toString()),
            data: (spaces) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
              return LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  final crossAxisCount = maxW < 300 ? 2 : (maxW >= 540 ? 4 : 3);
                  const spacing = 12.0;
                  final cellWidth = (maxW - spacing * (crossAxisCount - 1)) / crossAxisCount;
                  final iconSize = cellWidth < 102 ? 40.0 : 50.0;
                  final tileHeight = (iconSize + 36 + textScale * 36).clamp(112.0, 174.0);

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: spaces.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: spacing,
                      crossAxisSpacing: spacing,
                      mainAxisExtent: tileHeight,
                    ),
                    itemBuilder: (context, index) {
                      final entry = spaces[index];
                      final sp = entry.space;
                      final title = isFa ? sp.titleFa : sp.titleEn;
                      final countLabel = sp.systemKey == 'archive'
                          ? l10n.archivedCount(DamchinFormatters.formatDigits(context, entry.taskCount))
                          : l10n.tasksCount(DamchinFormatters.formatDigits(context, entry.taskCount));

                      return NeoCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        onTap: () => _openSpaceTasksSheet(context, ref, sp),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            DamchinVectorIcon(sp.iconAsset, size: iconSize),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              countLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.labelSmall?.copyWith(color: tokens.lightZoneTextSecondary),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      bottomZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dailyHabitsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleLarge?.copyWith(color: DamchinColors.pureWhite),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.currentWeek,
                style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.lavenderMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          habitsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(e.toString(), style: const TextStyle(color: DamchinColors.pureWhite)),
            data: (habits) {
              if (habits.isEmpty) {
                return DarkGlassCard(
                  onTap: () => _openAddHabitSheet(context, ref),
                  child: Row(
                    children: [
                      const DamchinVectorIcon(DamchinAssets.streakFlame, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isFa
                              ? 'اولین عادت روزانه خود را بسازید یا از قالب‌های زیر انتخاب کنید'
                              : 'Create your first habit or pick a template below',
                          style: context.textTheme.bodySmall?.copyWith(color: DamchinColors.lavenderMuted),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: habits.map((item) {
                  final isDoneToday = item.isCompletedOn(today);
                  final liveStreak = item.currentStreak(referenceDay: today);
                  final hasStreak = liveStreak > 0;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: RepaintBoundary(
                      child: DarkGlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 230),
                                      child: Text(
                                        item.habit.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textTheme.titleMedium?.copyWith(color: DamchinColors.pureWhite),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: DamchinColors.midnightDeep,
                                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                                        border: Border.all(
                                          color: hasStreak
                                              ? DamchinColors.routineAmber.withValues(alpha: 0.45)
                                              : DamchinColors.darkOutlineVariant,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Opacity(
                                            opacity: hasStreak ? 1.0 : 0.45,
                                            child: const DamchinVectorIcon(
                                              DamchinAssets.streakFlame,
                                              size: 13,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            l10n.streakDays(
                                              DamchinFormatters.formatDigits(context, liveStreak),
                                            ),
                                            style: context.textTheme.labelSmall?.copyWith(
                                              color: hasStreak
                                                  ? DamchinColors.pureWhite
                                                  : DamchinColors.lavenderMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: weekDates.map((d) {
                                    final checked = item.isCompletedOn(d);
                                    final isToday = d == today;
                                    final isFuture = d.isAfter(today);
                                    final dayLetter = _dayLetterFor(d, isFa: isFa);

                                    return Opacity(
                                      opacity: isFuture ? 0.62 : 1.0,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: isFuture
                                            ? null
                                            : () {
                                                HapticFeedback.selectionClick();
                                                ref
                                                    .read(damchinDatabaseProvider)
                                                    .toggleHabitForDate(item.habit.id, d);
                                              },
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AnimatedContainer(
                                              duration: DamchinMotion.tabSwitch,
                                              width: 21,
                                              height: 21,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: checked
                                                    ? DamchinColors.violetMid
                                                    : DamchinColors.midnightDeep,
                                                border: checked
                                                    ? (isToday
                                                        ? Border.all(
                                                            color: DamchinColors.pureWhite.withValues(alpha: 0.7),
                                                            width: 1.3,
                                                          )
                                                        : null)
                                                    : Border.all(
                                                        color: isToday
                                                            ? DamchinColors.violetBloom
                                                            : DamchinColors.darkOutlineVariant,
                                                        width: isToday ? 1.6 : 1.1,
                                                      ),
                                                boxShadow: checked
                                                    ? [
                                                        BoxShadow(
                                                          color: DamchinColors.violetMid.withValues(alpha: 0.72),
                                                          blurRadius: 7,
                                                        ),
                                                      ]
                                                    : null,
                                              ),
                                              alignment: Alignment.center,
                                              child: checked
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      size: 13,
                                                      color: DamchinColors.pureWhite,
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              dayLetter,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                height: 1.15,
                                                fontWeight: isToday
                                                    ? FontWeight.w800
                                                    : FontWeight.w500,
                                                color: isToday
                                                    ? DamchinColors.pureWhite
                                                    : DamchinColors.lavenderMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          DamchinTapScale(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              ref.read(damchinDatabaseProvider).toggleHabitForDate(item.habit.id, today);
                            },
                            child: AnimatedContainer(
                              duration: DamchinMotion.tabSwitch,
                              width: DamchinSpacing.minTouchTarget,
                              height: DamchinSpacing.minTouchTarget,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDoneToday ? DamchinColors.doneEmerald : const Color(0xB80C0E1E),
                                border: isDoneToday ? null : Border.all(color: DamchinColors.darkOutlineVariant),
                                boxShadow: isDoneToday
                                    ? [
                                        BoxShadow(
                                          color: DamchinColors.doneEmerald.withValues(alpha: 0.35),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                isDoneToday ? Icons.check_rounded : Icons.add_rounded,
                                size: 22,
                                color: isDoneToday ? DamchinColors.pureWhite : DamchinColors.lavenderMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _RoutineTemplateChip(
                  icon: Icons.wb_sunny_rounded,
                  iconColor: DamchinColors.routineAmber,
                  label: l10n.templateMorningPower,
                  onTap: () => _applyRoutineTemplate(context, ref, isMorning: true),
                ),
                const SizedBox(width: 8),
                _RoutineTemplateChip(
                  icon: Icons.bedtime_rounded,
                  iconColor: DamchinColors.violetBloom,
                  label: l10n.templateNightCalm,
                  onTap: () => _applyRoutineTemplate(context, ref, isMorning: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineTemplateChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _RoutineTemplateChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DamchinTapScale(
      onTap: onTap,
      child: RecessedContainer(
        isDarkSurface: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: context.textTheme.labelSmall?.copyWith(
                color: DamchinColors.lavenderMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddHabitSheet extends ConsumerStatefulWidget {
  const _AddHabitSheet();

  @override
  ConsumerState<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends ConsumerState<_AddHabitSheet> {
  static const _uuid = Uuid();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSaving = false;
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (_isSaving) return;
    final text = _controller.text.trim();
    if (text.isEmpty) {
      HapticFeedback.vibrate();
      setState(() => _showError = true);
      _focusNode.requestFocus();
      return;
    }

    setState(() {
      _isSaving = true;
      _showError = false;
    });

    try {
      await ref.read(damchinDatabaseProvider).addHabit(
            HabitsCompanion.insert(id: _uuid.v4(), title: text),
          );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop(text);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: BoxDecoration(
              color: tokens.lightZoneBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(DamchinRadius.sheet)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: context.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(DamchinRadius.full),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.dailyHabitsTitle,
                    style: context.textTheme.titleLarge?.copyWith(color: tokens.lightZoneTextPrimary),
                  ),
                  const SizedBox(height: 12),
                  RecessedContainer(
                    isDarkSurface: false,
                    borderRadius: DamchinRadius.lg,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: TextField(
                      key: const ValueKey('add_habit_title_field'),
                      controller: _controller,
                      focusNode: _focusNode,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _saveHabit(),
                      onChanged: (_) {
                        if (_showError) setState(() => _showError = false);
                      },
                      style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: isFa ? 'مثال: ۲۰ صفحه کتاب‌خوانی' : 'e.g., Read 20 pages',
                      ),
                    ),
                  ),
                  if (_showError) ...[
                    const SizedBox(height: 6),
                    Text(
                      isFa ? 'لطفاً عنوان عادت را وارد کنید' : 'Please enter a habit title',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: DamchinColors.urgentCoral,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Damchin3DButton(
                    label: l10n.saveOnDevice,
                    onPressed: _saveHabit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
