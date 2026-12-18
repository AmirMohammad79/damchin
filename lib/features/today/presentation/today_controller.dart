import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/services/local_alarm_service.dart';

@immutable
class DamchinTaskSaveResult {
  final String taskId;
  final String title;
  final DateTime? scheduledDate;
  final int? startMinuteOfDay;
  final String spaceId;
  final bool isNew;
  final bool isDeleted;
  final bool alarmScheduled;
  final AlarmScheduleFailureReason? alarmWarning;

  const DamchinTaskSaveResult({
    required this.taskId,
    required this.title,
    required DateTime this.scheduledDate,
    required this.startMinuteOfDay,
    required this.spaceId,
    required this.isNew,
    this.isDeleted = false,
    this.alarmScheduled = false,
    this.alarmWarning,
  });

  const DamchinTaskSaveResult.deleted({
    required this.taskId,
    required this.title,
  })  : scheduledDate = null,
        startMinuteOfDay = null,
        spaceId = '',
        isNew = false,
        isDeleted = true,
        alarmScheduled = false,
        alarmWarning = null;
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
  final int upcomingDayCount;

  const TodayOverviewSummary({
    required this.totalCount,
    required this.completedCount,
    required this.progress,
    required this.totalPlannedMinutes,
    required this.activeStreakDays,
    this.upcomingDayCount = 0,
  });

  int get plannedHours => totalPlannedMinutes ~/ 60;
  int get plannedRemainderMinutes => totalPlannedMinutes % 60;
}

enum TodayHorizonMode { singleDay, upcoming }

@immutable
class TodayHorizonState {
  final TodayHorizonMode mode;
  final DateTime selectedDate;

  const TodayHorizonState({
    required this.mode,
    required this.selectedDate,
  });

  bool get isUpcoming => mode == TodayHorizonMode.upcoming;
  bool get isSingleDay => mode == TodayHorizonMode.singleDay;

  static DateTime normalize(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool isSameSelectedDay(DateTime date) =>
      isSingleDay && normalize(date) == selectedDate;
}

class TodayHorizonNotifier extends Notifier<TodayHorizonState> {
  @override
  TodayHorizonState build() {
    final today = ref.watch(currentDayProvider);
    return TodayHorizonState(
      mode: TodayHorizonMode.singleDay,
      selectedDate: TodayHorizonState.normalize(today),
    );
  }

  void selectToday() {
    final today = ref.read(currentDayProvider);
    state = TodayHorizonState(
      mode: TodayHorizonMode.singleDay,
      selectedDate: TodayHorizonState.normalize(today),
    );
  }

  void selectDate(DateTime date) {
    state = TodayHorizonState(
      mode: TodayHorizonMode.singleDay,
      selectedDate: TodayHorizonState.normalize(date),
    );
  }

  void selectUpcoming() {
    state = TodayHorizonState(
      mode: TodayHorizonMode.upcoming,
      selectedDate: state.selectedDate,
    );
  }
}

final todayHorizonProvider =
    NotifierProvider<TodayHorizonNotifier, TodayHorizonState>(
  TodayHorizonNotifier.new,
);

final preferredTaskCreationDateProvider = Provider<DateTime>((ref) {
  final today = ref.watch(currentDayProvider);
  final horizon = ref.watch(todayHorizonProvider);
  if (horizon.isUpcoming) {
    return DateTime(today.year, today.month, today.day + 1);
  }
  return horizon.selectedDate;
});

List<TaskWithDetails> tasksForCalendarDay(
  List<TaskWithDetails> items,
  DateTime targetDay,
  DateTime today,
) {
  final target = TodayHorizonState.normalize(targetDay);
  final baseToday = TodayHorizonState.normalize(today);

  return items.where((item) {
    final t = item.task;
    final d = t.scheduledDate;

    if (t.repeatRule == 'daily') {
      if (d == null) return true;
      final scheduledDay = TodayHorizonState.normalize(d);
      if (!scheduledDay.isAfter(target)) return true;
    }

    if (t.repeatRule == 'sat_mon_wed') {
      final isMatchingWeekday = target.weekday == DateTime.saturday ||
          target.weekday == DateTime.monday ||
          target.weekday == DateTime.wednesday;
      if (isMatchingWeekday) {
        if (d == null) return true;
        final scheduledDay = TodayHorizonState.normalize(d);
        if (!scheduledDay.isAfter(target)) return true;
      }
    }

    if (d == null) return false;
    final scheduledDay = TodayHorizonState.normalize(d);
    if (scheduledDay == target) return true;

    // On Today, keep uncompleted overdue tasks visible until completed or moved.
    if (target == baseToday && !t.isCompleted && scheduledDay.isBefore(baseToday)) {
      return true;
    }
    return false;
  }).toList();
}

@immutable
class DayStripSlot {
  final DateTime date;
  final int dayOffset;
  final int remainingCount;
  final bool hasUrgent;

