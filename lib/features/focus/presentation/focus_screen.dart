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
import '../../../core/widgets/damchin_surfaces.dart';
import 'focus_controller.dart';

class FocusScreen extends ConsumerWidget {
  final Widget bottomNavigationBar;

  const FocusScreen({super.key, required this.bottomNavigationBar});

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
    final isRunning = ref.watch(focusControllerProvider.select((s) => s.isRunning));
    final rainSoundEnabled = ref.watch(focusControllerProvider.select((s) => s.rainSoundEnabled));
    final hapticEnabled = ref.watch(focusControllerProvider.select((s) => s.hapticEnabled));
    final keepAwakeEnabled = ref.watch(focusControllerProvider.select((s) => s.keepAwakeEnabled));
    final controller = ref.read(focusControllerProvider.notifier);
    final linkedTask = ref.watch(linkedFocusTaskProvider);

    return DamchinDualToneScaffold(
      polarity: DualTonePolarity.lightTopDarkBottom,
      bottomSafePadding: 118,
      bottomNavigationBar: bottomNavigationBar,
      topZoneChild: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.focusTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineLarge?.copyWith(color: tokens.lightZoneTextPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: tokens.neoCardBg,
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                    border: Border.all(color: tokens.neoCardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, size: 14, color: context.colorScheme.primary),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l10n.focusLocalBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.labelSmall?.copyWith(color: tokens.lightZoneTextSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DamchinSpacing.gutterMd),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _PresetPill(
                  label: l10n.presetClassic,
                  isSelected: preset == FocusPreset.classic25,
                  onTap: () => controller.selectPreset(FocusPreset.classic25),
                ),
                const SizedBox(width: 8),
                _PresetPill(
                  label: l10n.presetDeep,
                  isSelected: preset == FocusPreset.deep50,
                  onTap: () => controller.selectPreset(FocusPreset.deep50),
                ),
                const SizedBox(width: 8),
                _PresetPill(
                  label: l10n.presetFreeflow,
                  isSelected: preset == FocusPreset.freeflow,
                  onTap: () => controller.selectPreset(FocusPreset.freeflow),
                ),
              ],
            ),
          ),
          const SizedBox(height: DamchinSpacing.gutterLg),
          NeoCard(
            borderRadius: DamchinRadius.xl,
            padding: const EdgeInsets.all(16),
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
                  onTap: linkedTask == null
                      ? null
                      : () async {
                          HapticFeedback.mediumImpact();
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
          const SizedBox(height: 8),
          const RepaintBoundary(child: _FocusTimerOrb()),
          SizedBox(height: MediaQuery.sizeOf(context).height < 700 ? 18 : 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RecessedControlOrb(icon: Icons.replay_rounded, onTap: controller.resetTimer),
              const SizedBox(width: 24),
              DamchinTapScale(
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
      parts.add(l10n.durationPrefix(DamchinFormatters.formatDigits(context, item.task.durationMinutes)));
    }
    return parts.join(' • ');
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetPill({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return DamchinTapScale(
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
