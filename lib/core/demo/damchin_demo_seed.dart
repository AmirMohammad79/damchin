import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../database/damchin_database.dart';

/// Isolated showcase dataset generator used ONLY by `lib/main_demo.dart` for
/// clean, deterministic screenshots and QA previews. Never imported by `main.dart`.
abstract final class DamchinDemoSeed {
  static const demoUiTaskId = 'demo_today_ui';
  static const demoBookTaskId = 'demo_today_book';
  static const demoLangTaskId = 'demo_today_lang';

  static Future<void> seedShowcaseState({
    required DamchinDatabase db,
    required SharedPreferences prefs,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await prefs.setBool('damchin_has_seen_onboarding', true);
    await prefs.setBool('damchin_startup_permissions_prompted', true);
    await prefs.setBool('damchin_has_seen_app_tour', true);
    await prefs.setString('damchin_locale', 'fa');
    await prefs.setInt('damchin_theme_mode', 1); // ThemeMode.light
    await prefs.setBool('damchin_alarms_enabled', true);
    await prefs.setBool('damchin_app_lock', false);
    await prefs.setString(
      'damchin_last_backup_iso',
      today.subtract(const Duration(days: 1)).add(const Duration(hours: 20)).toIso8601String(),
    );

    await db.transaction(() async {
      await db.delete(db.habitLogs).go();
      await db.delete(db.habits).go();
      await db.delete(db.focusSessions).go();
      await db.delete(db.subtasks).go();
      await db.delete(db.tasks).go();

      Future<void> addTask({
        required String id,
        required String title,
        required String spaceId,
        DateTime? scheduledDay,
        int? startMinute,
        int duration = 30,
        DateTime? alarmTime,
        TaskPriority priority = TaskPriority.medium,
        bool isPinnedTop3 = false,
        bool isRoutine = false,
        String repeatRule = 'none',
        bool isCompleted = false,
        DateTime? completedAt,
        String note = '',
        bool linkedToPomodoro = false,
        List<({String title, bool done})> subtasks = const [],
      }) async {
        await db.into(db.tasks).insert(
              TasksCompanion.insert(
                id: id,
                title: title,
                note: drift.Value(note),
                spaceId: spaceId,
                priority: drift.Value(priority),
                isPinnedTop3: drift.Value(isPinnedTop3),
                isRoutine: drift.Value(isRoutine),
                isCompleted: drift.Value(isCompleted),
                completedAt: drift.Value(completedAt),
                scheduledDate: drift.Value(scheduledDay),
                startMinuteOfDay: drift.Value(startMinute),
                durationMinutes: drift.Value(duration),
                alarmTime: drift.Value(alarmTime),
                snoozeMinutes: const drift.Value(10),
                repeatRule: drift.Value(repeatRule),
                linkedToPomodoro: drift.Value(linkedToPomodoro),
              ),
            );
        for (var i = 0; i < subtasks.length; i++) {
          final sub = subtasks[i];
          await db.into(db.subtasks).insert(
                SubtasksCompanion.insert(
                  id: '${id}_sub_$i',
                  taskId: id,
                  title: sub.title,
                  isCompleted: drift.Value(sub.done),
                  sortOrder: drift.Value(i),
                ),
              );
        }
      }

      DateTime atTime(DateTime day, int hour, int minute) =>
          DateTime(day.year, day.month, day.day, hour, minute);

      // --- CURRENT DAY (Reference time ~ 17:30) ---
      await addTask(
        id: 'demo_today_workout',
        title: 'ورزش صبحگاهی',
        spaceId: 'space_health',
        scheduledDay: today,
        startMinute: 7 * 60 + 30,
        duration: 30,
        alarmTime: atTime(today, 7, 15),
        isRoutine: true,
        repeatRule: 'daily',
        isCompleted: true,
        completedAt: atTime(today, 8, 2),
      );
      await addTask(
        id: 'demo_today_emails',
        title: 'پاسخ به ایمیل‌ها',
        spaceId: 'space_work',
        scheduledDay: today,
        startMinute: 9 * 60,
        duration: 30,
        alarmTime: atTime(today, 8, 50),
        isCompleted: true,
        completedAt: atTime(today, 9, 32),
      );
      await addTask(
        id: 'demo_today_report',
        title: 'آماده‌سازی گزارش پروژه',
        spaceId: 'space_work',
        scheduledDay: today,
        startMinute: 10 * 60,
        duration: 60,
        alarmTime: atTime(today, 9, 45),
        priority: TaskPriority.high,
        isCompleted: true,
        completedAt: atTime(today, 11, 5),
        subtasks: const [
          (title: 'جمع‌آوری آمار عملکرد تیم', done: true),
          (title: 'جمع‌بندی و ارسال فایل نهایی', done: true),
        ],
      );
      await addTask(
        id: demoBookTaskId,
        title: 'مطالعه کتاب',
        spaceId: 'space_study',
        scheduledDay: today,
        startMinute: 13 * 60,
        duration: 45,
        alarmTime: atTime(today, 12, 45),
        isCompleted: true,
        completedAt: atTime(today, 13, 48),
      );
      await addTask(
        id: 'demo_today_shopping',
        title: 'خرید وسایل خانه',
        spaceId: 'space_personal',
        scheduledDay: today,
        startMinute: 15 * 60,
        duration: 30,
        alarmTime: atTime(today, 14, 45),
        isCompleted: true,
        completedAt: atTime(today, 15, 34),
      );
      await addTask(
        id: demoUiTaskId,
        title: 'طراحی رابط کاربری',
        spaceId: 'space_work',
        scheduledDay: today,
        startMinute: 17 * 60,
        duration: 60,
        alarmTime: atTime(today, 16, 45),
        priority: TaskPriority.urgent,
        isPinnedTop3: true,
        linkedToPomodoro: true,
        note: 'هماهنگی کارت‌های داشبورد و بهبود خوانایی صفحه آمار با تم دوگانه',
        subtasks: const [
          (title: 'تنظیم رنگ‌ها و گرادینت هدر', done: true),
          (title: 'چیدمان کارت‌های اولویت و نمودار', done: true),
          (title: 'بازبینی نهایی فاصله‌ها و خروجی', done: false),
        ],
      );
      await addTask(
        id: demoLangTaskId,
        title: 'تمرین زبان انگلیسی',
        spaceId: 'space_study',
        scheduledDay: today,
        startMinute: 19 * 60,
        duration: 30,
        alarmTime: atTime(today, 18, 50),
        priority: TaskPriority.high,
        isPinnedTop3: true,
        note: 'مرور ۱۵ واژه جدید و شنیدن یک پادکست ۱۰ دقیقه‌ای',
        subtasks: const [
          (title: 'گوش دادن به فایل صوتی درس', done: true),
          (title: 'مرور لغات و جمله‌سازی', done: false),
        ],
      );
      await addTask(
        id: 'demo_today_plan',
        title: 'برنامه‌ریزی فردا',
        spaceId: 'space_personal',
        scheduledDay: today,
        startMinute: 21 * 60,
        duration: 15,
        alarmTime: atTime(today, 20, 45),
        priority: TaskPriority.high,
        isPinnedTop3: true,
      );

      // --- UPCOMING & UNSCHEDULED / INBOX ---
      final tomorrow = today.add(const Duration(days: 1));
      final dayPlus2 = today.add(const Duration(days: 2));
      final dayPlus3 = today.add(const Duration(days: 3));

      await addTask(
        id: 'demo_up_1',
        title: 'جلسه بررسی اسپرینت',
        spaceId: 'space_work',
        scheduledDay: tomorrow,
        startMinute: 10 * 60,
        duration: 45,
        alarmTime: atTime(tomorrow, 9, 45),
        priority: TaskPriority.high,
      );
      await addTask(
        id: 'demo_up_2',
        title: 'خلاصه‌نویسی فصل چهارم کتاب',
        spaceId: 'space_study',
        scheduledDay: tomorrow,
        startMinute: 16 * 60,
        duration: 45,
        alarmTime: atTime(tomorrow, 15, 50),
      );
      await addTask(
        id: 'demo_up_3',
        title: 'پیاده‌روی عصرگاهی در پارک',
        spaceId: 'space_health',
        scheduledDay: dayPlus2,
        startMinute: 17 * 60 + 30,
        duration: 40,
      );
      await addTask(
        id: 'demo_up_4',
        title: 'پرداخت قبوض و مرور بودجه',
        spaceId: 'space_personal',
        scheduledDay: dayPlus3,
        startMinute: 11 * 60,
        duration: 20,
      );

      await addTask(
        id: 'demo_inbox_1',
        title: 'بررسی فهرست کتاب‌های ماه آینده',
        spaceId: 'space_inbox',
        duration: 25,
      );
      await addTask(
        id: 'demo_inbox_2',
        title: 'مرتب‌سازی یادداشت‌های کاری',
        spaceId: 'space_inbox',
        duration: 30,
      );
      await addTask(
        id: 'demo_unsched_1',
        title: 'تماس با کارگاه چاپ',
        spaceId: 'space_work',
        scheduledDay: tomorrow,
        duration: 15,
      );

      // --- PAST 14 DAYS HISTORICAL TASKS (VARIED REALISTIC PRODUCTIVITY) ---
      const pastBlueprint = <int, List<(String title, String space, int hour, int dur, bool done)>>{
        1: [
          ('پیاده‌سازی بخش تنظیمات', 'space_work', 9, 60, true),
          ('مرور نکات گرامر انگلیسی', 'space_study', 14, 35, true),
          ('تمرین کششی و اصلاح فرم بدن', 'space_health', 18, 30, true),
          ('مرتب‌سازی فایل‌های پروژه', 'space_personal', 20, 25, true),
        ],
        2: [
          ('جلسه هم‌فکری محصول', 'space_work', 10, 45, true),
          ('مطالعه مقاله معماری نرم‌افزار', 'space_study', 15, 40, true),
          ('پیاده‌روی ۴۵ دقیقه‌ای', 'space_health', 18, 45, true),
        ],
        3: [
          ('طراحی سیستم اعلان‌ها', 'space_work', 9, 55, true),
          ('تست عملکرد دیتابیس محلی', 'space_work', 11, 45, true),
          ('مطالعه ۳۰ صفحه کتاب تخصصی', 'space_study', 14, 40, true),
          ('یوگا و تنفس عمیق', 'space_health', 17, 30, true),
          ('تماس با خانواده', 'space_personal', 20, 20, true),
        ],
        4: [
          ('رفع خطاهای ریسپانسیو', 'space_work', 10, 50, true),
          ('یادگیری واژگان تخصصی', 'space_study', 16, 30, true),
        ],
        5: [
          ('ارسال پیش‌نویس طرح جدید', 'space_work', 9, 50, true),
          ('تمرین تمرکز عمیق', 'space_study', 13, 45, true),
          ('دویدن آرام در فضای باز', 'space_health', 17, 35, true),
          ('مرتب کردن میز کار', 'space_personal', 20, 20, true),
        ],
        6: [
          ('هدف‌گذاری هفته جدید', 'space_personal', 9, 30, true),
          ('مطالعه بخش اول دوره آموزشی', 'space_study', 14, 50, true),
          ('بازنگری اولویت‌های کاری', 'space_work', 18, 30, true),
        ],
        7: [
          ('تحلیل بازخوردهای کاربران', 'space_work', 10, 45, true),
          ('تمرین شنیداری انگلیسی', 'space_study', 15, 30, true),
        ],
        8: [
          ('مستندسازی ماژول تقویم', 'space_work', 11, 60, true),
          ('تمرین قدرتی در خانه', 'space_health', 18, 40, true),
        ],
        9: [
          ('بهینه‌سازی سرعت لیست کارها', 'space_work', 9, 55, true),
          ('مطالعه کتاب طراحی تجربه کاربری', 'space_study', 14, 45, true),
        ],
        10: [
          ('پشتیبانی‌گیری هفتگی اطلاعات', 'space_personal', 16, 20, true),
          ('تست کدهای محاسبه زنجیره عادت', 'space_work', 11, 40, true),
        ],
        11: [
          ('چیدمان برنامه مطالعاتی ماه', 'space_study', 10, 35, true),
        ],
        12: [
          ('کاهش زمان پاسخ صفحه اصلی', 'space_work', 13, 50, true),
          ('پیاده‌روی نیم‌ساعته', 'space_health', 18, 30, true),
        ],
        13: [
          ('انتخاب موضوع مقاله جدید', 'space_study', 15, 35, true),
        ],
        14: [
          ('راه‌اندازی محیط اولیه پروژه', 'space_work', 10, 60, true),
        ],
      };

      for (final entry in pastBlueprint.entries) {
        final offset = entry.key;
        final day = today.subtract(Duration(days: offset));
        final list = entry.value;
        for (var i = 0; i < list.length; i++) {
          final item = list[i];
          await addTask(
            id: 'demo_past_${offset}_$i',
            title: item.$1,
            spaceId: item.$2,
            scheduledDay: day,
            startMinute: item.$3 * 60,
            duration: item.$4,
            isCompleted: item.$5,
            completedAt: item.$5 ? atTime(day, item.$3, item.$4.clamp(5, 55)) : null,
          );
        }
      }

      // --- 3 SAMPLE HABITS + REALISTIC LOGS OVER 14 DAYS ---
      await db.into(db.habits).insert(
            HabitsCompanion.insert(
              id: 'demo_habit_water',
              title: 'نوشیدن ۸ لیوان آب',
              accentColorHex: const drift.Value(0xFF06B6D4),
              streakDays: const drift.Value(9),
            ),
          );
      await db.into(db.habits).insert(
            HabitsCompanion.insert(
              id: 'demo_habit_read',
              title: 'مطالعه ۲۰ دقیقه قبل از خواب',
              accentColorHex: const drift.Value(0xFF7B74FF),
              streakDays: const drift.Value(5),
            ),
          );
      await db.into(db.habits).insert(
            HabitsCompanion.insert(
              id: 'demo_habit_stretch',
              title: 'ورزش و کشش صبحگاهی',
              accentColorHex: const drift.Value(0xFF10B981),
              streakDays: const drift.Value(4),
            ),
          );

      // Water: 9 consecutive days ending today -> 9-day streak
      for (var d = 0; d <= 8; d++) {
        final key = DamchinDatabase.toDateKey(today.subtract(Duration(days: d)));
        await db.into(db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: 'demo_habit_water_$key',
                habitId: 'demo_habit_water',
                dateKey: key,
              ),
            );
      }
      // Also earlier days 10, 12 for rich history
      for (final d in [10, 12, 13]) {
        final key = DamchinDatabase.toDateKey(today.subtract(Duration(days: d)));
        await db.into(db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: 'demo_habit_water_$key',
                habitId: 'demo_habit_water',
                dateKey: key,
              ),
            );
      }

      // Reading before sleep: yesterday through 5 days ago (not tonight yet!) -> Grace-period streak = 5!
      for (final d in [1, 2, 3, 4, 5, 8, 9, 11]) {
        final key = DamchinDatabase.toDateKey(today.subtract(Duration(days: d)));
        await db.into(db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: 'demo_habit_read_$key',
                habitId: 'demo_habit_read',
                dateKey: key,
              ),
            );
      }

      // Morning stretch: 4 consecutive days ending today + days 6, 8 -> 4-day streak
      for (final d in [0, 1, 2, 3, 6, 8, 12]) {
        final key = DamchinDatabase.toDateKey(today.subtract(Duration(days: d)));
        await db.into(db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: 'demo_habit_stretch_$key',
                habitId: 'demo_habit_stretch',
                dateKey: key,
              ),
            );
      }

