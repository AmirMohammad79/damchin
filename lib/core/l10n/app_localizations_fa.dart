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
    return '$done از $total زیرکار';
  }

  @override
  String durationMinutesShort(String minutes) {
    return '$minutes دقیقه';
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
    return 'تعویق: $minutes دقیقه';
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
  String get lockSessionTitle => 'زمان قفل شدن مجدد برنامه';

  @override
  String get lockSessionPerLaunch => 'با بستن کامل';

  @override
  String get lockSessionFiveMin => 'بعد از ۵ دقیقه';

  @override
  String get lockSessionImmediate => 'با هر خروج';

  @override
  String get lockTimingDescPerLaunch =>
      'تا وقتی برنامه باز بماند نیازی به رمز نیست؛ با بستن کامل و ورود مجدد قفل می‌شود.';

  @override
  String get lockTimingDescFiveMin =>
      'اگر بیشتر از ۵ دقیقه از برنامه خارج بمانید، در ورود بعدی دوباره قفل می‌شود.';

  @override
  String get lockTimingDescImmediate =>
      'به محض خروج از برنامه، هنگام بازگشت بلافاصله قفل می‌شود.';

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
  String get onboarding1Title => 'به دم‌چین خوش اومدی!';

  @override
  String get onboarding1Desc =>
      'کارهای مهمت رو مشخص کن، برای هر کدوم وقت بذار و با خیال راحت به کارهات برس.';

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

  @override
  String get tomorrowLabel => 'فردا';

  @override
  String get dayAfterTomorrowLabel => 'پس‌فردا';

  @override
  String get upcomingTabLabel => 'آینده';

  @override
  String get upcomingHeaderTitle => 'برنامه روزهای آینده';

  @override
  String upcomingDaysOverviewSummary(String tasks, String days) {
    return '$tasks کار در $days روز پیش‌رو';
  }

  @override
  String dayPlannedDuration(String hours, String minutes) {
    return '$hours ساعت و $minutes دقیقه برنامه‌ریزی';
  }

  @override
  String topPrioritiesForDay(String day) {
    return 'اولویت‌های $day';
  }

  @override
  String get topUpcomingPriorities => 'مهم‌ترین کارهای پیش‌رو';

  @override
  String get backToToday => 'امروز';

  @override
  String get emptyDayTitle => 'برنامه‌ای برای این روز ثبت نشده است';

  @override
  String get emptyUpcomingTitle => 'هنوز کاری برای روزهای آینده ثبت نشده است';

  @override
  String get addForThisDay => 'افزودن کار برای این روز';

  @override
  String get overdueBadge => 'معوق';

  @override
  String get moveToToday => 'انتقال به امروز';

  @override
  String get moveToTomorrow => 'انتقال به فردا';

  @override
  String get quickMoveLabel => 'جابه‌جایی سریع روز';

  @override
  String inDaysCount(String days) {
    return '$days روز دیگر';
  }

  @override
  String get statsLast7DaysBadge => '۷ روز گذشته';

  @override
  String get statsAll7DaysChip => 'همه ۷ روز';

  @override
  String get statsYesterdayLabel => 'دیروز';

  @override
  String get statsNoCompleted7Days =>
      'در ۷ روز گذشته کار تکمیل‌شده‌ای ثبت نشده است.';

  @override
  String statsTotalRecordedArchive(String count) {
    return 'کل سوابق ثبت‌شده: $count کار انجام‌شده';
  }

  @override
  String get statsDownloadPdfCta => 'دانلود PDF گزارش و تحلیل';

  @override
  String get statsDownloadPdfSubtitle =>
      'شامل کل سوابق ثبت‌شده و نمودارهای تحلیل رفتار';

  @override
  String get statsDownloadPdfTooltip => 'دانلود فایل PDF سوابق';

  @override
  String get statsPdfGenerating => 'در حال آماده‌سازی PDF...';

  @override
  String get statsPdfSavedSuccess => 'گزارش PDF سوابق با موفقیت ذخیره شد';

  @override
  String get statsPdfShareAction => 'اشتراک / باز کردن';

  @override
  String get focusPomodoroSubtitle => 'مدیریت زمان با تکنیک پومودورو';

  @override
  String get pomodoroGuideTooltip => 'آشنایی با تکنیک پومودورو';

  @override
  String get pomodoroIntroBadge => 'چرا پومودورو؟';

  @override
  String get pomodoroIntroTitle => 'معرفی کوتاه تکنیک پومودورو';

  @override
  String get pomodoroIntroDesc =>
      'در این روش، کار را به بازه‌های تمرکز ۲۵ دقیقه‌ای و استراحت‌های ۵ دقیقه‌ای تقسیم می‌کنید تا ذهن با انرژی بالا و بدون حواس‌پرتی پیش برود.';

  @override
  String get pomodoroBenefit1Title => 'شروع راحت بدون اهمال‌کاری';

  @override
  String get pomodoroBenefit1Desc =>
      'شروع یک بازه کوتاه ۲۵ دقیقه‌ای برای ذهن ساده و کم‌استرس است.';

  @override
  String get pomodoroBenefit2Title => 'تمرکز عمیق و بدون وقفه';

  @override
  String get pomodoroBenefit2Desc =>
      'زمان مشخص کمک می‌کند اعلان‌ها و کارهای حاشیه‌ای را کنار بگذارید.';

  @override
  String get pomodoroBenefit3Title => 'جلوگیری از خستگی ذهنی';

  @override
  String get pomodoroBenefit3Desc =>
      'استراحت‌های کوتاه منظم، کیفیت و راندمان ذهن را در طول روز حفظ می‌کند.';

  @override
  String get pomodoroStep1 => '۱. انتخاب کار';

  @override
  String get pomodoroStep2 => '۲. تمرکز ۲۵ د';

  @override
  String get pomodoroStep3 => '۳. استراحت ۵ د';

  @override
  String get lockUnlockPreferenceTitle => 'روش ورود در صفحه قفل';

  @override
  String get lockUnlockChooseOnScreen => 'انتخاب آزاد (پین یا اثر انگشت)';

  @override
  String get lockUnlockAutoBiometric => 'شروع خودکار اثر انگشت';

  @override
  String get tourReplayTitle => 'آشنایی سریع با بخش‌های برنامه';

  @override
  String get tourSkip => 'رد کردن';

  @override
  String get tourPrev => 'قبلی';

  @override
  String get tourNext => 'بعدی';

  @override
  String get tourFinish => 'شروع کنیم!';

  @override
  String tourStepBadge(String current, String total) {
    return 'قدم $current از $total';
  }

  @override
  String get tour1Title => 'روزت رو با آرامش و تمرکز بچین';

  @override
  String get tour1Desc =>
      'توی صفحه اصلی فقط کارهای امروزت نیستن؛ با نوار بالا خیلی راحت بین امروز، فردا و روزهای آینده جابه‌جا می‌شی تا هیچ کاری غافلگیرت نکنه.';

  @override
  String get tour1Goal =>
      'چطور استفاده کنم؟ روی هر کار بزن تا پنجره‌ش باز شه و زیرکارهاش رو تیک بزنی؛ با دکمه + پایین صفحه هم فوری کار جدید بساز.';

  @override
  String get tour2Title => 'به هر ساعت روزت یه نقش مشخص بده';

  @override
  String get tour2Desc =>
      'نوشتن لیست کارها کافیه نیست! این‌جا می‌تونی توی نمای هفته یا ماه برنامه‌ت رو ببینی و برای هر کار یه ساعت مشخص کنار بذاری.';

  @override
  String get tour2Goal =>
      'چطور استفاده کنم؟ روی کارهای بی‌ساعت پایین صفحه بزن و مستقیم بندازشون روی ساعت خالیِ روزت.';

  @override
  String get tour3Title => 'تایمر رو بزن و غرقِ کارت شو';

  @override
  String get tour3Desc =>
      'کارهای مهمت رو به تایمر پومودورو وصل کن، موسیقی ملایم آرامش‌بخش رو روشن بذار و با استراحت‌های کوتاه منظم، بدون خستگی پیش برو.';

  @override
  String get tour3Goal =>
      'چطور استفاده کنم؟ زیر تایمر می‌تونی سوابق ۱، ۳ یا ۷ روز اخیرت رو فیلتر کنی و هر وقت خواستی گزارش PDF تمرکز بگیری.';

  @override
  String get tour4Title => 'زندگی‌ت رو مرتب کن، عادت بساز';

  @override
  String get tour4Desc =>
      'کار، درس، ورزش و برنامه‌های شخصی رو توی فضاهای جداگانه نگه دار و تیک عادت‌های روزانه‌ت رو بزن تا زنجیره موفقیتت همیشه زنده بمونه.';

  @override
  String get tour4Goal =>
      'چطور استفاده کنم؟ روی دایره‌های ۷ روزه هر عادت بزن؛ حتی اگه امروز هنوز تیک نزدی، زنجیره دیروزت تا آخر امشب محفوظ می‌مونه!';

  @override
  String get tour5Title => 'رشدت رو ببین، خیالت راحت باشه';

  @override
  String get tour5Desc =>
      'از آیکون نمودار بالای صفحه، روند پیشرفت ۷ روزه و کارهای انجام‌شده‌ت رو تحلیل کن و خروجی PDF شکیل بگیر؛ همه چیز کاملاً آفلاین فقط روی گوشی خودته.';

  @override
  String get tour5Goal =>
      'چطور استفاده کنم؟ از صفحه تنظیمات می‌تونی قفل پین و اثر انگشت بذاری و هر زمان از اطلاعاتت فایل پشتیبان محلی بگیری.';

  @override
  String get focusHistoryTitle => 'سوابق تمرکز ۷ روز اخیر';

  @override
  String get focusHistoryRange1d => 'روز گذشته';

  @override
  String get focusHistoryRange3d => '۳ روز گذشته';

  @override
  String get focusHistoryRange7d => 'هفته گذشته';

  @override
  String get focusHistoryEmpty => 'در این بازه هنوز جلسه تمرکزی ثبت نشده است.';

  @override
  String focusHistorySessionsCount(String count) {
    return '$count جلسه';
  }

  @override
  String focusHistoryAllTimeSummary(String days, String sessions) {
    return 'آرشیو کل پومودورو: $days روز فعال • $sessions جلسه';
  }

  @override
  String get focusDownloadPdfCta => 'دانلود گزارش PDF تمرکز';

  @override
  String get focusDownloadPdfSubtitle =>
      'تحلیل کامل تمام روزهای تمرکز همراه با نمودارهای آماری';

  @override
  String get focusPdfSavedSuccess =>
      'گزارش تحلیلی تمرکز (PDF) با موفقیت ذخیره شد';

  @override
  String get focusFreeSessionTitle => 'جلسه تمرکز پومودورو';

  @override
  String statsCompletedOfTotal(String done, String total) {
    return '$done از $total کار';
  }

  @override
  String statsRatioShort(String done, String total) {
    return '$done از $total';
  }

  @override
  String get alarmOffLabel => 'خاموش';

  @override
  String get alarmTurnOffTooltip => 'خاموش کردن یادآور';

  @override
  String get durationTitle => 'مدت زمان در نظر گرفته‌شده';

  @override
  String durationLabel(String duration) {
    return 'مدت: $duration';
  }

  @override
  String get hoursUnit => 'ساعت';

  @override
  String get minutesUnit => 'دقیقه';

  @override
  String get presetCustom => 'سفارشی';

  @override
  String get focusCustomTitle => 'شخصی‌سازی زمان تمرکز';

  @override
  String get focusWorkDurationLabel => 'مدت تمرکز (ساعت و دقیقه)';

  @override
  String get focusBreakDurationLabel => 'مدت استراحت (دقیقه)';

  @override
  String get focusUnlinkTask => 'جدا کردن کار از تایمر';

  @override
  String get applyLabel => 'تأیید';

  @override
  String get focusModePomodoro => 'تکنیک پومودورو';

  @override
  String get focusModeCustom => 'تایمر شخصی';

  @override
  String get focusBreakOffLabel => 'بدون استراحت';

  @override
  String get focusEditCustomButton => 'تنظیم ساعت و دقیقه';
}
