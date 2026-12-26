import 'dart:async';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';

@immutable
class FocusState {
  final FocusPreset preset;
  final int customFocusMinutes;
  final int customBreakMinutes;
  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final bool isBreakPhase;
  final int currentSession;
  final int totalSessions;
  final String? linkedTaskId;
  final bool rainSoundEnabled;
  final bool hapticEnabled;
  final bool keepAwakeEnabled;

  const FocusState({
    this.preset = FocusPreset.classic25,
    this.customFocusMinutes = 90,
    this.customBreakMinutes = 15,
    this.totalSeconds = 25 * 60,
    this.remainingSeconds = 25 * 60,
    this.isRunning = false,
    this.isBreakPhase = false,
    this.currentSession = 1,
    this.totalSessions = 4,
    this.linkedTaskId,
    this.rainSoundEnabled = false,
    this.hapticEnabled = true,
    this.keepAwakeEnabled = true,
  });

  double get progress {
    if (preset == FocusPreset.freeflow) {
      return ((remainingSeconds % 3600) / 3600).clamp(0.0, 1.0);
    }
    if (totalSeconds <= 0) return 0;
    return (1.0 - (remainingSeconds / totalSeconds)).clamp(0.0, 1.0);
  }

  FocusState copyWith({
    FocusPreset? preset,
    int? customFocusMinutes,
    int? customBreakMinutes,
    int? totalSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? isBreakPhase,
    int? currentSession,
    int? totalSessions,
    String? linkedTaskId,
    bool clearLinkedTask = false,
    bool? rainSoundEnabled,
    bool? hapticEnabled,
    bool? keepAwakeEnabled,
  }) {
    return FocusState(
      preset: preset ?? this.preset,
      customFocusMinutes: customFocusMinutes ?? this.customFocusMinutes,
      customBreakMinutes: customBreakMinutes ?? this.customBreakMinutes,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isBreakPhase: isBreakPhase ?? this.isBreakPhase,
      currentSession: currentSession ?? this.currentSession,
      totalSessions: totalSessions ?? this.totalSessions,
      linkedTaskId: clearLinkedTask ? null : (linkedTaskId ?? this.linkedTaskId),
      rainSoundEnabled: rainSoundEnabled ?? this.rainSoundEnabled,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      keepAwakeEnabled: keepAwakeEnabled ?? this.keepAwakeEnabled,
    );
  }
}

class FocusController extends Notifier<FocusState> {
  static const _uuid = Uuid();
  Timer? _ticker;

  @override
  FocusState build() {
    ref.onDispose(() => _ticker?.cancel());
    try {
      final settings = ref.read(appSettingsProvider);
      return FocusState(
        hapticEnabled: settings.focusHapticEnabled,
        keepAwakeEnabled: settings.focusKeepAwakeEnabled,
      );
    } catch (_) {
      return const FocusState();
    }
  }

  int _focusDurationFor(FocusPreset preset) => switch (preset) {
        FocusPreset.classic25 => 25 * 60,
        FocusPreset.deep50 => 50 * 60,
        FocusPreset.freeflow => 0,
        FocusPreset.custom => state.customFocusMinutes * 60,
      };

  int _breakDurationFor(FocusPreset preset) => switch (preset) {
        FocusPreset.classic25 => 5 * 60,
        FocusPreset.deep50 => 10 * 60,
        FocusPreset.freeflow => 0,
        FocusPreset.custom => state.customBreakMinutes * 60,
      };

  void setCustomDurations({
    required int focusMinutes,
    required int breakMinutes,
  }) {
    final safeFocus = focusMinutes.clamp(1, 12 * 60);
    final safeBreak = breakMinutes.clamp(0, 60);
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(
      preset: FocusPreset.custom,
      customFocusMinutes: safeFocus,
      customBreakMinutes: safeBreak,
      totalSeconds: safeFocus * 60,
      remainingSeconds: safeFocus * 60,
      isRunning: false,
      isBreakPhase: false,
      currentSession: 1,
    );
    unawaited(_syncDeviceEffects());
  }

  void selectPreset(FocusPreset preset) {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    _ticker?.cancel();
    final duration = _focusDurationFor(preset);
    state = state.copyWith(
      preset: preset,
      totalSeconds: duration,
      remainingSeconds: duration,
      isRunning: false,
      isBreakPhase: false,
      currentSession: 1,
    );
    unawaited(_syncDeviceEffects());
  }

  void setLinkedTask(String? taskId) {
    state = state.copyWith(linkedTaskId: taskId, clearLinkedTask: taskId == null);
  }

  Future<void> toggleRainSound() async {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    final next = !state.rainSoundEnabled;
    state = state.copyWith(rainSoundEnabled: next);
    unawaited(ref.read(focusAudioServiceProvider).setRainSound(next));
  }

  void toggleHaptic() {
    final next = !state.hapticEnabled;
    state = state.copyWith(hapticEnabled: next);
    if (next) HapticFeedback.selectionClick();
    try {
      unawaited(ref.read(appSettingsProvider.notifier).setFocusHaptic(next));
    } catch (_) {}
  }

