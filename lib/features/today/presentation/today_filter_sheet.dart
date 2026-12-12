import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import 'today_controller.dart';

Future<void> showTodayFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => const TodayFilterSheet(),
  );
}

class TodayFilterSheet extends ConsumerWidget {
  const TodayFilterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final filter = ref.watch(todayFilterProvider);
    final notifier = ref.read(todayFilterProvider.notifier);

    final spaces = (ref.watch(spacesWithCountsProvider).valueOrNull ?? const [])
        .where((s) => s.space.systemKey != 'archive')
        .toList();

    final grouped = ref.watch(groupedTodayTasksProvider).valueOrNull;
    final matchCount = grouped == null
        ? 0
        : grouped.morning.length + grouped.afternoon.length + grouped.evening.length;

    final sheetBg = context.isDarkMode
        ? DamchinColors.darkSurfaceLow.withValues(alpha: 0.96)
        : DamchinColors.lavenderMist.withValues(alpha: 0.96);

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DamchinSpacing.pageMargin),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        size: 20,
                        color: DamchinColors.violetMid,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.filtersTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleLarge?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                          ),
                        ),
                      ),
                      if (filter.hasActiveFilters)
                        TextButton.icon(
                          onPressed: () => notifier.resetFilters(),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: Text(l10n.filtersResetAll),
                          style: TextButton.styleFrom(
                            foregroundColor: DamchinColors.urgentCoral,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      DamchinSpacing.pageMargin,
                      4,
                      DamchinSpacing.pageMargin,
                      DamchinSpacing.gutterLg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _FilterSectionHeader(title: l10n.filterSectionStatus),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FilterOptionChip(
                              label: l10n.filterAll,
                              icon: Icons.apps_rounded,
                              isSelected: filter.mode == TodayFilterMode.all,
                              onTap: () => notifier.setFilterMode(TodayFilterMode.all),
                            ),
                            _FilterOptionChip(
                              label: l10n.filterRemaining,
                              icon: Icons.radio_button_unchecked_rounded,
                              isSelected: filter.mode == TodayFilterMode.active,
                              onTap: () => notifier.setFilterMode(TodayFilterMode.active),
                            ),
                            _FilterOptionChip(
                              label: l10n.filterCompleted,
                              icon: Icons.check_circle_outline_rounded,
                              isSelected: filter.mode == TodayFilterMode.completed,
                              onTap: () => notifier.setFilterMode(TodayFilterMode.completed),
                            ),
                            _FilterOptionChip(
                              label: l10n.filterRoutine,
                              icon: Icons.repeat_rounded,
                              isSelected: filter.mode == TodayFilterMode.routine,
                              onTap: () => notifier.setFilterMode(TodayFilterMode.routine),
                            ),
                            _FilterOptionChip(
                              label: l10n.filterWithReminder,
                              icon: Icons.notifications_active_outlined,
                              isSelected: filter.onlyWithReminder,
                              onTap: notifier.toggleOnlyWithReminder,
                            ),
                          ],
                        ),
                        const SizedBox(height: DamchinSpacing.gutterLg),
                        _FilterSectionHeader(title: l10n.filterSectionPriority),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FilterOptionChip(
                              label: l10n.filterAllPriorities,
                              isSelected: filter.priority == null,
                              onTap: () => notifier.setPriority(null),
                            ),
                            _FilterOptionChip(
                              label: l10n.priorityUrgent,
                              dotColor: DamchinColors.urgentCoral,
                              isSelected: filter.priority == TaskPriority.urgent,
                              onTap: () => notifier.setPriority(TaskPriority.urgent),
                            ),
                            _FilterOptionChip(
                              label: l10n.priorityHigh,
                              dotColor: DamchinColors.routineAmber,
                              isSelected: filter.priority == TaskPriority.high,
                              onTap: () => notifier.setPriority(TaskPriority.high),
                            ),
                            _FilterOptionChip(
                              label: l10n.priorityMedium,
                              dotColor: DamchinColors.violetMid,
                              isSelected: filter.priority == TaskPriority.medium,
                              onTap: () => notifier.setPriority(TaskPriority.medium),
                            ),
                            _FilterOptionChip(
                              label: l10n.priorityLow,
                              dotColor: DamchinColors.doneEmerald,
                              isSelected: filter.priority == TaskPriority.low,
                              onTap: () => notifier.setPriority(TaskPriority.low),
                            ),
                          ],
                        ),
                        if (spaces.isNotEmpty) ...[
                          const SizedBox(height: DamchinSpacing.gutterLg),
                          _FilterSectionHeader(title: l10n.filterSectionSpace),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FilterOptionChip(
                                label: l10n.filterAllSpaces,
                                isSelected: filter.spaceId == null,
                                onTap: () => notifier.setSpaceId(null),
                              ),
                              for (final item in spaces)
                                _FilterOptionChip(
                                  label: isFa ? item.space.titleFa : item.space.titleEn,
                                  dotColor: Color(item.space.accentColorHex),
                                  isSelected: filter.spaceId == item.space.id,
                                  onTap: () => notifier.setSpaceId(item.space.id),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: DamchinSpacing.gutterXl),
                        Damchin3DButton(
                          label: l10n.filtersShowCount(
                            DamchinFormatters.formatDigits(context, matchCount),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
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

class _FilterSectionHeader extends StatelessWidget {
  final String title;

  const _FilterSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: context.textTheme.labelMedium?.copyWith(
        color: context.damchinTokens.lightZoneTextSecondary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? dotColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterOptionChip({
    required this.label,
    this.icon,
    this.dotColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final accent = dotColor ?? DamchinColors.violetMid;

    final bg = isSelected
        ? accent.withValues(alpha: context.isDarkMode ? 0.24 : 0.14)
        : tokens.neoCardBg;
    final borderColor = isSelected ? accent : tokens.neoCardBorder;
    final fg = isSelected ? accent : tokens.lightZoneTextPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        child: AnimatedContainer(
          duration: DamchinMotion.tabSwitch,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(DamchinRadius.full),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ] else if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: context.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
