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
  String get taskTitleLabel => 'عنوان کار';

  @override
  String get taskNoteLabel => 'توضیحات';

  @override
  String get taskProgressLabel => 'درصد پیشرفت';

  @override
  String get editTaskButton => 'ویرایش کار';

  @override
  String get markDoneButton => 'تکمیل کار';

  @override
  String get markUndoneButton => 'بازگشت به فعال';

  @override
  String get noSubtasksMessage => 'زیرکاری برای این کار ثبت نشده است.';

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
  String get toggleRainSound => 'موسیقی آرامش‌بخش';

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
  String get vaultTitle => 'تنظیمات و امنیت';

  @override
  String get weeklyCompletion => 'تکمیل کارها';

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

  @override
  String get filtersTitle => 'فیلتر کارهای امروز';

  @override
  String get filtersTooltip => 'فیلترها';

  @override
  String get filtersResetAll => 'پاک کردن فیلترها';

  @override
  String filtersShowCount(String count) {
    return 'نمایش $count کار';
  }

  @override
  String get filterSectionStatus => 'وضعیت کارها';

  @override
  String get filterSectionPriority => 'اولویت';

  @override
  String get filterSectionSpace => 'فضا و دسته‌بندی';

  @override
  String get filterAll => 'همه';

  @override
  String get filterRemaining => 'باقی‌مانده';

  @override
  String get filterCompleted => 'انجام‌شده';

  @override
  String get filterRoutine => 'روتین‌ها';

  @override
  String get filterWithReminder => 'دارای یادآور';

  @override
  String get filterAllPriorities => 'همه اولویت‌ها';

  @override
  String get filterAllSpaces => 'همه فضاها';

  @override
  String get filterEmptyResults => 'هیچ کاری با فیلترهای انتخابی پیدا نشد';

  @override
  String get statsButtonTooltip => 'آمار و سوابق';

  @override
  String get statsScreenTitle => 'آمار، نمودارها و سوابق';

  @override
  String get statsOverviewChartTitle => 'روند ۷ روز اخیر';

  @override
  String get statsViewFull => 'آمار کامل';

  @override
  String get statsTasksLegend => 'کارها';

  @override
  String get statsHabitsLegend => 'عادت‌ها';

  @override
  String get statsHabitConsistency => 'ثبات عادت‌ها';

  @override
  String get statsPeakDayTitle => 'اوج عملکرد';

  @override
  String get statsHabitsBreakdownTitle => 'روند عادت‌های روزانه (۷ روز اخیر)';

  @override
  String get statsRecentHistoryTitle => 'سوابق کارهای انجام‌شده';

  @override
  String get statsNoHabitsYet => 'هنوز عادتی ثبت نشده است.';

  @override
  String get statsNoCompletedHistory => 'هنوز کار انجام‌شده‌ای ثبت نشده است.';

  @override
  String get securitySectionTitle => 'امنیت و قفل برنامه';

  @override
  String get biometricUnlockTitle => 'ورود با اثر انگشت / چهره';

  @override
  String get biometricUnlockSubtitle => 'در کنار پین برای باز کردن سریع‌تر';

  @override
  String get changePinTitle => 'تنظیم یا تغییر پین ۴ رقمی';

  @override
  String get changePinSubtitle => 'رمز جایگزین برای مواقع عدم کارکرد اثر انگشت';

  @override
  String get lockSessionTitle => 'مدت اعتبار نشست قفل';

  @override
  String get lockSessionPerLaunch => 'هر سشن (یک‌بار)';

  @override
  String get lockSessionFiveMin => 'بعد از ۵ دقیقه';

  @override
  String get lockSessionImmediate => 'بلافاصله';

  @override
  String get onboardingSkip => 'رد کردن';

  @override
  String get onboardingCtaFirst => 'بزن بریم';

  @override
  String get onboardingNext => 'ادامه';

  @override
  String get onboardingStart => 'شروع با دم‌چین';

  @override
  String get onboardingReplayTitle => 'مشاهده مجدد راهنمای شروع';

  @override
  String get onboarding1Badge => 'برنامه‌ریزی هوشمند';

  @override
  String get onboarding1Title => 'به دم‌چین خوش اومدی؛ روزت رو بچین!';

  @override
  String get onboarding1Desc =>
      'کارهات رو فقط لیست نکن؛ با ۳ اولویت برتر و جدول ساعتی، برای هر لحظه از روزت جای مشخصی بچین تا ذهنت سبک و آروم بمونه.';

  @override
  String get onboarding2Badge => 'پومودورو و آرامش';

  @override
  String get onboarding2Title => 'با آرامش، غرقِ کارت شو';

  @override
  String get onboarding2Desc =>
      'هر کار رو مستقیم به تایمر پومودورو وصل کن، موسیقی آرامش‌بخش رو روشن بذار و بدون حواس‌پرتی، کارهای مهمت رو یکی‌یکی تموم کن.';

  @override
  String get onboarding3Badge => 'فضاها و عادت‌ها';

  @override
  String get onboarding3Title => 'قدم‌های کوچیک، تغییرهای بزرگ';

  @override
  String get onboarding3Desc =>
      'کار، مطالعه، سلامت و زندگی شخصی رو در فضاهای جداگانه مرتب کن و با ردیاب هفتگی عادت‌ها، زنجیره موفقیتت رو هر روز زنده نگه دار.';

  @override
  String get onboarding4Badge => 'آفلاین و امن';

  @override
  String get onboarding4Title => 'اطلاعاتت، فقط مالِ خودته';

  @override
  String get onboarding4Desc =>
      'بدون نیاز به اینترنت و ثبت‌نام؛ همه‌چیز فقط روی گوشی خودت ذخیره می‌شه. با قفل اثر انگشت و پشتیبان محلی، همیشه خیالت راحته.';

  @override
  String get onboardingQuickLang => 'زبان';

  @override
  String get onboardingLangFa => 'فارسی (شمسی)';

  @override
  String get onboardingLangEn => 'English';

  @override
  String get onboardingQuickTheme => 'ظاهر';

  @override
  String get onboardingThemeLight => 'روشن دوگانه';

  @override
  String get onboardingThemeDark => 'تاریک نیمه‌شب';

  @override
  String get copyTaskTooltip => 'کپی و تکثیر کار';

  @override
  String get copySheetTitle => 'کپی و تکثیر کار';

  @override
  String get copyDuplicateSameDayTitle => 'ساخت نسخه جدید در همین روز';

  @override
  String get copyDuplicateSameDaySubtitle =>
      'کار و زیرکارها با وضعیت فعال تکثیر می‌شوند';

  @override
  String get copyDuplicateTomorrowTitle => 'کپی برای برنامه فردا';

  @override
  String get copyDuplicateTomorrowSubtitle =>
      'ساخت نسخه تازه برای روز بعد با حفظ جزئیات';

  @override
  String get copyClipboardTitle => 'کپی متن کار در کلیپ‌بورد';

  @override
  String get copyClipboardSubtitle =>
      'کپی عنوان، توضیحات و لیست زیرکارها برای ارسال یا یادداشت';

  @override
  String copyClipboardSuccess(String title) {
    return 'متن کار «$title» در کلیپ‌بورد کپی شد';
  }

  @override
  String get permissionsDialogTitle => 'دسترسی‌های مورد نیاز دم‌چین';

  @override
  String get permissionsDialogSubtitle =>
      'برای اینکه یادآورها دقیق و بدون تاخیر به دستتان برسند، هر دسترسی به این دلیل لازم است:';

  @override
  String get permNotificationsTitle => 'ارسال اعلان یادآورها';

  @override
  String get permNotificationsReason =>
      'برای نمایش هشدار کارهای زمان‌بندی‌شده، حتی زمانی که برنامه بسته یا در پس‌زمینه است.';

  @override
  String get permExactAlarmsTitle => 'زمان‌بندی دقیق سر ساعت';

  @override
  String get permExactAlarmsReason =>
      'برای به صدا درآمدن یادآور دقیقاً در دقیقه انتخاب‌شده بدون تاخیر سیستم‌عامل.';

  @override
  String get permBiometricsTitle => 'اثر انگشت و چهره (اختیاری)';

  @override
  String get permBiometricsReason =>
      'تنها در صورت فعال کردن قفل برنامه در تنظیمات، برای ورود سریع‌تر کنار پین ۴ رقمی کاربرد دارد.';

  @override
  String get permStatusGranted => 'فعال';

  @override
  String get permissionsAllowCta => 'تایید و فعال‌سازی';

  @override
  String get permissionsNotNow => 'فعلاً نه';

  @override
  String get permManageSettingTitle => 'مجوزهای اعلان و زمان‌بندی';

  @override
  String get permManageSettingSubtitle =>
      'مشاهده دلیل و فعال‌سازی دسترسی‌های مورد نیاز';
}
