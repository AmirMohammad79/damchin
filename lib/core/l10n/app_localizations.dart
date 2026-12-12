import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa')
  ];

  /// No description provided for @appName.
  ///
  /// In fa, this message translates to:
  /// **'دم‌چین'**
  String get appName;

  /// No description provided for @statusOffline.
  ///
  /// In fa, this message translates to:
  /// **'آفلاین'**
  String get statusOffline;

  /// No description provided for @onDeviceOnly.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره‌سازی روی دستگاه'**
  String get onDeviceOnly;

  /// No description provided for @storedLocally.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره در دستگاه'**
  String get storedLocally;

  /// No description provided for @hundredPercentOnDevice.
  ///
  /// In fa, this message translates to:
  /// **'آفلاین و کاملاً روی دستگاه'**
  String get hundredPercentOnDevice;

  /// No description provided for @navToday.
  ///
  /// In fa, this message translates to:
  /// **'امروز'**
  String get navToday;

  /// No description provided for @navCalendar.
  ///
  /// In fa, this message translates to:
  /// **'تقویم'**
  String get navCalendar;

  /// No description provided for @navFocus.
  ///
  /// In fa, this message translates to:
  /// **'تمرکز'**
  String get navFocus;

  /// No description provided for @navSpaces.
  ///
  /// In fa, this message translates to:
  /// **'فضاها'**
  String get navSpaces;

  /// No description provided for @navVault.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات'**
  String get navVault;

  /// No description provided for @todayTitle.
  ///
  /// In fa, this message translates to:
  /// **'امروز'**
  String get todayTitle;

  /// No description provided for @todaySearchHint.
  ///
  /// In fa, this message translates to:
  /// **'جستجو در کارها و یادداشت‌ها...'**
  String get todaySearchHint;

  /// No description provided for @todayCompletedSummary.
  ///
  /// In fa, this message translates to:
  /// **'{done} از {total} کار انجام شد'**
  String todayCompletedSummary(String done, String total);

  /// No description provided for @todayPlannedDuration.
  ///
  /// In fa, this message translates to:
  /// **'{hours} ساعت و {minutes} دقیقه برنامه‌ریزی برای امروز'**
  String todayPlannedDuration(String hours, String minutes);

  /// No description provided for @streakDays.
  ///
  /// In fa, this message translates to:
  /// **'{count} روز'**
  String streakDays(String count);

  /// No description provided for @topThreePriorities.
  ///
  /// In fa, this message translates to:
  /// **'اولویت‌های اصلی امروز'**
  String get topThreePriorities;

  /// No description provided for @groupMorning.
  ///
  /// In fa, this message translates to:
  /// **'صبح'**
  String get groupMorning;

  /// No description provided for @groupAfternoon.
  ///
  /// In fa, this message translates to:
  /// **'ظهر'**
  String get groupAfternoon;

  /// No description provided for @groupEvening.
  ///
  /// In fa, this message translates to:
  /// **'عصر'**
  String get groupEvening;

  /// No description provided for @priorityLow.
  ///
  /// In fa, this message translates to:
  /// **'کم'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In fa, this message translates to:
  /// **'متوسط'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In fa, this message translates to:
  /// **'بالا'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In fa, this message translates to:
  /// **'فوری'**
  String get priorityUrgent;

  /// No description provided for @badgeRoutine.
  ///
  /// In fa, this message translates to:
  /// **'روتین'**
  String get badgeRoutine;

  /// No description provided for @repeatDaily.
  ///
  /// In fa, this message translates to:
  /// **'تکرار روزانه'**
  String get repeatDaily;

  /// No description provided for @subtasksProgress.
  ///
  /// In fa, this message translates to:
  /// **'{done}/{total} زیرکار'**
  String subtasksProgress(String done, String total);

  /// No description provided for @durationMinutesShort.
  ///
  /// In fa, this message translates to:
  /// **'{minutes} د'**
  String durationMinutesShort(String minutes);

  /// No description provided for @completedAtTime.
  ///
  /// In fa, this message translates to:
  /// **'انجام‌شده در {time}'**
  String completedAtTime(String time);

  /// No description provided for @taskTitleHint.
  ///
  /// In fa, this message translates to:
  /// **'چه کاری در پیش دارید؟'**
  String get taskTitleHint;

  /// No description provided for @taskNoteHint.
  ///
  /// In fa, this message translates to:
  /// **'یادداشت یا توضیحات بیشتر...'**
  String get taskNoteHint;

  /// No description provided for @taskTitleLabel.
  ///
  /// In fa, this message translates to:
  /// **'عنوان کار'**
  String get taskTitleLabel;

  /// No description provided for @taskNoteLabel.
  ///
  /// In fa, this message translates to:
  /// **'توضیحات'**
  String get taskNoteLabel;

  /// No description provided for @taskProgressLabel.
  ///
  /// In fa, this message translates to:
  /// **'درصد پیشرفت'**
  String get taskProgressLabel;

  /// No description provided for @editTaskButton.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش کار'**
  String get editTaskButton;

  /// No description provided for @markDoneButton.
  ///
  /// In fa, this message translates to:
  /// **'تکمیل کار'**
  String get markDoneButton;

  /// No description provided for @markUndoneButton.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به فعال'**
  String get markUndoneButton;

  /// No description provided for @noSubtasksMessage.
  ///
  /// In fa, this message translates to:
  /// **'زیرکاری برای این کار ثبت نشده است.'**
  String get noSubtasksMessage;

  /// No description provided for @subtasksHeader.
  ///
  /// In fa, this message translates to:
  /// **'زیرکارها ({count})'**
  String subtasksHeader(String count);

  /// No description provided for @subtasksDoneOfTotal.
  ///
  /// In fa, this message translates to:
  /// **'{done} از {total} انجام‌شده'**
  String subtasksDoneOfTotal(String done, String total);

  /// No description provided for @addSubtask.
  ///
  /// In fa, this message translates to:
  /// **'افزودن زیرکار'**
  String get addSubtask;

  /// No description provided for @scheduleAndAlarm.
  ///
  /// In fa, this message translates to:
  /// **'زمان‌بندی و یادآور'**
  String get scheduleAndAlarm;

  /// No description provided for @alarmPrefix.
  ///
  /// In fa, this message translates to:
  /// **'یادآور: {time}'**
  String alarmPrefix(String time);

  /// No description provided for @snoozePrefix.
  ///
  /// In fa, this message translates to:
  /// **'تعویق: {minutes} د'**
  String snoozePrefix(String minutes);

  /// No description provided for @durationPrefix.
  ///
  /// In fa, this message translates to:
  /// **'مدت: {minutes} د'**
  String durationPrefix(String minutes);

  /// No description provided for @priorityLabel.
  ///
  /// In fa, this message translates to:
  /// **'اولویت'**
  String get priorityLabel;

  /// No description provided for @spaceCategoryLabel.
  ///
  /// In fa, this message translates to:
  /// **'فضا و دسته‌بندی'**
  String get spaceCategoryLabel;

  /// No description provided for @pinToTopThree.
  ///
  /// In fa, this message translates to:
  /// **'سنجاق به ۳ اولویت'**
  String get pinToTopThree;

  /// No description provided for @linkToPomodoro.
  ///
  /// In fa, this message translates to:
  /// **'اتصال به پومودورو'**
  String get linkToPomodoro;

  /// No description provided for @localAttachment.
  ///
  /// In fa, this message translates to:
  /// **'پیوست فایل'**
  String get localAttachment;

  /// No description provided for @saveOnDevice.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره کار'**
  String get saveOnDevice;

  /// No description provided for @calendarMonthView.
  ///
  /// In fa, this message translates to:
  /// **'ماه'**
  String get calendarMonthView;

  /// No description provided for @calendarWeekView.
  ///
  /// In fa, this message translates to:
  /// **'هفته'**
  String get calendarWeekView;

  /// No description provided for @calendarInboxButton.
  ///
  /// In fa, this message translates to:
  /// **'+ صندوق ({count})'**
  String calendarInboxButton(String count);

  /// No description provided for @hourlyScheduleTitle.
  ///
  /// In fa, this message translates to:
  /// **'برنامه ساعتی امروز'**
  String get hourlyScheduleTitle;

  /// No description provided for @unscheduledDragTitle.
  ///
  /// In fa, this message translates to:
  /// **'کارهای زمان‌بندی‌نشده (بکشید یا لمس کنید)'**
  String get unscheduledDragTitle;

  /// No description provided for @itemsCount.
  ///
  /// In fa, this message translates to:
  /// **'{count} مورد'**
  String itemsCount(String count);

  /// No description provided for @focusTitle.
  ///
  /// In fa, this message translates to:
  /// **'تمرکز عمیق'**
  String get focusTitle;

  /// No description provided for @focusLocalBadge.
  ///
  /// In fa, this message translates to:
  /// **'تکنیک پومودورو'**
  String get focusLocalBadge;

  /// No description provided for @presetClassic.
  ///
  /// In fa, this message translates to:
  /// **'۲۵/۵ کلاسیک'**
  String get presetClassic;

  /// No description provided for @presetDeep.
  ///
  /// In fa, this message translates to:
  /// **'۵۰/۱۰ عمیق'**
  String get presetDeep;

  /// No description provided for @presetFreeflow.
  ///
  /// In fa, this message translates to:
  /// **'جریان آزاد'**
  String get presetFreeflow;

  /// No description provided for @linkedTaskLabel.
  ///
  /// In fa, this message translates to:
  /// **'کار مرتبط'**
  String get linkedTaskLabel;

  /// No description provided for @changeTask.
  ///
  /// In fa, this message translates to:
  /// **'تغییر'**
  String get changeTask;

  /// No description provided for @toggleRainSound.
  ///
  /// In fa, this message translates to:
  /// **'موسیقی آرامش‌بخش'**
  String get toggleRainSound;

  /// No description provided for @toggleHaptic.
  ///
  /// In fa, this message translates to:
  /// **'لرزش لمسی'**
  String get toggleHaptic;

  /// No description provided for @toggleKeepAwake.
  ///
  /// In fa, this message translates to:
  /// **'بیدار ماندن صفحه'**
  String get toggleKeepAwake;

  /// No description provided for @focusSessionProgress.
  ///
  /// In fa, this message translates to:
  /// **'جلسه تمرکز {current} از {total}'**
  String focusSessionProgress(String current, String total);

  /// No description provided for @spacesHabitsTitle.
  ///
  /// In fa, this message translates to:
  /// **'فضاها و عادت‌ها'**
  String get spacesHabitsTitle;

  /// No description provided for @spacesSummary.
  ///
  /// In fa, this message translates to:
  /// **'{spaces} فضا • {habits} عادت فعال'**
  String spacesSummary(String spaces, String habits);

  /// No description provided for @newButton.
  ///
  /// In fa, this message translates to:
  /// **'+ جدید'**
  String get newButton;

  /// No description provided for @spaceInbox.
  ///
  /// In fa, this message translates to:
  /// **'صندوق'**
  String get spaceInbox;

  /// No description provided for @spaceWork.
  ///
  /// In fa, this message translates to:
  /// **'کار'**
  String get spaceWork;

  /// No description provided for @spaceStudy.
  ///
  /// In fa, this message translates to:
  /// **'مطالعه'**
  String get spaceStudy;

  /// No description provided for @spaceHealth.
  ///
  /// In fa, this message translates to:
  /// **'سلامت'**
  String get spaceHealth;

  /// No description provided for @spacePersonal.
  ///
  /// In fa, this message translates to:
  /// **'شخصی'**
  String get spacePersonal;

  /// No description provided for @spaceArchive.
  ///
  /// In fa, this message translates to:
  /// **'بایگانی'**
  String get spaceArchive;

  /// No description provided for @tasksCount.
  ///
  /// In fa, this message translates to:
  /// **'{count} کار'**
  String tasksCount(String count);

  /// No description provided for @archivedCount.
  ///
  /// In fa, this message translates to:
  /// **'{count} انجام‌شده'**
  String archivedCount(String count);

  /// No description provided for @dailyHabitsTitle.
  ///
  /// In fa, this message translates to:
  /// **'عادت‌های روزانه'**
  String get dailyHabitsTitle;

  /// No description provided for @currentWeek.
  ///
  /// In fa, this message translates to:
  /// **'هفته جاری'**
  String get currentWeek;

  /// No description provided for @templateMorningPower.
  ///
  /// In fa, this message translates to:
  /// **'شروع پرقدرت صبح'**
  String get templateMorningPower;

  /// No description provided for @templateNightCalm.
  ///
  /// In fa, this message translates to:
  /// **'آرامش شبانه'**
  String get templateNightCalm;

  /// No description provided for @vaultTitle.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات و امنیت'**
  String get vaultTitle;

  /// No description provided for @weeklyCompletion.
  ///
  /// In fa, this message translates to:
  /// **'تکمیل کارها'**
  String get weeklyCompletion;

  /// No description provided for @totalFocusTime.
  ///
  /// In fa, this message translates to:
  /// **'مجموع زمان تمرکز'**
  String get totalFocusTime;

  /// No description provided for @weeklyProductivityTitle.
  ///
  /// In fa, this message translates to:
  /// **'عملکرد هفتگی'**
  String get weeklyProductivityTitle;

  /// No description provided for @peakDayLabel.
  ///
  /// In fa, this message translates to:
  /// **'اوج: {day}'**
  String peakDayLabel(String day);

  /// No description provided for @timeBySpaceTitle.
  ///
  /// In fa, this message translates to:
  /// **'زمان بر اساس فضا'**
  String get timeBySpaceTitle;

  /// No description provided for @exportBackupTitle.
  ///
  /// In fa, this message translates to:
  /// **'تهیه نسخه پشتیبان'**
  String get exportBackupTitle;

  /// No description provided for @lastSavedSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'آخرین پشتیبان: {time}'**
  String lastSavedSubtitle(String time);

  /// No description provided for @restoreBackupTitle.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی نسخه پشتیبان'**
  String get restoreBackupTitle;

  /// No description provided for @restoreBackupSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'بازگردانی کارها و آمار از فایل'**
  String get restoreBackupSubtitle;

  /// No description provided for @appLockTitle.
  ///
  /// In fa, this message translates to:
  /// **'قفل برنامه'**
  String get appLockTitle;

  /// No description provided for @appLockSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'پین، اثر انگشت یا تشخیص چهره'**
  String get appLockSubtitle;

  /// No description provided for @localAlarmsTitle.
  ///
  /// In fa, this message translates to:
  /// **'یادآورها و اعلان‌ها'**
  String get localAlarmsTitle;

  /// No description provided for @localAlarmsSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'ارسال اعلان برای کارهای زمان‌بندی‌شده'**
  String get localAlarmsSubtitle;

  /// No description provided for @deviceStorageTitle.
  ///
  /// In fa, this message translates to:
  /// **'حجم داده‌های ذخیره‌شده'**
  String get deviceStorageTitle;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In fa, this message translates to:
  /// **'ظاهر برنامه'**
  String get settingsAppearanceTitle;

  /// No description provided for @themeLight.
  ///
  /// In fa, this message translates to:
  /// **'روشن'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In fa, this message translates to:
  /// **'تاریک'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In fa, this message translates to:
  /// **'هماهنگ با سیستم'**
  String get themeSystem;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In fa, this message translates to:
  /// **'زبان برنامه'**
  String get settingsLanguageTitle;

  /// No description provided for @languageFa.
  ///
  /// In fa, this message translates to:
  /// **'فارسی (تقویم شمسی)'**
  String get languageFa;

  /// No description provided for @languageEn.
  ///
  /// In fa, this message translates to:
  /// **'English (Gregorian)'**
  String get languageEn;

  /// No description provided for @filtersTitle.
  ///
  /// In fa, this message translates to:
  /// **'فیلتر کارهای امروز'**
  String get filtersTitle;

  /// No description provided for @filtersTooltip.
  ///
  /// In fa, this message translates to:
  /// **'فیلترها'**
  String get filtersTooltip;

  /// No description provided for @filtersResetAll.
  ///
  /// In fa, this message translates to:
  /// **'پاک کردن فیلترها'**
  String get filtersResetAll;

  /// No description provided for @filtersShowCount.
  ///
  /// In fa, this message translates to:
  /// **'نمایش {count} کار'**
  String filtersShowCount(String count);

  /// No description provided for @filterSectionStatus.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت کارها'**
  String get filterSectionStatus;

  /// No description provided for @filterSectionPriority.
  ///
  /// In fa, this message translates to:
  /// **'اولویت'**
  String get filterSectionPriority;

  /// No description provided for @filterSectionSpace.
  ///
  /// In fa, this message translates to:
  /// **'فضا و دسته‌بندی'**
  String get filterSectionSpace;

  /// No description provided for @filterAll.
  ///
  /// In fa, this message translates to:
  /// **'همه'**
  String get filterAll;

  /// No description provided for @filterRemaining.
  ///
  /// In fa, this message translates to:
  /// **'باقی‌مانده'**
  String get filterRemaining;

  /// No description provided for @filterCompleted.
  ///
  /// In fa, this message translates to:
  /// **'انجام‌شده'**
  String get filterCompleted;

  /// No description provided for @filterRoutine.
  ///
  /// In fa, this message translates to:
  /// **'روتین‌ها'**
  String get filterRoutine;

  /// No description provided for @filterWithReminder.
  ///
  /// In fa, this message translates to:
  /// **'دارای یادآور'**
  String get filterWithReminder;

  /// No description provided for @filterAllPriorities.
  ///
  /// In fa, this message translates to:
  /// **'همه اولویت‌ها'**
  String get filterAllPriorities;

  /// No description provided for @filterAllSpaces.
  ///
  /// In fa, this message translates to:
  /// **'همه فضاها'**
  String get filterAllSpaces;

  /// No description provided for @filterEmptyResults.
  ///
  /// In fa, this message translates to:
  /// **'هیچ کاری با فیلترهای انتخابی پیدا نشد'**
  String get filterEmptyResults;

  /// No description provided for @statsButtonTooltip.
  ///
  /// In fa, this message translates to:
  /// **'آمار و سوابق'**
  String get statsButtonTooltip;

  /// No description provided for @statsScreenTitle.
  ///
  /// In fa, this message translates to:
  /// **'آمار، نمودارها و سوابق'**
  String get statsScreenTitle;

  /// No description provided for @statsOverviewChartTitle.
  ///
  /// In fa, this message translates to:
  /// **'روند ۷ روز اخیر'**
  String get statsOverviewChartTitle;

  /// No description provided for @statsViewFull.
  ///
  /// In fa, this message translates to:
  /// **'آمار کامل'**
  String get statsViewFull;

  /// No description provided for @statsTasksLegend.
  ///
  /// In fa, this message translates to:
  /// **'کارها'**
  String get statsTasksLegend;

  /// No description provided for @statsHabitsLegend.
  ///
  /// In fa, this message translates to:
  /// **'عادت‌ها'**
  String get statsHabitsLegend;

  /// No description provided for @statsHabitConsistency.
  ///
  /// In fa, this message translates to:
  /// **'ثبات عادت‌ها'**
  String get statsHabitConsistency;

  /// No description provided for @statsPeakDayTitle.
  ///
  /// In fa, this message translates to:
  /// **'اوج عملکرد'**
  String get statsPeakDayTitle;

  /// No description provided for @statsHabitsBreakdownTitle.
  ///
  /// In fa, this message translates to:
  /// **'روند عادت‌های روزانه (۷ روز اخیر)'**
  String get statsHabitsBreakdownTitle;

  /// No description provided for @statsRecentHistoryTitle.
  ///
  /// In fa, this message translates to:
  /// **'سوابق کارهای انجام‌شده'**
  String get statsRecentHistoryTitle;

  /// No description provided for @statsNoHabitsYet.
  ///
  /// In fa, this message translates to:
  /// **'هنوز عادتی ثبت نشده است.'**
  String get statsNoHabitsYet;

  /// No description provided for @statsNoCompletedHistory.
  ///
  /// In fa, this message translates to:
  /// **'هنوز کار انجام‌شده‌ای ثبت نشده است.'**
  String get statsNoCompletedHistory;

  /// No description provided for @securitySectionTitle.
  ///
  /// In fa, this message translates to:
  /// **'امنیت و قفل برنامه'**
  String get securitySectionTitle;

  /// No description provided for @biometricUnlockTitle.
  ///
  /// In fa, this message translates to:
  /// **'ورود با اثر انگشت / چهره'**
  String get biometricUnlockTitle;

  /// No description provided for @biometricUnlockSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'در کنار پین برای باز کردن سریع‌تر'**
  String get biometricUnlockSubtitle;

  /// No description provided for @changePinTitle.
  ///
  /// In fa, this message translates to:
  /// **'تنظیم یا تغییر پین ۴ رقمی'**
  String get changePinTitle;

  /// No description provided for @changePinSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'رمز جایگزین برای مواقع عدم کارکرد اثر انگشت'**
  String get changePinSubtitle;

  /// No description provided for @lockSessionTitle.
  ///
  /// In fa, this message translates to:
  /// **'مدت اعتبار نشست قفل'**
  String get lockSessionTitle;

  /// No description provided for @lockSessionPerLaunch.
  ///
  /// In fa, this message translates to:
  /// **'هر سشن (یک‌بار)'**
  String get lockSessionPerLaunch;

  /// No description provided for @lockSessionFiveMin.
  ///
  /// In fa, this message translates to:
  /// **'بعد از ۵ دقیقه'**
  String get lockSessionFiveMin;

  /// No description provided for @lockSessionImmediate.
  ///
  /// In fa, this message translates to:
  /// **'بلافاصله'**
  String get lockSessionImmediate;

  /// No description provided for @onboardingSkip.
  ///
  /// In fa, this message translates to:
  /// **'رد کردن'**
  String get onboardingSkip;

  /// No description provided for @onboardingCtaFirst.
  ///
  /// In fa, this message translates to:
  /// **'بزن بریم'**
  String get onboardingCtaFirst;

  /// No description provided for @onboardingNext.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In fa, this message translates to:
  /// **'شروع با دم‌چین'**
  String get onboardingStart;

  /// No description provided for @onboardingReplayTitle.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده مجدد راهنمای شروع'**
  String get onboardingReplayTitle;

  /// No description provided for @onboarding1Badge.
  ///
  /// In fa, this message translates to:
  /// **'برنامه‌ریزی هوشمند'**
  String get onboarding1Badge;

  /// No description provided for @onboarding1Title.
  ///
  /// In fa, this message translates to:
  /// **'به دم‌چین خوش اومدی؛ روزت رو بچین!'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Desc.
  ///
  /// In fa, this message translates to:
  /// **'کارهات رو فقط لیست نکن؛ با ۳ اولویت برتر و جدول ساعتی، برای هر لحظه از روزت جای مشخصی بچین تا ذهنت سبک و آروم بمونه.'**
  String get onboarding1Desc;

  /// No description provided for @onboarding2Badge.
  ///
  /// In fa, this message translates to:
  /// **'پومودورو و آرامش'**
  String get onboarding2Badge;

  /// No description provided for @onboarding2Title.
  ///
  /// In fa, this message translates to:
  /// **'با آرامش، غرقِ کارت شو'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Desc.
  ///
  /// In fa, this message translates to:
  /// **'هر کار رو مستقیم به تایمر پومودورو وصل کن، موسیقی آرامش‌بخش رو روشن بذار و بدون حواس‌پرتی، کارهای مهمت رو یکی‌یکی تموم کن.'**
  String get onboarding2Desc;

  /// No description provided for @onboarding3Badge.
  ///
  /// In fa, this message translates to:
  /// **'فضاها و عادت‌ها'**
  String get onboarding3Badge;

  /// No description provided for @onboarding3Title.
  ///
  /// In fa, this message translates to:
  /// **'قدم‌های کوچیک، تغییرهای بزرگ'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Desc.
  ///
  /// In fa, this message translates to:
  /// **'کار، مطالعه، سلامت و زندگی شخصی رو در فضاهای جداگانه مرتب کن و با ردیاب هفتگی عادت‌ها، زنجیره موفقیتت رو هر روز زنده نگه دار.'**
  String get onboarding3Desc;

  /// No description provided for @onboarding4Badge.
  ///
  /// In fa, this message translates to:
  /// **'آفلاین و امن'**
  String get onboarding4Badge;

  /// No description provided for @onboarding4Title.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعاتت، فقط مالِ خودته'**
  String get onboarding4Title;

  /// No description provided for @onboarding4Desc.
  ///
  /// In fa, this message translates to:
  /// **'بدون نیاز به اینترنت و ثبت‌نام؛ همه‌چیز فقط روی گوشی خودت ذخیره می‌شه. با قفل اثر انگشت و پشتیبان محلی، همیشه خیالت راحته.'**
  String get onboarding4Desc;

  /// No description provided for @onboardingQuickLang.
  ///
  /// In fa, this message translates to:
  /// **'زبان'**
  String get onboardingQuickLang;

  /// No description provided for @onboardingLangFa.
  ///
  /// In fa, this message translates to:
  /// **'فارسی (شمسی)'**
  String get onboardingLangFa;

  /// No description provided for @onboardingLangEn.
  ///
  /// In fa, this message translates to:
  /// **'English'**
  String get onboardingLangEn;

  /// No description provided for @onboardingQuickTheme.
  ///
  /// In fa, this message translates to:
  /// **'ظاهر'**
  String get onboardingQuickTheme;

  /// No description provided for @onboardingThemeLight.
  ///
  /// In fa, this message translates to:
  /// **'روشن دوگانه'**
  String get onboardingThemeLight;

  /// No description provided for @onboardingThemeDark.
  ///
  /// In fa, this message translates to:
  /// **'تاریک نیمه‌شب'**
  String get onboardingThemeDark;

  /// No description provided for @copyTaskTooltip.
  ///
  /// In fa, this message translates to:
  /// **'کپی و تکثیر کار'**
  String get copyTaskTooltip;

  /// No description provided for @copySheetTitle.
  ///
  /// In fa, this message translates to:
  /// **'کپی و تکثیر کار'**
  String get copySheetTitle;

  /// No description provided for @copyDuplicateSameDayTitle.
  ///
  /// In fa, this message translates to:
  /// **'ساخت نسخه جدید در همین روز'**
  String get copyDuplicateSameDayTitle;

  /// No description provided for @copyDuplicateSameDaySubtitle.
  ///
  /// In fa, this message translates to:
  /// **'کار و زیرکارها با وضعیت فعال تکثیر می‌شوند'**
  String get copyDuplicateSameDaySubtitle;

  /// No description provided for @copyDuplicateTomorrowTitle.
  ///
  /// In fa, this message translates to:
  /// **'کپی برای برنامه فردا'**
  String get copyDuplicateTomorrowTitle;

  /// No description provided for @copyDuplicateTomorrowSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'ساخت نسخه تازه برای روز بعد با حفظ جزئیات'**
  String get copyDuplicateTomorrowSubtitle;

  /// No description provided for @copyClipboardTitle.
  ///
  /// In fa, this message translates to:
  /// **'کپی متن کار در کلیپ‌بورد'**
  String get copyClipboardTitle;

  /// No description provided for @copyClipboardSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'کپی عنوان، توضیحات و لیست زیرکارها برای ارسال یا یادداشت'**
  String get copyClipboardSubtitle;

  /// No description provided for @copyClipboardSuccess.
  ///
  /// In fa, this message translates to:
  /// **'متن کار «{title}» در کلیپ‌بورد کپی شد'**
  String copyClipboardSuccess(String title);

  /// No description provided for @permissionsDialogTitle.
  ///
  /// In fa, this message translates to:
  /// **'دسترسی‌های مورد نیاز دم‌چین'**
  String get permissionsDialogTitle;

  /// No description provided for @permissionsDialogSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'برای اینکه یادآورها دقیق و بدون تاخیر به دستتان برسند، هر دسترسی به این دلیل لازم است:'**
  String get permissionsDialogSubtitle;

  /// No description provided for @permNotificationsTitle.
  ///
  /// In fa, this message translates to:
  /// **'ارسال اعلان یادآورها'**
  String get permNotificationsTitle;

  /// No description provided for @permNotificationsReason.
  ///
  /// In fa, this message translates to:
  /// **'برای نمایش هشدار کارهای زمان‌بندی‌شده، حتی زمانی که برنامه بسته یا در پس‌زمینه است.'**
  String get permNotificationsReason;

  /// No description provided for @permExactAlarmsTitle.
  ///
  /// In fa, this message translates to:
  /// **'زمان‌بندی دقیق سر ساعت'**
  String get permExactAlarmsTitle;

  /// No description provided for @permExactAlarmsReason.
  ///
  /// In fa, this message translates to:
  /// **'برای به صدا درآمدن یادآور دقیقاً در دقیقه انتخاب‌شده بدون تاخیر سیستم‌عامل.'**
  String get permExactAlarmsReason;

  /// No description provided for @permBiometricsTitle.
  ///
  /// In fa, this message translates to:
  /// **'اثر انگشت و چهره (اختیاری)'**
  String get permBiometricsTitle;

  /// No description provided for @permBiometricsReason.
  ///
  /// In fa, this message translates to:
  /// **'تنها در صورت فعال کردن قفل برنامه در تنظیمات، برای ورود سریع‌تر کنار پین ۴ رقمی کاربرد دارد.'**
  String get permBiometricsReason;

  /// No description provided for @permStatusGranted.
  ///
  /// In fa, this message translates to:
  /// **'فعال'**
  String get permStatusGranted;

  /// No description provided for @permissionsAllowCta.
  ///
  /// In fa, this message translates to:
  /// **'تایید و فعال‌سازی'**
  String get permissionsAllowCta;

  /// No description provided for @permissionsNotNow.
  ///
  /// In fa, this message translates to:
  /// **'فعلاً نه'**
  String get permissionsNotNow;

  /// No description provided for @permManageSettingTitle.
  ///
  /// In fa, this message translates to:
  /// **'مجوزهای اعلان و زمان‌بندی'**
  String get permManageSettingTitle;

  /// No description provided for @permManageSettingSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده دلیل و فعال‌سازی دسترسی‌های مورد نیاز'**
  String get permManageSettingSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
