import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/providers/damchin_providers.dart';

@immutable
class DamchinTaskSaveResult {
  final String taskId;
  final String title;
  final DateTime? scheduledDate;
  final int? startMinuteOfDay;
  final String spaceId;
  final bool isNew;
  final bool isDeleted;
  final bool isDuplicate;
  final bool isForTomorrow;

  const DamchinTaskSaveResult({
    required this.taskId,
    required this.title,
    required DateTime this.scheduledDate,
    required this.startMinuteOfDay,
    required this.spaceId,
    required this.isNew,
    this.isDeleted = false,
    this.isDuplicate = false,
    this.isForTomorrow = false,
  });

  const DamchinTaskSaveResult.deleted({
    required this.taskId,
    required this.title,
  })  : scheduledDate = null,
        startMinuteOfDay = null,
        spaceId = '',
        isNew = false,
        isDeleted = true,
        isDuplicate = false,
        isForTomorrow = false;
}

class RecentlySavedTaskNotifier extends Notifier<DamchinTaskSaveResult?> {
  Timer? _clearTimer;

  @override
  DamchinTaskSaveResult? build() {
    ref.onDispose(() => _clearTimer?.cancel());
    return null;
  }

  void notifySaved(DamchinTaskSaveResult result) {
    _clearTimer?.cancel();
    state = result;
    if (!result.isDeleted) {
      _clearTimer = Timer(const Duration(milliseconds: 2600), () {
        state = null;
      });
    }
  }
}

final recentlySavedTaskProvider =
    NotifierProvider<RecentlySavedTaskNotifier, DamchinTaskSaveResult?>(
  RecentlySavedTaskNotifier.new,
);

enum TodayFilterMode { all, active, completed, routine }

@immutable
class TodayFilterState {
  final String searchQuery;
  final TodayFilterMode mode;
  final TaskPriority? priority;
  final String? spaceId;
  final bool onlyWithReminder;

  const TodayFilterState({
    this.searchQuery = '',
    this.mode = TodayFilterMode.all,
    this.priority,
    this.spaceId,
    this.onlyWithReminder = false,
  });

  bool get hasActiveFilters =>
      mode != TodayFilterMode.all ||
      priority != null ||
      spaceId != null ||
      onlyWithReminder;

  int get activeFilterCount =>
      (mode != TodayFilterMode.all ? 1 : 0) +
      (priority != null ? 1 : 0) +
      (spaceId != null ? 1 : 0) +
      (onlyWithReminder ? 1 : 0);

  TodayFilterState copyWith({
    String? searchQuery,
    TodayFilterMode? mode,
    TaskPriority? priority,
    bool clearPriority = false,
    String? spaceId,
    bool clearSpaceId = false,
    bool? onlyWithReminder,
  }) {
    return TodayFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      mode: mode ?? this.mode,
      priority: clearPriority ? null : (priority ?? this.priority),
      spaceId: clearSpaceId ? null : (spaceId ?? this.spaceId),
      onlyWithReminder: onlyWithReminder ?? this.onlyWithReminder,
    );
  }
}

class TodayFilterNotifier extends Notifier<TodayFilterState> {
  @override
  TodayFilterState build() => const TodayFilterState();

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query.trim());
  }

  void setFilterMode(TodayFilterMode mode) {
    state = state.copyWith(mode: mode);
  }

  void setPriority(TaskPriority? priority) {
    if (priority == null || state.priority == priority) {
      state = state.copyWith(clearPriority: true);
    } else {
      state = state.copyWith(priority: priority);
    }
  }

  void setSpaceId(String? spaceId) {
    if (spaceId == null || state.spaceId == spaceId) {
      state = state.copyWith(clearSpaceId: true);
    } else {
      state = state.copyWith(spaceId: spaceId);
    }
  }

  void toggleOnlyWithReminder() {
    state = state.copyWith(onlyWithReminder: !state.onlyWithReminder);
  }

  void resetFilters({bool clearSearch = false}) {
    state = TodayFilterState(
      searchQuery: clearSearch ? '' : state.searchQuery,
    );
  }

  void cycleFilterMode() {
    const values = TodayFilterMode.values;
    final next = values[(state.mode.index + 1) % values.length];
    state = state.copyWith(mode: next);
  }
}