  const DayStripSlot({
    required this.date,
    required this.dayOffset,
    required this.remainingCount,
    required this.hasUrgent,
  });
}

@immutable
class DayStripSummary {
  final List<DayStripSlot> slots;
  final int upcomingRemainingCount;

  const DayStripSummary({
    required this.slots,
    required this.upcomingRemainingCount,
  });
}

final dayStripSummaryProvider = Provider<DayStripSummary>((ref) {
  final today = TodayHorizonState.normalize(ref.watch(currentDayProvider));
  final allTasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];

  final slots = List.generate(7, (offset) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final List<TaskWithDetails> relevant;
    if (offset == 0) {
      relevant = tasksForCalendarDay(allTasks, day, today)
          .where((e) => !e.task.isCompleted)
          .toList();
    } else {
      relevant = allTasks.where((e) {
        final d = e.task.scheduledDate;
        if (d == null || e.task.isCompleted) return false;
        return TodayHorizonState.normalize(d) == day;
      }).toList();
    }
    return DayStripSlot(
      date: day,
      dayOffset: offset,
      remainingCount: relevant.length,
      hasUrgent: relevant.any((e) => e.task.priority == TaskPriority.urgent),
    );
  });

  final upcomingRemaining = allTasks.where((e) {
    final d = e.task.scheduledDate;
    if (d == null || e.task.isCompleted) return false;
    return TodayHorizonState.normalize(d).isAfter(today);
  }).length;

  return DayStripSummary(
    slots: slots,
    upcomingRemainingCount: upcomingRemaining,
  );
});

bool _matchesTodayFilter(TaskWithDetails item, TodayFilterState filter) {
  final t = item.task;
  final q = filter.searchQuery.toLowerCase();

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
}

final horizonRawTasksProvider = Provider<AsyncValue<List<TaskWithDetails>>>((ref) {
  final today = TodayHorizonState.normalize(ref.watch(currentDayProvider));
  final horizon = ref.watch(todayHorizonProvider);
  final allAsync = ref.watch(allActiveTasksProvider);

  return allAsync.whenData((items) {
    if (horizon.isUpcoming) {
      final upcoming = items.where((item) {
        final d = item.task.scheduledDate;
        if (d == null) return false;
        return TodayHorizonState.normalize(d).isAfter(today);
      }).toList();
      upcoming.sort((a, b) {
        final da = TodayHorizonState.normalize(a.task.scheduledDate!);
        final db = TodayHorizonState.normalize(b.task.scheduledDate!);
        final dateCmp = da.compareTo(db);
        if (dateCmp != 0) return dateCmp;
        final doneCmp =
            (a.task.isCompleted ? 1 : 0).compareTo(b.task.isCompleted ? 1 : 0);
        if (doneCmp != 0) return doneCmp;
        final minA = a.task.startMinuteOfDay ?? 24 * 60;
        final minB = b.task.startMinuteOfDay ?? 24 * 60;
        final minCmp = minA.compareTo(minB);
        if (minCmp != 0) return minCmp;
        return b.task.priority.index.compareTo(a.task.priority.index);
      });
      return upcoming;
    }

    return tasksForCalendarDay(items, horizon.selectedDate, today);
  });
});

final horizonOverviewProvider = Provider<TodayOverviewSummary>((ref) {
  final tasks = ref.watch(horizonRawTasksProvider).valueOrNull ?? const [];
  final habits = ref.watch(habitsWithLogsProvider).valueOrNull ?? const [];
  final today = ref.watch(currentDayProvider);
  final horizon = ref.watch(todayHorizonProvider);

  final total = tasks.length;
  final done = tasks.where((t) => t.task.isCompleted).length;
  final minutes = tasks.fold<int>(0, (sum, t) => sum + t.task.durationMinutes);
  final maxStreak = habits.fold<int>(0, (best, h) {
    final s = h.currentStreak(referenceDay: today);
    return s > best ? s : best;
  });
  final distinctDays = horizon.isUpcoming
      ? {
          for (final t in tasks)
            if (t.task.scheduledDate != null)
              TodayHorizonState.normalize(t.task.scheduledDate!),
        }.length
      : (total > 0 ? 1 : 0);

  return TodayOverviewSummary(
    totalCount: total,
    completedCount: done,
    progress: total == 0 ? 0.0 : done / total,
    totalPlannedMinutes: minutes,
    activeStreakDays: maxStreak,
    upcomingDayCount: distinctDays,
  );
});

