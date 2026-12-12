// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appName => 'دم‌چین';

  @override
  String get statusOffline => 'آفلاین';

  @override
  String get onDeviceOnly => 'ذخیره‌سازی روی دستگاه';

  @override
  String get storedLocally => 'ذخیره در دستگاه';

  @override
  String get hundredPercentOnDevice => 'آفلاین و کاملاً روی دستگاه';

  @override
  String get navToday => 'امروز';

  @override
  String get navCalendar => 'تقویم';

  @override
  String get navFocus => 'تمرکز';

  @override
  String get navSpaces => 'فضاها';

  @override
  String get navVault => 'تنظیمات';

  @override
  String get todayTitle => 'امروز';

  @override
  String get todaySearchHint => 'جستجو در کارها و یادداشت‌ها...';

  @override
  String todayCompletedSummary(String done, String total) {
    return '$done از $total کار انجام شد';
  }

  @override
  String todayPlannedDuration(String hours, String minutes) {
    return '$hours ساعت و $minutes دقیقه برنامه‌ریزی برای امروز';
  }

  @override
  String streakDays(String count) {
    return '$count روز';
  }

  @override
  String get topThreePriorities => 'اولویت‌های اصلی امروز';

  @override
  String get groupMorning => 'صبح';

  @override
  String get groupAfternoon => 'ظهر';

  @override
  String get groupEvening => 'عصر';

  @override
  String get priorityLow => 'کم';

  @override
  String get priorityMedium => 'متوسط';

  @override
  String get priorityHigh => 'بالا';

  @override
  String get priorityUrgent => 'فوری';

  @override
  String get badgeRoutine => 'روتین';

  @override
  String get repeatDaily => 'تکرار روزانه';

  @override
  String subtasksProgress(String done, String total) {
    return '$done/$total زیرکار';
  }

  @override
  String durationMinutesShort(String minutes) {
    return '$minutes د';
  }

  @override
  String completedAtTime(String time) {
    return 'انجام‌شده در $time';
  }

  @override
  String get taskTitleHint => 'چه کاری در پیش دارید؟';

  @override
  String get taskNoteHint => 'یادداشت یا توضیحات بیشتر...';

  @override
  String subtasksHeader(String count) {
    return 'زیرکارها ($count)';
  }

  @override
  String subtasksDoneOfTotal(String done, String total) {
    return '$done از $total انجام‌شده';
  }

  @override
  String get addSubtask => 'افزودن زیرکار';

  @override
  String get scheduleAndAlarm => 'زمان‌بندی و یادآور';

  @override
  String alarmPrefix(String time) {
    return 'یادآور: $time';
  }

  @override
  String snoozePrefix(String minutes) {
    return 'تعویق: $minutes د';
  }

  @override
  String durationPrefix(String minutes) {
    return 'مدت: $minutes د';
  }

  @override
  String get priorityLabel => 'اولویت';

  @override
  String get spaceCategoryLabel => 'فضا و دسته‌بندی';

  @override
  String get pinToTopThree => 'سنجاق به ۳ اولویت';

  @override
  String get linkToPomodoro => 'اتصال به پومودورو';

  @override
  String get localAttachment => 'پیوست فایل';

  @override
  String get saveOnDevice => 'ذخیره کار';

  @override
  String get calendarMonthView => 'ماه';

  @override
  String get calendarWeekView => 'هفته';

  @override
  String calendarInboxButton(String count) {
    return '+ صندوق ($count)';
  }

  @override
  String get hourlyScheduleTitle => 'برنامه ساعتی امروز';

  @override
  String get unscheduledDragTitle =>
      'کارهای زمان‌بندی‌نشده (بکشید یا لمس کنید)';

  @override
  String itemsCount(String count) {
    return '$count مورد';
  }

  @override
  String get focusTitle => 'تمرکز عمیق';

  @override
  String get focusLocalBadge => 'تکنیک پومودورو';

  @override
  String get presetClassic => '۲۵/۵ کلاسیک';

  @override
  String get presetDeep => '۵۰/۱۰ عمیق';

  @override
  String get presetFreeflow => 'جریان آزاد';

  @override
  String get linkedTaskLabel => 'کار مرتبط';

  @override
  String get changeTask => 'تغییر';

  @override
  String get toggleRainSound => 'صدای باران';

  @override
  String get toggleHaptic => 'لرزش لمسی';

  @override
  String get toggleKeepAwake => 'بیدار ماندن صفحه';

  @override
  String focusSessionProgress(String current, String total) {
    return 'جلسه تمرکز $current از $total';
  }

  @override
  String get spacesHabitsTitle => 'فضاها و عادت‌ها';

  @override
  String spacesSummary(String spaces, String habits) {
    return '$spaces فضا • $habits عادت فعال';
  }

  @override
  String get newButton => '+ جدید';

  @override
  String get spaceInbox => 'صندوق';

  @override
  String get spaceWork => 'کار';

  @override
  String get spaceStudy => 'مطالعه';

  @override
  String get spaceHealth => 'سلامت';

  @override
  String get spacePersonal => 'شخصی';

  @override
  String get spaceArchive => 'بایگانی';

  @override
  String tasksCount(String count) {
    return '$count کار';
  }

  @override
  String archivedCount(String count) {
    return '$count انجام‌شده';
  }

  @override
  String get dailyHabitsTitle => 'عادت‌های روزانه';

  @override
  String get currentWeek => 'هفته جاری';

  @override
  String get templateMorningPower => 'شروع پرقدرت صبح';

  @override
  String get templateNightCalm => 'آرامش شبانه';

  @override
  String get vaultTitle => 'تنظیمات و آمار';

  @override
  String get weeklyCompletion => 'تکمیل هفتگی';

  @override
  String get totalFocusTime => 'مجموع زمان تمرکز';

  @override
  String get weeklyProductivityTitle => 'عملکرد هفتگی';

  @override
  String peakDayLabel(String day) {
    return 'اوج: $day';
  }

  @override
  String get timeBySpaceTitle => 'زمان بر اساس فضا';

  @override
  String get exportBackupTitle => 'تهیه نسخه پشتیبان';

  @override
  String lastSavedSubtitle(String time) {
    return 'آخرین پشتیبان: $time';
  }

  @override
  String get restoreBackupTitle => 'بازیابی نسخه پشتیبان';

  @override
  String get restoreBackupSubtitle => 'بازگردانی کارها و آمار از فایل';

  @override
  String get appLockTitle => 'قفل برنامه';

  @override
  String get appLockSubtitle => 'پین، اثر انگشت یا تشخیص چهره';

  @override
  String get localAlarmsTitle => 'یادآورها و اعلان‌ها';

  @override
  String get localAlarmsSubtitle => 'ارسال اعلان برای کارهای زمان‌بندی‌شده';

  @override
  String get deviceStorageTitle => 'حجم داده‌های ذخیره‌شده';

  @override
  String get settingsAppearanceTitle => 'ظاهر برنامه';

  @override
  String get themeLight => 'روشن';

  @override
  String get themeDark => 'تاریک';

  @override
  String get themeSystem => 'هماهنگ با سیستم';

  @override
  String get settingsLanguageTitle => 'زبان برنامه';

  @override
  String get languageFa => 'فارسی (تقویم شمسی)';

  @override
  String get languageEn => 'English (Gregorian)';
}