final todayFilterProvider =
    NotifierProvider<TodayFilterNotifier, TodayFilterState>(
  TodayFilterNotifier.new,
);

@immutable
class TodayOverviewSummary {
  final int totalCount;
  final int completedCount;
  final double progress;
  final int totalPlannedMinutes;
  final int activeStreakDays;

  const TodayOverviewSummary({
    required this.totalCount,
    required this.completedCount,
    required this.progress,
    required this.totalPlannedMinutes,
    required this.activeStreakDays,
  });

  int get plannedHours => totalPlannedMinutes ~/ 60;
  int get plannedRemainderMinutes => totalPlannedMinutes % 60;
}

final todayOverviewProvider = Provider<TodayOverviewSummary>((ref) {
  final tasks = ref.watch(todayTasksProvider).valueOrNull ?? const [];
  final habits = ref.watch(habitsWithLogsProvider).valueOrNull ?? const [];

  final total = tasks.length;
  final done = tasks.where((t) => t.task.isCompleted).length;
  final minutes = tasks.fold<int>(0, (sum, t) => sum + t.task.durationMinutes);
  final maxStreak = habits.fold<int>(
    0,
    (best, h) => h.habit.streakDays > best ? h.habit.streakDays : best,
  );

  return TodayOverviewSummary(
    totalCount: total,
    completedCount: done,
    progress: total == 0 ? 0.0 : done / total,
    totalPlannedMinutes: minutes,
    activeStreakDays: maxStreak,
  );
});

@immutable
class GroupedTodayTasks {
  final List<TaskWithDetails> morning;
  final List<TaskWithDetails> afternoon;
  final List<TaskWithDetails> evening;

  const GroupedTodayTasks({
    required this.morning,
    required this.afternoon,
    required this.evening,
  });

  bool get isEmpty => morning.isEmpty && afternoon.isEmpty && evening.isEmpty;
}

final groupedTodayTasksProvider = Provider<AsyncValue<GroupedTodayTasks>>((ref) {
  final filter = ref.watch(todayFilterProvider);
  final todayAsync = ref.watch(todayTasksProvider);

  return todayAsync.whenData((items) {
    final q = filter.searchQuery.toLowerCase();

    final filtered = items.where((item) {
      final t = item.task;

      final matchesMode = switch (filter.mode) {
        TodayFilterMode.all => true,
        TodayFilterMode.active => !t.isCompleted,
        TodayFilterMode.completed => t.isCompleted,
        TodayFilterMode.routine => t.isRoutine,
      };
      if (!matchesMode) return false;

      if (filter.priority != null && t.priority != filter.priority) {
        return false;
      }

      if (filter.spaceId != null && item.space.id != filter.spaceId) {
        return false;
      }

      if (filter.onlyWithReminder && t.alarmTime == null) {
        return false;
      }

      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q) ||
          item.space.titleFa.toLowerCase().contains(q) ||
          item.space.titleEn.toLowerCase().contains(q);
    }).toList();

    final morning = <TaskWithDetails>[];
    final afternoon = <TaskWithDetails>[];
    final evening = <TaskWithDetails>[];

    for (final item in filtered) {
      final minute = item.task.startMinuteOfDay ??
          (item.task.alarmTime != null
              ? item.task.alarmTime!.hour * 60 + item.task.alarmTime!.minute
              : null);

      if (minute == null || minute < 12 * 60) {
        morning.add(item);
      } else if (minute < 17 * 60) {
        afternoon.add(item);
      } else {
        evening.add(item);
      }
    }

    return GroupedTodayTasks(
      morning: morning,
      afternoon: afternoon,
      evening: evening,
    );
  });
});
