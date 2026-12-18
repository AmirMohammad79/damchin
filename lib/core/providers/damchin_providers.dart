import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/damchin_database.dart';
import '../services/biometric_auth_service.dart';
import '../services/focus_audio_service.dart';
import '../services/history_pdf_service.dart';
import '../services/local_alarm_service.dart';
import '../services/local_backup_service.dart';

final damchinDatabaseProvider = Provider<DamchinDatabase>((ref) {
  final db = DamchinDatabase();
  ref.onDispose(db.close);
  return db;
});

final localAlarmServiceProvider = Provider<LocalAlarmService>((ref) {
  return LocalAlarmService();
});

final biometricAuthServiceProvider = Provider<BiometricAuthService>((ref) {
  return BiometricAuthService();
});

final focusAudioServiceProvider = Provider<FocusAudioService>((ref) {
  final service = FocusAudioService();
  ref.onDispose(service.dispose);
  return service;
});

final localBackupServiceProvider = Provider<LocalBackupService>((ref) {
  return LocalBackupService(ref.watch(damchinDatabaseProvider));
});

final historyPdfServiceProvider = Provider<HistoryPdfService>((ref) {
  return HistoryPdfService(ref.watch(damchinDatabaseProvider));
});

final allActiveTasksProvider = StreamProvider<List<TaskWithDetails>>((ref) {
  return ref.watch(damchinDatabaseProvider).watchAllActiveTasks();
});

final currentDayProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final todayTasksProvider = Provider<AsyncValue<List<TaskWithDetails>>>((ref) {
  final today = ref.watch(currentDayProvider);
  return ref.watch(allActiveTasksProvider).whenData((items) {
    return items.where((item) {
      final t = item.task;
      final d = t.scheduledDate;

      if (t.repeatRule == 'daily') {
        if (d == null) return true;
        final scheduledDay = DateTime(d.year, d.month, d.day);
        return !scheduledDay.isAfter(today);
      }

      if (t.repeatRule == 'sat_mon_wed') {
        final isMatchingWeekday = today.weekday == DateTime.saturday ||
            today.weekday == DateTime.monday ||
            today.weekday == DateTime.wednesday;
        if (isMatchingWeekday) {
          if (d == null) return true;
          final scheduledDay = DateTime(d.year, d.month, d.day);
          if (!scheduledDay.isAfter(today)) return true;
        }
      }

      if (d == null) return false;
      final scheduledDay = DateTime(d.year, d.month, d.day);
      if (scheduledDay == today) return true;

      // Keep uncompleted overdue tasks visible on Today until completed or rescheduled.
      return !t.isCompleted && scheduledDay.isBefore(today);
    }).toList();
  });
});

final topThreePrioritiesProvider = Provider<List<TaskWithDetails>>((ref) {
  final today = ref.watch(todayTasksProvider).valueOrNull ?? const [];
  return today
      .where(
        (e) =>
            !e.task.isCompleted &&
            (e.task.isPinnedTop3 || e.task.priority == TaskPriority.urgent),
      )
      .take(3)
      .toList();
});

final spacesWithCountsProvider = StreamProvider<List<SpaceWithCount>>((ref) {
  return ref.watch(damchinDatabaseProvider).watchSpacesWithCounts();
});

final habitsWithLogsProvider = StreamProvider<List<HabitWithLogs>>((ref) {
  return ref.watch(damchinDatabaseProvider).watchHabitsWithLogs();
});

final weeklyFocusSessionsProvider = StreamProvider<List<FocusSession>>((ref) {
  final today = ref.watch(currentDayProvider);
  final sevenDaysAgo = DateTime(today.year, today.month, today.day)
      .subtract(const Duration(days: 6));
  return ref
      .watch(damchinDatabaseProvider)
      .watchFocusSessionsSince(sevenDaysAgo);
});

final allFocusSessionsProvider = StreamProvider<List<FocusSession>>((ref) {
  return ref.watch(damchinDatabaseProvider).watchAllFocusSessions();
});

