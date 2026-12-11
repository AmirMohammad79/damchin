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
  String get onDeviceOnly => 'فقط روی گوشی';

  @override
  String get storedLocally => 'ذخیره محلی';

  @override
  String get hundredPercentOnDevice => '۱۰۰٪ روی گوشی • بدون ابر';

  @override
  String get navToday => 'امروز';

  @override
  String get navCalendar => 'تقویم';

  @override
  String get navFocus => 'تمرکز';

  @override
  String get navSpaces => 'فضاها';

  @override
  String get navVault => 'گاوصندوق';

  @override
  String get todayTitle => 'امروز';

  @override
  String get todaySearchHint =>
      'جستجو در کارها، یادداشت‌ها و برچسب‌های محلی...';

  @override
  String todayCompletedSummary(String done, String total) {
    return '$done از $total کار انجام شد';
  }

  @override
  String todayPlannedDuration(String hours, String minutes) {
    return '$hours ساعت و $minutes دقیقه برنامه‌ریزی محلی';
  }

  @override
  String streakDays(String count) {
    return '$count روز';
  }

  @override
  String get topThreePriorities => '۳ اولویت برتر امروز';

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
  String get taskTitleHint => 'چه‌کاری می‌خواهید انجام دهید؟';

  @override
  String get taskNoteHint => 'یادداشت محلی (ذخیره‌شده روی حافظه گوشی)...';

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
  String get scheduleAndAlarm => 'زمان‌بندی و زنگ محلی';

  @override
  String alarmPrefix(String time) {
    return 'زنگ: $time';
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
  String get localAttachment => 'صوت / فایل گوشی';

  @override
  String get saveOnDevice => 'ذخیره در گوشی';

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
  String get unscheduledDragTitle => 'بدون زمان‌بندی • بکشید به جدول';

  @override
  String itemsCount(String count) {
    return '$count مورد';
  }

  @override
  String get focusTitle => 'تمرکز عمیق';

  @override
  String get focusLocalBadge => 'پومودورو محلی';

  @override
  String get presetClassic => '۲۵/۵ کلاسیک';

  @override
  String get presetDeep => '۵۰/۱۰ عمیق';

  @override
  String get presetFreeflow => 'جریان آزاد';

  @override
  String get linkedTaskLabel => 'وظیفه متصل‌شده';

  @override
  String get changeTask => 'تغییر';

  @override
  String get toggleRainSound => 'صدای باران';

  @override
  String get toggleHaptic => 'لرزش لمسی';

  @override
  String get toggleKeepAwake => 'روشن ماندن';

  @override
  String focusSessionProgress(String current, String total) {
    return 'جلسه تمرکز $current از $total';
  }

  @override
  String get spacesHabitsTitle => 'فضاها و عادت‌ها';

  @override
  String spacesSummary(String spaces, String habits) {
    return '$spaces فضا • $habits عادت فعال روی گوشی';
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
  String get dailyHabitsTitle => 'عادت‌ها و روتین‌های روزانه';

  @override
  String get currentWeek => 'هفته جاری';

  @override
  String get templateMorningPower => 'شروع پرقدرت صبح';

  @override
  String get templateNightCalm => 'آرامش شبانه';

  @override
  String get vaultTitle => 'آمار و گاوصندوق';

  @override
  String get weeklyCompletion => 'تکمیل هفتگی';

  @override
  String get totalFocusTime => 'مجموع زمان تمرکز';

  @override
  String get weeklyProductivityTitle => 'بهره‌وری هفتگی (محاسبه محلی)';

  @override
  String peakDayLabel(String day) {
    return 'اوج: $day';
  }

  @override
  String get timeBySpaceTitle => 'زمان بر اساس فضا';

  @override
  String get exportBackupTitle => 'خروجی پشتیبان محلی';

  @override
  String lastSavedSubtitle(String time) {
    return 'آخرین ذخیره در گوشی: $time';
  }

  @override
  String get restoreBackupTitle => 'بازیابی از فایل گوشی';

  @override
  String get restoreBackupSubtitle => 'وارد کردن آفلاین کارها و آمار';

  @override
  String get appLockTitle => 'قفل برنامه (پین / بیومتریک)';

  @override
  String get appLockSubtitle => 'اثر انگشت و تشخیص چهره';

  @override
  String get localAlarmsTitle => 'زنگ‌ها و اعلان‌های محلی';

  @override
  String get localAlarmsSubtitle => 'یادآورهای آفلاین گوشی فعال است';

  @override
  String get deviceStorageTitle => 'حافظه استفاده‌شده گوشی';

  @override
  String get settingsAppearanceTitle => 'ظاهر و تم برنامه';

  @override
  String get themeLight => 'روشن دوگانه';

  @override
  String get themeDark => 'تاریک کامل';

  @override
  String get themeSystem => 'هماهنگ با سیستم';

  @override
  String get settingsLanguageTitle => 'زبان برنامه';

  @override
  String get languageFa => 'فارسی (تقویم شمسی)';

  @override
  String get languageEn => 'English (Gregorian)';
}
