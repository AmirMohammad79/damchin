import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'damchin_database.dart';

abstract final class DamchinSeedData {
  static const _kSeedDoneKey = 'damchin_initial_seed_v1_done';

  static Future<void> seedIfFirstLaunch({
    required DamchinDatabase db,
    required SharedPreferences prefs,
    bool isPersian = true,
  }) async {
    if (prefs.getBool(_kSeedDoneKey) == true) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final seedTasks = [
      TasksCompanion.insert(
        id: 'task_arch',
        title: isPersian
            ? 'مرور اهداف و برنامه هفته'
            : 'Review weekly goals & plan',
        note: Value(isPersian
            ? 'مرتب‌سازی اولویت‌های کاری و مشخص کردن کارهای مهم امروز.'
            : 'Organize top priorities and outline today’s key tasks.'),
        spaceId: 'space_work',
        priority: const Value(TaskPriority.urgent),
        isPinnedTop3: const Value(true),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(11 * 60),
        durationMinutes: const Value(45),
        alarmTime: Value(DateTime(today.year, today.month, today.day, 10, 30)),
        linkedToPomodoro: const Value(true),
      ),
      TasksCompanion.insert(
        id: 'task_sqlite',
        title: isPersian
            ? 'چک کردن ایمیل‌ها و پیام‌ها'
            : 'Check emails and messages',
        spaceId: 'space_work',
        priority: const Value(TaskPriority.medium),
        isCompleted: const Value(true),
        completedAt:
            Value(DateTime(today.year, today.month, today.day, 9, 15)),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(9 * 60),
        durationMinutes: const Value(45),
      ),
      TasksCompanion.insert(
        id: 'task_walk',
        title: isPersian
            ? 'پیاده‌روی ۳۰ دقیقه‌ای عصر'
            : '30-minute evening walk',
        spaceId: 'space_health',
        priority: const Value(TaskPriority.medium),
        isPinnedTop3: const Value(true),
        isRoutine: const Value(true),
        repeatRule: const Value('daily'),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(18 * 60),
        durationMinutes: const Value(30),
        alarmTime: Value(DateTime(today.year, today.month, today.day, 18, 0)),
      ),
      TasksCompanion.insert(
        id: 'task_backup',
        title: isPersian
            ? 'پرداخت قبوض و امور مالی'
            : 'Pay bills & review budget',
        note: Value(isPersian
            ? 'بررسی مخارج این ماه و ثبت هزینه‌های اصلی.'
            : 'Review monthly expenses and settle upcoming bills.'),
        spaceId: 'space_work',
        priority: const Value(TaskPriority.urgent),
        isPinnedTop3: const Value(true),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(14 * 60),
        durationMinutes: const Value(30),
        alarmTime: Value(DateTime(today.year, today.month, today.day, 14, 30)),
        repeatRule: const Value('sat_mon_wed'),
      ),
      TasksCompanion.insert(
        id: 'task_unscheduled_1',
        title: isPersian
            ? 'مرتب‌سازی یادداشت‌های مطالعه'
            : 'Organize study notes',
        spaceId: 'space_study',
        priority: const Value(TaskPriority.low),
        durationMinutes: const Value(30),
      ),
      TasksCompanion.insert(
        id: 'task_unscheduled_2',
        title: isPersian
            ? 'خرید اقلام مورد نیاز خانه'
            : 'Pick up household groceries',
        spaceId: 'space_inbox',
        priority: const Value(TaskPriority.medium),
        durationMinutes: const Value(20),
      ),
    ];

    final seedSubtasks = [
      SubtasksCompanion.insert(
        id: 'sub_arch_1',
        taskId: 'task_arch',
        title: isPersian ? 'مشخص کردن ۳ اولویت اصلی' : 'Pick top 3 priorities',
        isCompleted: const Value(true),
        sortOrder: const Value(0),
      ),
      SubtasksCompanion.insert(
        id: 'sub_arch_2',
        taskId: 'task_arch',
        title: isPersian ? 'تنظیم زمان استراحت' : 'Schedule short breaks',
        isCompleted: const Value(true),
        sortOrder: const Value(1),
      ),
      SubtasksCompanion.insert(
        id: 'sub_arch_3',
        taskId: 'task_arch',
        title: isPersian ? 'تنظیم یادآور جلسه عصر' : 'Set evening reminder',
        isCompleted: const Value(false),
        sortOrder: const Value(2),
      ),
      SubtasksCompanion.insert(
        id: 'sub_arch_4',
        taskId: 'task_arch',
        title: isPersian ? 'جمع‌بندی کارهای باقیمانده' : 'Wrap up pending items',
        isCompleted: const Value(false),
        sortOrder: const Value(3),
      ),
      SubtasksCompanion.insert(
        id: 'sub_backup_1',
        taskId: 'task_backup',
        title: isPersian
            ? 'بررسی قبوض آب و برق'
            : 'Check utility bills',
        isCompleted: const Value(true),
        sortOrder: const Value(0),
      ),
      SubtasksCompanion.insert(
        id: 'sub_backup_2',
        taskId: 'task_backup',
        title: isPersian
            ? 'ثبت بودجه هفته آینده'
            : 'Plan next week budget',
        isCompleted: const Value(false),
        sortOrder: const Value(1),
      ),
    ];

    final seedHabits = [
      HabitsCompanion.insert(
        id: 'habit_water',
        title: isPersian
            ? 'نوشیدن آب و کشش صبحگاهی'
            : 'Morning water & stretch',
        streakDays: const Value(5),
      ),
      HabitsCompanion.insert(
        id: 'habit_read',
        title: isPersian
            ? '۲۰ صفحه کتاب‌خوانی'
            : 'Read 20 pages',
        streakDays: const Value(4),
      ),
    ];

    final seedHabitLogs = <HabitLogsCompanion>[];
    for (int d = 0; d < 5; d++) {
      final date = today.subtract(Duration(days: d));
      final key = DamchinDatabase.toDateKey(date);
      seedHabitLogs.add(
        HabitLogsCompanion.insert(
          id: 'habit_water_$key',
          habitId: 'habit_water',
          dateKey: key,
        ),
      );
      if (d > 0) {
        seedHabitLogs.add(
          HabitLogsCompanion.insert(
            id: 'habit_read_$key',
            habitId: 'habit_read',
            dateKey: key,
          ),
        );
      }
    }

    final seedSessions = [
      FocusSessionsCompanion.insert(
        id: 'focus_1',
        taskId: const Value('task_arch'),
        spaceId: const Value('space_work'),
        durationMinutes: 50,
        completedAt: Value(today.subtract(const Duration(days: 2))),
      ),
      FocusSessionsCompanion.insert(
        id: 'focus_2',
        taskId: const Value('task_backup'),
        spaceId: const Value('space_work'),
        durationMinutes: 25,
        completedAt: Value(today.subtract(const Duration(days: 1))),
      ),
      FocusSessionsCompanion.insert(
        id: 'focus_3',
        spaceId: const Value('space_study'),
        durationMinutes: 50,
        completedAt: Value(today),
      ),
    ];

    await db.transaction(() async {
      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.tasks, seedTasks);
        b.insertAllOnConflictUpdate(db.subtasks, seedSubtasks);
        b.insertAllOnConflictUpdate(db.habits, seedHabits);
        b.insertAllOnConflictUpdate(db.habitLogs, seedHabitLogs);
        b.insertAllOnConflictUpdate(db.focusSessions, seedSessions);
      });
    });

    await prefs.setBool(_kSeedDoneKey, true);
  }
}