class DailyActivityPoint {
  final DateTime date;
  final int completedTasks;
  final int completedHabits;
  final int focusMinutes;

  const DailyActivityPoint({
    required this.date,
    required this.completedTasks,
    required this.completedHabits,
    required this.focusMinutes,
  });

  int get totalActions => completedTasks + completedHabits;
}

class LocalVaultStats {
  final double weeklyCompletionRate;
  final int completedTasksCount;
  final int totalTasksCount;
  final double habitConsistencyRate;
  final int totalHabitCheckins7d;
  final int bestHabitStreak;
  final int totalFocusMinutes;
  final List<DailyActivityPoint> last7Days;
  final int peakDayIndex;
  final Map<String, int> minutesBySpaceId;
  final Map<String, int> completedCountBySpaceId;
  final Map<String, int> totalCountBySpaceId;
  final List<TaskWithDetails> recentCompletedTasks;
  final List<TaskWithDetails> last7DaysCompletedTasks;
  final List<TaskWithDetails> allCompletedTasks;
  final int morningCompletedCount;
  final int afternoonCompletedCount;
  final int eveningCompletedCount;

  const LocalVaultStats({
    required this.weeklyCompletionRate,
    required this.completedTasksCount,
    required this.totalTasksCount,
    required this.habitConsistencyRate,
    required this.totalHabitCheckins7d,
    required this.bestHabitStreak,
    required this.totalFocusMinutes,
    required this.last7Days,
    required this.peakDayIndex,
    required this.minutesBySpaceId,
    required this.completedCountBySpaceId,
    required this.totalCountBySpaceId,
    required this.recentCompletedTasks,
    required this.last7DaysCompletedTasks,
    required this.allCompletedTasks,
    required this.morningCompletedCount,
    required this.afternoonCompletedCount,
    required this.eveningCompletedCount,
  });

  List<int> get dailyCompletedCounts =>
      last7Days.map((d) => d.completedTasks).toList(growable: false);
}