  Future<void> toggleKeepAwake() async {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    final next = !state.keepAwakeEnabled;
    state = state.copyWith(keepAwakeEnabled: next);
    unawaited(
      ref.read(focusAudioServiceProvider).setKeepScreenAwake(next && state.isRunning),
    );
    try {
      unawaited(ref.read(appSettingsProvider.notifier).setFocusKeepAwake(next));
    } catch (_) {}
  }

  Future<void> togglePlayPause() async {
    if (state.hapticEnabled) HapticFeedback.mediumImpact();

    if (state.isRunning) {
      _ticker?.cancel();
      _ticker = null;
      state = state.copyWith(isRunning: false);
      unawaited(_syncDeviceEffects());
      return;
    }

    state = state.copyWith(isRunning: true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.preset == FocusPreset.freeflow) {
        state = state.copyWith(remainingSeconds: state.remainingSeconds + 1);
      } else {
        if (state.remainingSeconds <= 1) {
          completeCurrentSession(autoTriggered: true);
        } else {
          state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
        }
      }
    });
    unawaited(_syncDeviceEffects());
  }

  Future<void> resetTimer() async {
    if (state.hapticEnabled) HapticFeedback.lightImpact();
    _ticker?.cancel();
    _ticker = null;
    final duration = state.isBreakPhase
        ? _breakDurationFor(state.preset)
        : _focusDurationFor(state.preset);
    state = state.copyWith(isRunning: false, totalSeconds: duration, remainingSeconds: duration);
    unawaited(_syncDeviceEffects());
  }

  Future<void> completeCurrentSession({bool autoTriggered = false}) async {
    _ticker?.cancel();
    if (state.hapticEnabled) HapticFeedback.heavyImpact();

    if (!state.isBreakPhase) {
      final elapsedSeconds = state.preset == FocusPreset.freeflow
          ? state.remainingSeconds
          : (autoTriggered ? state.totalSeconds : (state.totalSeconds - state.remainingSeconds));
      final elapsedMinutes = (elapsedSeconds / 60).round();

      if (elapsedMinutes >= 1) {
        final tasks = ref.read(allActiveTasksProvider).valueOrNull ?? const [];
        String? linkedSpaceId;
        for (final t in tasks) {
          if (t.task.id == state.linkedTaskId) {
            linkedSpaceId = t.space.id;
            break;
          }
        }

        await ref.read(damchinDatabaseProvider).recordFocusSession(
              FocusSessionsCompanion.insert(
                id: _uuid.v4(),
                taskId: drift.Value(state.linkedTaskId),
                spaceId: drift.Value(linkedSpaceId),
                preset: drift.Value(state.preset),
                durationMinutes: elapsedMinutes,
              ),
            );
      }
    }

    if (state.preset == FocusPreset.freeflow) {
      state = state.copyWith(isRunning: false, remainingSeconds: 0);
      await _syncDeviceEffects();
      return;
    }

    if (!state.isBreakPhase) {
      final breakSec = _breakDurationFor(state.preset);
      if (breakSec > 0) {
        state = state.copyWith(
          isRunning: false,
          isBreakPhase: true,
          totalSeconds: breakSec,
          remainingSeconds: breakSec,
        );
      } else {
        final nextSession =
            state.currentSession >= state.totalSessions ? 1 : state.currentSession + 1;
        final focusSec = _focusDurationFor(state.preset);
        state = state.copyWith(
          isRunning: false,
          isBreakPhase: false,
          currentSession: nextSession,
          totalSeconds: focusSec,
          remainingSeconds: focusSec,
        );
      }
    } else {
      final nextSession =
          state.currentSession >= state.totalSessions ? 1 : state.currentSession + 1;
      final focusSec = _focusDurationFor(state.preset);
      state = state.copyWith(
        isRunning: false,
        isBreakPhase: false,
        currentSession: nextSession,
        totalSeconds: focusSec,
        remainingSeconds: focusSec,
      );
    }
    await _syncDeviceEffects();
  }

  Future<void> _syncDeviceEffects() async {
    final audio = ref.read(focusAudioServiceProvider);
    await audio.setRainSound(state.rainSoundEnabled && state.isRunning);
    await audio.setKeepScreenAwake(state.keepAwakeEnabled && state.isRunning);
  }
}

final focusControllerProvider =
    NotifierProvider<FocusController, FocusState>(FocusController.new);

final linkedFocusTaskProvider = Provider<TaskWithDetails?>((ref) {
  final linkedTaskId = ref.watch(focusControllerProvider.select((s) => s.linkedTaskId));
  final tasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
  final activeTasks = tasks.where((t) => !t.task.isCompleted).toList();
  if (activeTasks.isEmpty) return null;

  if (linkedTaskId != null) {
    for (final t in activeTasks) {
      if (t.task.id == linkedTaskId) return t;
    }
  }
  for (final t in activeTasks) {
    if (t.task.linkedToPomodoro) return t;
  }
  return activeTasks.first;
});