      // --- FOCUS SESSIONS OVER 14 DAYS (SUM = 275 MINUTES = 4 HOURS 35 MIN) ---
      final sessions = [
        (
          id: 'demo_fs_1',
          taskId: 'demo_today_report',
          spaceId: 'space_work',
          preset: FocusPreset.deep50,
          mins: 50,
          at: atTime(today, 10, 55),
        ),
        (
          id: 'demo_fs_2',
          taskId: demoBookTaskId,
          spaceId: 'space_study',
          preset: FocusPreset.classic25,
          mins: 25,
          at: atTime(today, 13, 40),
        ),
        (
          id: 'demo_fs_3',
          taskId: 'demo_past_1_0',
          spaceId: 'space_work',
          preset: FocusPreset.classic25,
          mins: 25,
          at: atTime(today.subtract(const Duration(days: 1)), 9, 45),
        ),
        (
          id: 'demo_fs_4',
          taskId: 'demo_past_1_1',
          spaceId: 'space_study',
          preset: FocusPreset.classic25,
          mins: 25,
          at: atTime(today.subtract(const Duration(days: 1)), 14, 30),
        ),
        (
          id: 'demo_fs_5',
          taskId: 'demo_past_2_0',
          spaceId: 'space_work',
          preset: FocusPreset.freeflow,
          mins: 35,
          at: atTime(today.subtract(const Duration(days: 2)), 10, 40),
        ),
        (
          id: 'demo_fs_6',
          taskId: 'demo_past_3_0',
          spaceId: 'space_work',
          preset: FocusPreset.deep50,
          mins: 50,
          at: atTime(today.subtract(const Duration(days: 3)), 9, 55),
        ),
        (
          id: 'demo_fs_7',
          taskId: 'demo_past_5_1',
          spaceId: 'space_study',
          preset: FocusPreset.classic25,
          mins: 25,
          at: atTime(today.subtract(const Duration(days: 5)), 13, 35),
        ),
        (
          id: 'demo_fs_8',
          taskId: 'demo_past_9_0',
          spaceId: 'space_work',
          preset: FocusPreset.deep50,
          mins: 40,
          at: atTime(today.subtract(const Duration(days: 9)), 9, 45),
        ),
      ];

      for (final s in sessions) {
        await db.into(db.focusSessions).insert(
              FocusSessionsCompanion.insert(
                id: s.id,
                taskId: drift.Value(s.taskId),
                spaceId: drift.Value(s.spaceId),
                preset: drift.Value(s.preset),
                durationMinutes: s.mins,
                completedAt: drift.Value(s.at),
              ),
            );
      }
    });
  }
}