final localVaultStatsProvider = Provider<LocalVaultStats>((ref) {
  final tasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
  final habits = ref.watch(habitsWithLogsProvider).valueOrNull ?? const [];
  final sessions = ref.watch(allFocusSessionsProvider).valueOrNull ??
      ref.watch(weeklyFocusSessionsProvider).valueOrNull ??
      const [];
  final today = ref.watch(currentDayProvider);
  final sevenDaysStart = DateTime(today.year, today.month, today.day)
      .subtract(const Duration(days: 6));

  final totalCount = tasks.length;
  final doneCount = tasks.where((t) => t.task.isCompleted).length;
  final completionRate = totalCount == 0 ? 0.0 : doneCount / totalCount;
  final totalFocus = sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);

  final bySpaceMinutes = <String, int>{};
  final bySpaceCompleted = <String, int>{};
  final bySpaceTotal = <String, int>{};
  final tasksByDayKey = <String, int>{};
  final focusByDayKey = <String, int>{};
  final completedTasks = <TaskWithDetails>[];
  final last7DaysCompleted = <TaskWithDetails>[];
  int morningCompleted = 0;
  int afternoonCompleted = 0;
  int eveningCompleted = 0;

  for (final item in tasks) {
    final t = item.task;
    bySpaceTotal.update(item.space.id, (v) => v + 1, ifAbsent: () => 1);
    bySpaceMinutes.update(
      item.space.id,
      (v) => v + t.durationMinutes,
      ifAbsent: () => t.durationMinutes,
    );

    if (t.isCompleted) {
      completedTasks.add(item);
      bySpaceCompleted.update(item.space.id, (v) => v + 1, ifAbsent: () => 1);
      final doneDate = t.completedAt ?? t.scheduledDate ?? t.createdAt;
      final doneDay = DateTime(doneDate.year, doneDate.month, doneDate.day);
      final key = DamchinDatabase.toDateKey(doneDate);
      tasksByDayKey.update(key, (v) => v + 1, ifAbsent: () => 1);
      if (!doneDay.isBefore(sevenDaysStart)) {
        last7DaysCompleted.add(item);
      }

      final minuteOfDay = t.completedAt != null
          ? (t.completedAt!.hour * 60 + t.completedAt!.minute)
          : (t.startMinuteOfDay ?? 9 * 60);
      if (minuteOfDay < 12 * 60) {
        morningCompleted++;
      } else if (minuteOfDay < 17 * 60) {
        afternoonCompleted++;
      } else {
        eveningCompleted++;
      }
    }
  }

  for (final s in sessions) {
    final sessionDay =
        DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day);
    if (!sessionDay.isBefore(sevenDaysStart)) {
      final sKey = DamchinDatabase.toDateKey(s.completedAt);
      focusByDayKey.update(
        sKey,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );
    }
    if (s.spaceId != null) {
      bySpaceMinutes.update(
        s.spaceId!,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );
    }
  }

  int sortCompletedDesc(TaskWithDetails a, TaskWithDetails b) {
    final aTime = a.task.completedAt ?? a.task.scheduledDate ?? a.task.createdAt;
    final bTime = b.task.completedAt ?? b.task.scheduledDate ?? b.task.createdAt;
    return bTime.compareTo(aTime);
  }

  completedTasks.sort(sortCompletedDesc);
  last7DaysCompleted.sort(sortCompletedDesc);

  int bestStreak = 0;
  for (final h in habits) {
    final streak = h.currentStreak(referenceDay: today);
    if (streak > bestStreak) {
      bestStreak = streak;
    }
  }

  final points = <DailyActivityPoint>[];
  int totalHabitCheckins = 0;
  for (int offset = 6; offset >= 0; offset--) {
    final day = today.subtract(Duration(days: offset));
    final key = DamchinDatabase.toDateKey(day);
    int habitCount = 0;
    for (final h in habits) {
      if (h.completedDateKeys.contains(key)) {
        habitCount++;
      }
    }
    totalHabitCheckins += habitCount;
    points.add(
      DailyActivityPoint(
        date: day,
        completedTasks: tasksByDayKey[key] ?? 0,
        completedHabits: habitCount,
        focusMinutes: focusByDayKey[key] ?? 0,
      ),
    );
  }

  final possibleHabitCheckins = habits.length * 7;
  final habitConsistency = possibleHabitCheckins == 0
      ? 0.0
      : (totalHabitCheckins / possibleHabitCheckins).clamp(0.0, 1.0);

  int peakIdx = 6;
  for (int i = 0; i < points.length; i++) {
    if (points[i].totalActions > points[peakIdx].totalActions) {
      peakIdx = i;
    }
  }

  return LocalVaultStats(
    weeklyCompletionRate: completionRate,
    completedTasksCount: doneCount,
    totalTasksCount: totalCount,
    habitConsistencyRate: habitConsistency,
    totalHabitCheckins7d: totalHabitCheckins,
    bestHabitStreak: bestStreak,
    totalFocusMinutes: totalFocus,
    last7Days: points,
    peakDayIndex: peakIdx,
    minutesBySpaceId: bySpaceMinutes,
    completedCountBySpaceId: bySpaceCompleted,
    totalCountBySpaceId: bySpaceTotal,
    recentCompletedTasks: completedTasks.take(15).toList(growable: false),
    last7DaysCompletedTasks: List.unmodifiable(last7DaysCompleted),
    allCompletedTasks: List.unmodifiable(completedTasks),
    morningCompletedCount: morningCompleted,
    afternoonCompletedCount: afternoonCompleted,
    eveningCompletedCount: eveningCompleted,
  );
});

final databaseSizeBytesProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(allActiveTasksProvider);
  return ref.watch(damchinDatabaseProvider).getDatabaseSizeBytes();
});
