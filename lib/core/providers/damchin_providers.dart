import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/damchin_database.dart';
import '../services/biometric_auth_service.dart';
import '../services/focus_audio_service.dart';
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
  final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 6));
  final startOfDay =
      DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day);
  return ref.watch(damchinDatabaseProvider).watchFocusSessionsSince(startOfDay);
});

class LocalVaultStats {
  final double weeklyCompletionRate;
  final int totalFocusMinutes;
  final List<int> dailyCompletedCounts;
  final int peakDayIndex;
  final Map<String, int> minutesBySpaceId;

  const LocalVaultStats({
    required this.weeklyCompletionRate,
    required this.totalFocusMinutes,
    required this.dailyCompletedCounts,
    required this.peakDayIndex,
    required this.minutesBySpaceId,
  });
}

final localVaultStatsProvider = Provider<LocalVaultStats>((ref) {
  final tasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
  final sessions = ref.watch(weeklyFocusSessionsProvider).valueOrNull ?? const [];

  final totalCount = tasks.length;
  final doneCount = tasks.where((t) => t.task.isCompleted).length;
  final completionRate = totalCount == 0 ? 0.0 : doneCount / totalCount;

  final totalFocus = sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
  final dailyCounts = List<int>.filled(7, 0);
  final bySpace = <String, int>{};

  for (final item in tasks) {
    if (item.task.isCompleted && item.task.completedAt != null) {
      final wd = item.task.completedAt!.weekday;
      final faIndex = (wd + 1) % 7;
      dailyCounts[faIndex] += 1;
    }
    bySpace.update(
      item.space.id,
      (v) => v + item.task.durationMinutes,
      ifAbsent: () => item.task.durationMinutes,
    );
  }

  for (final s in sessions) {
    if (s.spaceId != null) {
      bySpace.update(
        s.spaceId!,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );
    }
  }

  int peakIdx = 0;
  for (int i = 1; i < dailyCounts.length; i++) {
    if (dailyCounts[i] > dailyCounts[peakIdx]) peakIdx = i;
  }

  return LocalVaultStats(
    weeklyCompletionRate: completionRate,
    totalFocusMinutes: totalFocus,
    dailyCompletedCounts: dailyCounts,
    peakDayIndex: peakIdx,
    minutesBySpaceId: bySpace,
  );
});

final databaseSizeBytesProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(allActiveTasksProvider);
  return ref.watch(damchinDatabaseProvider).getDatabaseSizeBytes();
});