final horizonTopThreePrioritiesProvider = Provider<List<TaskWithDetails>>((ref) {
  final tasks = ref.watch(horizonRawTasksProvider).valueOrNull ?? const [];
  return tasks
      .where(
        (e) =>
            !e.task.isCompleted &&
            (e.task.isPinnedTop3 || e.task.priority == TaskPriority.urgent),
      )
      .take(3)
      .toList();
});

final todayOverviewProvider = Provider<TodayOverviewSummary>((ref) {
  final tasks = ref.watch(todayTasksProvider).valueOrNull ?? const [];
  final habits = ref.watch(habitsWithLogsProvider).valueOrNull ?? const [];
  final today = ref.watch(currentDayProvider);

  final total = tasks.length;
  final done = tasks.where((t) => t.task.isCompleted).length;
  final minutes = tasks.fold<int>(0, (sum, t) => sum + t.task.durationMinutes);
  final maxStreak = habits.fold<int>(0, (best, h) {
    final s = h.currentStreak(referenceDay: today);
    return s > best ? s : best;
  });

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
  int get totalCount => morning.length + afternoon.length + evening.length;
}

GroupedTodayTasks _groupTasksByTimeOfDay(List<TaskWithDetails> filtered) {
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

  int sortMinute(TaskWithDetails item) {
    return item.task.startMinuteOfDay ??
        (item.task.alarmTime != null
            ? item.task.alarmTime!.hour * 60 + item.task.alarmTime!.minute
            : 24 * 60);
  }

  int compareChrono(TaskWithDetails a, TaskWithDetails b) {
    final minCmp = sortMinute(a).compareTo(sortMinute(b));
    if (minCmp != 0) return minCmp;
    final doneCmp =
        (a.task.isCompleted ? 1 : 0).compareTo(b.task.isCompleted ? 1 : 0);
    if (doneCmp != 0) return doneCmp;
    return b.task.priority.index.compareTo(a.task.priority.index);
  }

  morning.sort(compareChrono);
  afternoon.sort(compareChrono);
  evening.sort(compareChrono);

  return GroupedTodayTasks(
    morning: morning,
    afternoon: afternoon,
    evening: evening,
  );
}

final groupedTodayTasksProvider = Provider<AsyncValue<GroupedTodayTasks>>((ref) {
  final filter = ref.watch(todayFilterProvider);
  final todayAsync = ref.watch(todayTasksProvider);

  return todayAsync.whenData((items) {
    final filtered =
        items.where((item) => _matchesTodayFilter(item, filter)).toList();
    return _groupTasksByTimeOfDay(filtered);
  });
});

final groupedHorizonTasksProvider = Provider<AsyncValue<GroupedTodayTasks>>((ref) {
  final filter = ref.watch(todayFilterProvider);
  final horizonAsync = ref.watch(horizonRawTasksProvider);

  return horizonAsync.whenData((items) {
    final filtered =
        items.where((item) => _matchesTodayFilter(item, filter)).toList();
    return _groupTasksByTimeOfDay(filtered);
  });
});

@immutable
class UpcomingDaySection {
  final DateTime date;
  final List<TaskWithDetails> tasks;

  const UpcomingDaySection({
    required this.date,
    required this.tasks,
  });
}

final upcomingDaySectionsProvider =
    Provider<AsyncValue<List<UpcomingDaySection>>>((ref) {
  final filter = ref.watch(todayFilterProvider);
  final horizonAsync = ref.watch(horizonRawTasksProvider);

  return horizonAsync.whenData((items) {
    final filtered =
        items.where((item) => _matchesTodayFilter(item, filter)).toList();
    final map = <DateTime, List<TaskWithDetails>>{};
    for (final item in filtered) {
      final d = item.task.scheduledDate;
      if (d == null) continue;
      final key = TodayHorizonState.normalize(d);
      map.putIfAbsent(key, () => []).add(item);
    }
    final sortedDays = map.keys.toList()..sort();
    return [
      for (final day in sortedDays)
        UpcomingDaySection(date: day, tasks: map[day]!),
    ];
  });
});

final horizonFilteredMatchCountProvider = Provider<int>((ref) {
  final horizon = ref.watch(todayHorizonProvider);
  if (horizon.isUpcoming) {
    final sections = ref.watch(upcomingDaySectionsProvider).valueOrNull ?? const [];
    return sections.fold<int>(0, (sum, s) => sum + s.tasks.length);
  }
  return ref.watch(groupedHorizonTasksProvider).valueOrNull?.totalCount ?? 0;
});
