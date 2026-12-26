import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_controls.dart';
import '../../../core/widgets/damchin_dual_tone_scaffold.dart';
import '../../../core/widgets/damchin_duration_picker_dialog.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import 'focus_controller.dart';

class FocusScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const FocusScreen({super.key, required this.bottomNavigationBar});

  Future<void> _openPomodoroGuideSheet(BuildContext context) async {
    final tokens = context.damchinTokens;
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom > media.viewPadding.bottom
        ? media.padding.bottom
        : media.viewPadding.bottom;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight: media.size.height * 0.82,
            ),
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [tokens.darkZoneBottomStart, tokens.darkZoneBottomEnd],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(DamchinRadius.sheet),
                ),
                border: Border(
                  top: BorderSide(
                    color: DamchinColors.violetBloom.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: DamchinColors.lavenderMuted.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(DamchinRadius.full),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _PomodoroIntroContent(l10n: l10n),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openTaskPickerSheet(
    BuildContext context,
    WidgetRef ref,
    String? currentTaskId,
  ) async {
    final tasks = (ref.read(allActiveTasksProvider).valueOrNull ?? const [])
        .where((t) => !t.task.isCompleted)
        .toList();
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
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
                Text(
                  l10n.linkedTaskLabel,
                  style: context.textTheme.titleLarge?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
                const SizedBox(height: 12),
                if (currentTaskId != null) ...[
                  NeoCard(
                    key: const ValueKey('focus_unlink_task_btn'),
                    onTap: () {
                      ref.read(focusControllerProvider.notifier).setLinkedTask(null);
                      Navigator.of(ctx).pop();
                    },
                    child: Row(
                      children: [
                        const Icon(
                          Icons.link_off_rounded,
                          size: 19,
                          color: DamchinColors.urgentCoral,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.focusUnlinkTask,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: DamchinColors.urgentCoral,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      l10n.taskTitleHint,
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: tasks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final item = tasks[index];
                        final selected = item.task.id == currentTaskId;
                        return NeoCard(
                          accentStripColor: selected ? context.colorScheme.primary : null,
                          onTap: () {
                            ref.read(focusControllerProvider.notifier).setLinkedTask(item.task.id);
                            Navigator.of(ctx).pop();
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.task.title,
                                  style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                                ),
                              ),
                              if (selected)
                                Icon(Icons.check_circle_rounded, color: context.colorScheme.primary, size: 20),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final preset = ref.watch(focusControllerProvider.select((s) => s.preset));
    final customFocusMinutes = ref.watch(
      focusControllerProvider.select((s) => s.customFocusMinutes),
    );
    final customBreakMinutes = ref.watch(
      focusControllerProvider.select((s) => s.customBreakMinutes),
    );
    final isRunning = ref.watch(focusControllerProvider.select((s) => s.isRunning));
    final rainSoundEnabled = ref.watch(focusControllerProvider.select((s) => s.rainSoundEnabled));
    final hapticEnabled = ref.watch(focusControllerProvider.select((s) => s.hapticEnabled));
    final keepAwakeEnabled = ref.watch(focusControllerProvider.select((s) => s.keepAwakeEnabled));
    final controller = ref.read(focusControllerProvider.notifier);
    final linkedTask = ref.watch(linkedFocusTaskProvider);

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.lightTopDarkBottom,
      bottomSafePadding: 128,
      bottomNavigationBar: bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.focusTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.headlineLarge?.copyWith(color: tokens.lightZoneTextPrimary),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _openPomodoroGuideSheet(context),
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: context.colorScheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                l10n.focusPomodoroSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: tokens.lightZoneTextSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DamchinCircleIconButton(
                key: const ValueKey('pomodoro_guide_btn'),
                isDarkGlass: false,
                tooltip: l10n.pomodoroGuideTooltip,
                onTap: () => _openPomodoroGuideSheet(context),
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: context.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _FocusModeToggle(
            isCustomMode: preset == FocusPreset.custom,
            pomodoroLabel: l10n.focusModePomodoro,
            customLabel: l10n.focusModeCustom,
            onSelectPomodoro: () {
              if (preset == FocusPreset.custom) {
                controller.selectPreset(FocusPreset.classic25);
              }
            },
            onSelectCustom: () {
              if (preset != FocusPreset.custom) {
                controller.selectPreset(FocusPreset.custom);
              }
            },
          ),
          const SizedBox(height: 6),
          if (preset != FocusPreset.custom)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _PresetPill(
                  label: l10n.presetClassic,
                  isSelected: preset == FocusPreset.classic25,
                  onTap: () => controller.selectPreset(FocusPreset.classic25),
                ),
                _PresetPill(
                  label: l10n.presetDeep,
                  isSelected: preset == FocusPreset.deep50,
                  onTap: () => controller.selectPreset(FocusPreset.deep50),
                ),
                _PresetPill(
                  label: l10n.presetFreeflow,
                  isSelected: preset == FocusPreset.freeflow,
                  onTap: () => controller.selectPreset(FocusPreset.freeflow),
                ),
              ],
            )
          else
            _CustomFocusSummaryBar(
              focusMinutes: customFocusMinutes,
              breakMinutes: customBreakMinutes,
              onCustomize: () async {
                final picked = await showDamchinFocusCustomDialog(
                  context,
                  initialFocusMinutes: customFocusMinutes,
                  initialBreakMinutes: customBreakMinutes,
                );
                if (picked != null) {
                  controller.setCustomDurations(
                    focusMinutes: picked.focusMinutes,
                    breakMinutes: picked.breakMinutes,
                  );
                }
              },
            ),
          const SizedBox(height: 10),
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.linkedTaskLabel,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: context.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        linkedTask?.task.title ?? l10n.taskTitleHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                      ),
                      if (linkedTask != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _buildLinkedSubtitle(context, l10n, linkedTask),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall?.copyWith(color: tokens.lightZoneTextSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                DamchinTapScale(
                  enableHaptic: hapticEnabled,
                  onTap: () => _openTaskPickerSheet(context, ref, linkedTask?.task.id),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: tokens.recessedLightBg,
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                      border: Border.all(color: context.colorScheme.outlineVariant),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      l10n.changeTask,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: tokens.lightZoneTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DamchinTapScale(
                  enableHaptic: false,
                  onTap: linkedTask == null
                      ? null
                      : () async {
                          if (hapticEnabled) HapticFeedback.mediumImpact();
                          await ref
                              .read(damchinDatabaseProvider)
                              .toggleTaskCompletion(linkedTask.task.id, true);
                          controller.setLinkedTask(null);
                        },
                  child: Container(
                    width: DamchinSpacing.minTouchTarget,
                    height: DamchinSpacing.minTouchTarget,
                    decoration: BoxDecoration(color: tokens.doneBadgeBg, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Icon(Icons.check_circle_outline_rounded, size: 22, color: tokens.doneBadgeText),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: _FocusOfflineToggleTile(
                  label: l10n.toggleRainSound,
                  isActive: rainSoundEnabled,
                  activeIcon: const Icon(Icons.music_note_rounded, size: 20, color: DamchinColors.pureWhite),
                  inactiveIcon: Icon(Icons.music_off_rounded, size: 20, color: context.colorScheme.primary),
                  onTap: controller.toggleRainSound,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FocusOfflineToggleTile(
                  label: l10n.toggleHaptic,
                  isActive: hapticEnabled,
                  activeIcon: const Icon(Icons.vibration_rounded, size: 19, color: DamchinColors.pureWhite),
                  inactiveIcon: Icon(Icons.vibration_rounded, size: 19, color: context.colorScheme.primary),
                  onTap: controller.toggleHaptic,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FocusOfflineToggleTile(
                  label: l10n.toggleKeepAwake,
                  isActive: keepAwakeEnabled,
                  activeIcon: const Icon(Icons.light_mode_rounded, size: 19, color: DamchinColors.pureWhite),
                  inactiveIcon: Icon(Icons.light_mode_rounded, size: 19, color: tokens.routineBadgeText),
                  onTap: controller.toggleKeepAwake,
                ),
              ),
            ],
          ),
        ],
      ),
      bottomZoneChild: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 4),
          const RepaintBoundary(child: _FocusTimerOrb()),
          SizedBox(height: MediaQuery.sizeOf(context).height < 700 ? 14 : 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RecessedControlOrb(icon: Icons.replay_rounded, onTap: controller.resetTimer),
              const SizedBox(width: 24),
              DamchinTapScale(
                enableHaptic: false,
                onTap: controller.togglePlayPause,
                pressedScale: 0.93,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [DamchinColors.violetMid, DamchinColors.periwinkleStart, DamchinColors.lightPrimary],
                    ),
                    border: Border.all(color: DamchinColors.pureWhite.withValues(alpha: 0.35), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: DamchinColors.violetMid.withValues(alpha: 0.42),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 34,
                    color: DamchinColors.pureWhite,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              _RecessedControlOrb(
                icon: Directionality.of(context) == TextDirection.rtl
                    ? Icons.skip_previous_rounded
                    : Icons.skip_next_rounded,
                onTap: () => controller.completeCurrentSession(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const RepaintBoundary(
            child: _FocusHistorySection(),
          ),
        ],
      ),
    );
  }

  String _buildLinkedSubtitle(BuildContext context, AppLocalizations l10n, TaskWithDetails item) {
    final parts = <String>[];
    if (item.subtasks.isNotEmpty) {
      parts.add(
        l10n.subtasksProgress(
          DamchinFormatters.formatDigits(context, item.completedSubtasksCount),
          DamchinFormatters.formatDigits(context, item.subtasks.length),
        ),
      );
    }
    if (item.task.alarmTime != null) {
      parts.add(l10n.alarmPrefix(DamchinFormatters.formatTime(context, item.task.alarmTime!)));
    }
    if (parts.isEmpty) {
      parts.add(
        l10n.durationLabel(
          DamchinFormatters.formatDurationReadable(
            context,
            item.task.durationMinutes,
          ),
        ),
      );
    }
    return parts.join(' • ');
  }
}

class _FocusModeToggle extends StatelessWidget {
  final bool isCustomMode;
  final String pomodoroLabel;
  final String customLabel;
  final VoidCallback onSelectPomodoro;
  final VoidCallback onSelectCustom;

  const _FocusModeToggle({
    required this.isCustomMode,
    required this.pomodoroLabel,
    required this.customLabel,
    required this.onSelectPomodoro,
    required this.onSelectCustom,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    Widget buildTab({
      required Key key,
      required String label,
      required IconData icon,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: DamchinMotion.tabSwitch,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? tokens.neoCardBg : Colors.transparent,
              borderRadius: BorderRadius.circular(DamchinRadius.full),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: tokens.neoCardShadow,
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: selected
                        ? context.colorScheme.primary
                        : tokens.lightZoneTextSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    maxLines: 1,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: selected
                          ? tokens.lightZoneTextPrimary
                          : tokens.lightZoneTextSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return RecessedContainer(
      isDarkSurface: false,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          buildTab(
            key: const ValueKey('focus_mode_pomodoro'),
            label: pomodoroLabel,
            icon: Icons.timer_rounded,
            selected: !isCustomMode,
            onTap: onSelectPomodoro,
          ),
          buildTab(
            key: const ValueKey('focus_mode_custom'),
            label: customLabel,
            icon: Icons.tune_rounded,
            selected: isCustomMode,
            onTap: onSelectCustom,
          ),
        ],
      ),
    );
  }
}

class _CustomFocusSummaryBar extends StatelessWidget {
  final int focusMinutes;
  final int breakMinutes;
  final VoidCallback onCustomize;

  const _CustomFocusSummaryBar({
    required this.focusMinutes,
    required this.breakMinutes,
    required this.onCustomize,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final focusText =
        DamchinFormatters.formatDurationReadable(context, focusMinutes);
    final breakText = breakMinutes == 0
        ? l10n.focusBreakOffLabel
        : DamchinFormatters.formatDurationReadable(context, breakMinutes);

    final editPill = DamchinTapScale(
      onTap: onCustomize,
      child: Container(
        key: const ValueKey('preset_custom_pill'),
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: context.colorScheme.primary,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_rounded,
                size: 14,
                color: DamchinColors.pureWhite,
              ),
              const SizedBox(width: 5),
              Text(
                l10n.focusEditCustomButton,
                maxLines: 1,
                style: context.textTheme.labelSmall?.copyWith(
                  color: DamchinColors.pureWhite,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final infoContent = Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: DamchinColors.routineAmber.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(DamchinRadius.md),
          ),
          child: const Icon(
            Icons.tune_rounded,
            size: 17,
            color: DamchinColors.routineAmber,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${l10n.focusModeCustom}: $focusText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelLarge?.copyWith(
                  color: tokens.lightZoneTextPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${l10n.focusBreakDurationLabel}: $breakText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelSmall?.copyWith(
                  color: tokens.lightZoneTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return NeoCard(
      borderRadius: DamchinRadius.xl,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackVertically = constraints.maxWidth < 305;
          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                infoContent,
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: editPill,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: infoContent),
              const SizedBox(width: 10),
              editPill,
            ],
          );
        },
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return DamchinTapScale(
      enableHaptic: false,
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.colorScheme.primary : tokens.neoCardBg,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
          border: Border.all(color: isSelected ? context.colorScheme.primary : tokens.neoCardBorder),
          boxShadow: [BoxShadow(color: tokens.neoCardShadow, blurRadius: 12, offset: const Offset(0, 5))],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: isSelected ? context.colorScheme.onPrimary : tokens.lightZoneTextPrimary,
          ),
        ),
      ),
    );
  }
}

class _FocusOfflineToggleTile extends StatelessWidget {
  final String label;
  final bool isActive;
  final Widget activeIcon;
  final Widget inactiveIcon;
  final VoidCallback onTap;

  const _FocusOfflineToggleTile({
    required this.label,
    required this.isActive,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return DamchinTapScale(
      enableHaptic: false,
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? context.colorScheme.primary : tokens.neoCardBg,
          borderRadius: BorderRadius.circular(DamchinRadius.lg),
          border: Border.all(color: isActive ? context.colorScheme.primary : tokens.neoCardBorder),
          boxShadow: [BoxShadow(color: tokens.neoCardShadow, blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            isActive ? activeIcon : inactiveIcon,
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelSmall?.copyWith(
                color: isActive ? context.colorScheme.onPrimary : tokens.lightZoneTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecessedControlOrb extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RecessedControlOrb({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DamchinTapScale(
      enableHaptic: false,
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xBF0C0E1E),
          border: Border.all(color: const Color(0x18FFFFFF), width: 1),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 22, color: DamchinColors.lavenderMuted),
      ),
    );
  }
}

class _FocusTimerOrb extends ConsumerStatefulWidget {
  const _FocusTimerOrb();

  @override
  ConsumerState<_FocusTimerOrb> createState() => _FocusTimerOrbState();
}

class _FocusTimerOrbState extends ConsumerState<_FocusTimerOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (ref.read(focusControllerProvider).isRunning) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final double orbSize = size.height < 700
        ? (size.shortestSide * 0.50).clamp(176.0, 210.0)
        : (size.shortestSide * 0.58).clamp(192.0, 240.0);

    final isRunning = ref.watch(focusControllerProvider.select((s) => s.isRunning));
    final remainingSeconds = ref.watch(focusControllerProvider.select((s) => s.remainingSeconds));
    final progress = ref.watch(focusControllerProvider.select((s) => s.progress));
    final currentSession = ref.watch(focusControllerProvider.select((s) => s.currentSession));
    final totalSessions = ref.watch(focusControllerProvider.select((s) => s.totalSessions));

    if (isRunning && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!isRunning && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glowAlpha = isRunning ? (0.20 + _pulseController.value * 0.25) : 0.0;
        return Container(
          width: orbSize,
          height: orbSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xE61F2347), Color(0xF2141730)],
            ),
            border: Border.all(
              color: isRunning
                  ? DamchinColors.violetBloom.withValues(alpha: 0.45 + _pulseController.value * 0.25)
                  : const Color(0x29FFFFFF),
              width: isRunning ? 1.5 : 1.0,
            ),
            boxShadow: [
              const BoxShadow(color: Color(0x80080A1A), blurRadius: 28, offset: Offset(0, 14)),
              if (isRunning)
                BoxShadow(
                  color: DamchinColors.violetMid.withValues(alpha: glowAlpha),
                  blurRadius: 26 + _pulseController.value * 12,
                  spreadRadius: 2,
                ),
            ],
          ),
          alignment: Alignment.center,
          child: child,
        );
      },
      child: DamchinAnimatedProgressRing(
        progress: progress,
        size: orbSize - 20,
        strokeWidth: 12,
        centerChild: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DamchinFormatters.formatTimerSeconds(context, remainingSeconds),
                  textDirection: TextDirection.ltr,
                  style: context.textTheme.displayLarge?.copyWith(color: DamchinColors.pureWhite),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isRunning) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: DamchinColors.doneEmerald,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      l10n.focusSessionProgress(
                        DamchinFormatters.formatDigits(context, currentSession),
                        DamchinFormatters.formatDigits(context, totalSessions),
                      ),
                      style: context.textTheme.labelMedium?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PomodoroIntroContent extends StatelessWidget {
  final AppLocalizations l10n;

  const _PomodoroIntroContent({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final arrowIcon =
        isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: DamchinColors.violetMid.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(DamchinRadius.md),
                    border: Border.all(
                      color: DamchinColors.violetBloom.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Icon(
                    Icons.timer_rounded,
                    size: 16,
                    color: DamchinColors.violetBloom,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.pomodoroIntroTitle,
                    style: context.textTheme.titleMedium?.copyWith(
                      color: DamchinColors.pureWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: DamchinColors.violetMid.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(DamchinRadius.full),
                border: Border.all(
                  color: DamchinColors.violetBloom.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                l10n.pomodoroIntroBadge,
                style: context.textTheme.labelSmall?.copyWith(
                  color: DamchinColors.violetBloom,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          l10n.pomodoroIntroDesc,
          style: context.textTheme.bodySmall?.copyWith(
            color: DamchinColors.lavenderMuted,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: DamchinColors.midnightDeep.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(DamchinRadius.md),
            border: Border.all(color: DamchinColors.darkOutlineVariant),
          ),
          child: Wrap(
            spacing: 4,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PomodoroStepChip(label: l10n.pomodoroStep1),
              Icon(arrowIcon, size: 15, color: DamchinColors.lavenderMuted),
              _PomodoroStepChip(label: l10n.pomodoroStep2, highlight: true),
              Icon(arrowIcon, size: 15, color: DamchinColors.lavenderMuted),
              _PomodoroStepChip(label: l10n.pomodoroStep3),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _PomodoroBenefitRow(
          icon: Icons.bolt_rounded,
          accent: DamchinColors.routineAmber,
          title: l10n.pomodoroBenefit1Title,
          description: l10n.pomodoroBenefit1Desc,
        ),
        const SizedBox(height: 8),
        _PomodoroBenefitRow(
          icon: Icons.center_focus_strong_rounded,
          accent: DamchinColors.violetBloom,
          title: l10n.pomodoroBenefit2Title,
          description: l10n.pomodoroBenefit2Desc,
        ),
        const SizedBox(height: 8),
        _PomodoroBenefitRow(
          icon: Icons.spa_rounded,
          accent: DamchinColors.doneEmerald,
          title: l10n.pomodoroBenefit3Title,
          description: l10n.pomodoroBenefit3Desc,
        ),
      ],
    );
  }
}

class _PomodoroStepChip extends StatelessWidget {
  final String label;
  final bool highlight;

  const _PomodoroStepChip({required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? DamchinColors.violetMid.withValues(alpha: 0.35)
            : DamchinColors.midnightNavy.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(DamchinRadius.full),
        border: Border.all(
          color: highlight
              ? DamchinColors.violetBloom.withValues(alpha: 0.65)
              : DamchinColors.darkOutlineVariant,
        ),
      ),
      child: Text(
        label,
        style: context.textTheme.labelSmall?.copyWith(
          color: DamchinColors.pureWhite,
          fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _PomodoroBenefitRow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  const _PomodoroBenefitRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(DamchinRadius.sm),
          ),
          child: Icon(icon, size: 15, color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.textTheme.labelMedium?.copyWith(
                  color: DamchinColors.pureWhite,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                description,
                style: context.textTheme.bodySmall?.copyWith(
                  color: DamchinColors.lavenderMuted,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _FocusHistoryRange { last1Day, last3Days, last7Days }

class _FocusHistorySection extends ConsumerStatefulWidget {
  const _FocusHistorySection();

  @override
  ConsumerState<_FocusHistorySection> createState() =>
      _FocusHistorySectionState();
}

class _FocusHistorySectionState extends ConsumerState<_FocusHistorySection> {
  _FocusHistoryRange _range = _FocusHistoryRange.last7Days;
  bool _isExportingPdf = false;

  Future<void> _downloadFocusPdf({
    required List<FocusSession> allSessions,
    required List<TaskWithDetails> allTasks,
    required List<SpaceWithCount> spaces,
    required bool isFa,
  }) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final pdfService = ref.read(historyPdfServiceProvider);

    try {
      final outcome = await pdfService.exportAndDownloadFocusPdf(
        sessions: allSessions,
        allTasks: allTasks,
        spaces: spaces,
        isFa: isFa,
      );
      if (!mounted) return;
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: DamchinColors.midnightNavy,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DamchinRadius.lg),
            ),
            content: Text(
              l10n.focusPdfSavedSuccess,
              style: const TextStyle(
                color: DamchinColors.pureWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
            action: SnackBarAction(
              label: l10n.statsPdfShareAction,
              textColor: DamchinColors.violetBloom,
              onPressed: () => pdfService.sharePdfFile(
                outcome.appCopyFile,
                isFa: isFa,
                shareText: isFa
                    ? 'گزارش تحلیلی تمرکز و پومودورو دم‌چین'
                    : 'Damchin Focus & Pomodoro Analytics Report',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  DateTime _rangeCutoff(DateTime today) {
    final todayStart = DateTime(today.year, today.month, today.day);
    return switch (_range) {
      _FocusHistoryRange.last1Day =>
        todayStart.subtract(const Duration(days: 1)),
      _FocusHistoryRange.last3Days =>
        todayStart.subtract(const Duration(days: 2)),
      _FocusHistoryRange.last7Days =>
        todayStart.subtract(const Duration(days: 6)),
    };
  }

  String _presetTitle(AppLocalizations l10n, FocusPreset preset) =>
      switch (preset) {
        FocusPreset.classic25 => l10n.presetClassic,
        FocusPreset.deep50 => l10n.presetDeep,
        FocusPreset.freeflow => l10n.presetFreeflow,
        FocusPreset.custom => l10n.focusModeCustom,
      };

  Color _presetColor(FocusPreset preset) => switch (preset) {
        FocusPreset.classic25 => DamchinColors.violetBloom,
        FocusPreset.deep50 => DamchinColors.doneEmerald,
        FocusPreset.freeflow => DamchinColors.cyanTint,
        FocusPreset.custom => DamchinColors.routineAmber,
      };

  String _dayShortLetter(DateTime date, bool isFa) {
    const faLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    const enLetters = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];
    return (isFa ? faLetters : enLetters)[(date.weekday + 1) % 7];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final hapticEnabled =
        ref.watch(focusControllerProvider.select((s) => s.hapticEnabled));
    final today = ref.watch(currentDayProvider);
    final weeklySessions =
        ref.watch(weeklyFocusSessionsProvider).valueOrNull ?? const [];
    final allSessions =
        ref.watch(allFocusSessionsProvider).valueOrNull ?? weeklySessions;
    final allTasks =
        ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
    final spaces =
        ref.watch(spacesWithCountsProvider).valueOrNull ?? const [];

    final cutoff = _rangeCutoff(today);
    final filteredSessions = weeklySessions
        .where((s) => !s.completedAt.isBefore(cutoff))
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final filteredMinutes = filteredSessions.fold<int>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );

    final activeDaysCount = allSessions
        .map((s) => DamchinDatabase.toDateKey(s.completedAt))
        .toSet()
        .length;

    final taskById = <String, TaskWithDetails>{
      for (final item in allTasks) item.task.id: item,
    };
    final spaceById = <String, Space>{
      for (final entry in spaces) entry.space.id: entry.space,
    };

    final todayStart = DateTime(today.year, today.month, today.day);
    final minutesByKey = <String, int>{};
    for (final s in weeklySessions) {
      final key = DamchinDatabase.toDateKey(s.completedAt);
      minutesByKey.update(
        key,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );
    }

    final chartDays = List<DateTime>.generate(
      7,
      (i) => todayStart.subtract(Duration(days: 6 - i)),
    );
    final maxDayMinutes = chartDays.fold<int>(1, (best, day) {
      final mins = minutesByKey[DamchinDatabase.toDateKey(day)] ?? 0;
      return mins > best ? mins : best;
    });

    final durationText = DamchinFormatters.formatDurationReadable(
      context,
      filteredMinutes,
    );

    return DarkGlassCard(
      key: const ValueKey('focus_history_card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: DamchinColors.violetMid.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(DamchinRadius.md),
                  border: Border.all(
                    color: DamchinColors.violetBloom.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: DamchinColors.violetBloom,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.focusHistoryTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: DamchinColors.midnightDeep.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                      border: Border.all(color: DamchinColors.darkOutlineVariant),
                    ),
                    child: Text(
                      '${l10n.focusHistorySessionsCount(DamchinFormatters.formatDigits(context, filteredSessions.length))} • $durationText',
                      maxLines: 1,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: DamchinColors.violetBloom,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3 selectable range pills: Past Day, Past 3 Days, Past Week
          Row(
            children: [
              Expanded(
                child: _FocusPeriodChip(
                  key: const ValueKey('focus_range_1d'),
                  label: l10n.focusHistoryRange1d,
                  isSelected: _range == _FocusHistoryRange.last1Day,
                  onTap: () {
                    if (hapticEnabled) HapticFeedback.selectionClick();
                    setState(() => _range = _FocusHistoryRange.last1Day);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _FocusPeriodChip(
                  key: const ValueKey('focus_range_3d'),
                  label: l10n.focusHistoryRange3d,
                  isSelected: _range == _FocusHistoryRange.last3Days,
                  onTap: () {
                    if (hapticEnabled) HapticFeedback.selectionClick();
                    setState(() => _range = _FocusHistoryRange.last3Days);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _FocusPeriodChip(
                  key: const ValueKey('focus_range_7d'),
                  label: l10n.focusHistoryRange7d,
                  isSelected: _range == _FocusHistoryRange.last7Days,
                  onTap: () {
                    if (hapticEnabled) HapticFeedback.selectionClick();
                    setState(() => _range = _FocusHistoryRange.last7Days);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Mini 7-day bar pulse highlighting active period
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            decoration: BoxDecoration(
              color: DamchinColors.midnightDeep.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(DamchinRadius.md),
              border: Border.all(color: DamchinColors.darkOutlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: chartDays.map((day) {
                final key = DamchinDatabase.toDateKey(day);
                final mins = minutesByKey[key] ?? 0;
                final inRange = !day.isBefore(cutoff);
                final ratio = mins == 0 ? 0.0 : (mins / maxDayMinutes).clamp(0.15, 1.0);
                final barHeight = mins == 0 ? 5.0 : 10.0 + ratio * 32.0;

                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        mins == 0
                            ? '·'
                            : DamchinFormatters.formatDigits(context, mins),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          fontSize: 9.5,
                          color: inRange && mins > 0
                              ? DamchinColors.pureWhite
                              : DamchinColors.lavenderMuted.withValues(alpha: 0.5),
                          fontWeight: inRange ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: DamchinMotion.tabSwitch,
                        width: 14,
                        height: barHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: mins > 0 && inRange
                              ? DamchinColors.brandGradient
                              : null,
                          color: mins == 0
                              ? DamchinColors.midnightNavy
                              : (inRange
                                  ? null
                                  : DamchinColors.lavenderMuted.withValues(alpha: 0.22)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _dayShortLetter(day, isFa),
                        style: context.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: inRange
                              ? DamchinColors.violetBloom
                              : DamchinColors.lavenderMuted.withValues(alpha: 0.5),
                          fontWeight: inRange ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (filteredSessions.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(DamchinRadius.md),
                border: Border.all(
                  color: DamchinColors.darkOutlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Text(
                l10n.focusHistoryEmpty,
                textAlign: TextAlign.center,
                style: context.textTheme.bodySmall?.copyWith(
                  color: DamchinColors.lavenderMuted,
                ),
              ),
            )
          else
            Column(
              children: filteredSessions.take(8).map((s) {
                final linked = s.taskId == null ? null : taskById[s.taskId!];
                final space =
                    (s.spaceId != null ? spaceById[s.spaceId!] : null) ??
                        linked?.space;
                final title = linked?.task.title ?? l10n.focusFreeSessionTitle;
                final presetColor = _presetColor(s.preset);
                final spaceColor = space == null
                    ? presetColor
                    : Color(space.accentColorHex);
                final spaceName = space == null
                    ? null
                    : (isFa ? space.titleFa : space.titleEn);
                final dateLabel = DamchinFormatters.formatFullDayDateByLocale(
                  s.completedAt,
                  isFa: isFa,
                );
                final timeLabel =
                    DamchinFormatters.formatTime(context, s.completedAt);
                final durLabel = DamchinFormatters.formatDurationReadable(
                  context,
                  s.durationMinutes,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: DamchinColors.midnightDeep.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                      border: Border.all(color: DamchinColors.darkOutlineVariant),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: spaceColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (spaceName != null) spaceName,
                                  _presetTitle(l10n, s.preset),
                                  '$dateLabel • $timeLabel',
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelSmall?.copyWith(
                                  fontSize: 10.5,
                                  color: DamchinColors.lavenderMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: presetColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(DamchinRadius.full),
                            border: Border.all(
                              color: presetColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            durLabel,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: presetColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 12),

          // All-Time Focus Archive & Analytical PDF Export Block
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DamchinColors.midnightDeep.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(DamchinRadius.lg),
              border: Border.all(
                color: DamchinColors.violetBloom.withValues(alpha: 0.34),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: DamchinColors.violetMid.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(DamchinRadius.md),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 20,
                        color: DamchinColors.violetBloom,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.focusHistoryAllTimeSummary(
                              DamchinFormatters.formatDigits(
                                context,
                                activeDaysCount,
                              ),
                              DamchinFormatters.formatDigits(
                                context,
                                allSessions.length,
                              ),
                            ),
                            style: context.textTheme.labelMedium?.copyWith(
                              color: DamchinColors.pureWhite,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.focusDownloadPdfSubtitle,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: DamchinColors.lavenderMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Damchin3DButton(
                  key: const ValueKey('focus_download_pdf_btn'),
                  label: _isExportingPdf
                      ? l10n.statsPdfGenerating
                      : l10n.focusDownloadPdfCta,
                  icon: _isExportingPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: DamchinColors.pureWhite,
                          ),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          size: 18,
                          color: DamchinColors.pureWhite,
                        ),
                  onPressed: _isExportingPdf
                      ? null
                      : () {
                          if (hapticEnabled) HapticFeedback.lightImpact();
                          _downloadFocusPdf(
                            allSessions: allSessions,
                            allTasks: allTasks,
                            spaces: spaces,
                            isFa: isFa,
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

class _FocusPeriodChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FocusPeriodChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: isSelected ? DamchinColors.brandGradient : null,
          color: isSelected
              ? null
              : DamchinColors.midnightDeep.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(DamchinRadius.full),
          border: Border.all(
            color: isSelected
                ? DamchinColors.violetBloom
                : DamchinColors.darkOutlineVariant,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: context.textTheme.labelSmall?.copyWith(
            color: isSelected
                ? DamchinColors.pureWhite
                : DamchinColors.lavenderMuted,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
