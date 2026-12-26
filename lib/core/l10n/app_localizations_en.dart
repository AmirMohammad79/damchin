// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Damchin';

  @override
  String get statusOffline => 'Offline';

  @override
  String get onDeviceOnly => 'Stored on device';

  @override
  String get storedLocally => 'Stored on device';

  @override
  String get hundredPercentOnDevice => '100% Offline & On-Device';

  @override
  String get navToday => 'Today';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navFocus => 'Focus';

  @override
  String get navSpaces => 'Spaces';

  @override
  String get navVault => 'Settings';

  @override
  String get todayTitle => 'Today';

  @override
  String get todaySearchHint => 'Search tasks and notes...';

  @override
  String todayCompletedSummary(String done, String total) {
    return '$done of $total tasks done';
  }

  @override
  String todayPlannedDuration(String hours, String minutes) {
    return '${hours}h ${minutes}m planned for today';
  }

  @override
  String streakDays(String count) {
    return '$count days';
  }

  @override
  String get topThreePriorities => 'Top Priorities Today';

  @override
  String get groupMorning => 'Morning';

  @override
  String get groupAfternoon => 'Afternoon';

  @override
  String get groupEvening => 'Evening';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityUrgent => 'Urgent';

  @override
  String get badgeRoutine => 'Routine';

  @override
  String get repeatDaily => 'Repeats daily';

  @override
  String subtasksProgress(String done, String total) {
    return '$done/$total subtasks';
  }

  @override
  String durationMinutesShort(String minutes) {
    return '${minutes}m';
  }

  @override
  String completedAtTime(String time) {
    return 'Done at $time';
  }

  @override
  String get taskTitleHint => 'What do you want to get done?';

  @override
  String get taskNoteHint => 'Add notes or details...';

  @override
  String get taskTitleLabel => 'Task Title';

  @override
  String get taskNoteLabel => 'Description';

  @override
  String get taskProgressLabel => 'Overall Progress';

  @override
  String get editTaskButton => 'Edit Task';

  @override
  String get markDoneButton => 'Complete Task';

  @override
  String get markUndoneButton => 'Reopen Task';

  @override
  String get noSubtasksMessage => 'No subtasks added for this task.';

  @override
  String subtasksHeader(String count) {
    return 'Subtasks ($count)';
  }

  @override
  String subtasksDoneOfTotal(String done, String total) {
    return '$done of $total done';
  }

  @override
  String get addSubtask => 'Add subtask';

  @override
  String get scheduleAndAlarm => 'Schedule & Reminder';

  @override
  String alarmPrefix(String time) {
    return 'Reminder: $time';
  }

  @override
  String snoozePrefix(String minutes) {
    return 'Snooze: ${minutes}m';
  }

  @override
  String durationPrefix(String minutes) {
    return 'Duration: ${minutes}m';
  }

  @override
  String get priorityLabel => 'Priority';

  @override
  String get spaceCategoryLabel => 'Space & Category';

  @override
  String get pinToTopThree => 'Pin to Top 3';

  @override
  String get linkToPomodoro => 'Link to Pomodoro';

  @override
  String get saveOnDevice => 'Save Task';

  @override
  String get calendarMonthView => 'Month';

  @override
  String get calendarWeekView => 'Week';

  @override
  String calendarInboxButton(String count) {
    return '+ Inbox ($count)';
  }

  @override
  String get hourlyScheduleTitle => 'Today\'s Hourly Schedule';

  @override
  String get unscheduledDragTitle => 'Unscheduled • Drag or tap to schedule';

  @override
  String itemsCount(String count) {
    return '$count items';
  }

  @override
  String get focusTitle => 'Deep Focus';

  @override
  String get focusLocalBadge => 'Pomodoro';

  @override
  String get presetClassic => '25/5 Classic';

  @override
  String get presetDeep => '50/10 Deep';

  @override
  String get presetFreeflow => 'Free Flow';

  @override
  String get linkedTaskLabel => 'Linked Task';

  @override
  String get changeTask => 'Change';

  @override
  String get toggleRainSound => 'Calming Music';

  @override
  String get toggleHaptic => 'Haptic Pulse';

  @override
  String get toggleKeepAwake => 'Keep Screen On';

  @override
  String focusSessionProgress(String current, String total) {
    return 'Focus session $current of $total';
  }

  @override
  String get spacesHabitsTitle => 'Spaces & Habits';

  @override
  String spacesSummary(String spaces, String habits) {
    return '$spaces spaces • $habits active habits';
  }

  @override
  String get newButton => '+ New';

  @override
  String get spaceInbox => 'Inbox';

  @override
  String get spaceWork => 'Work';

  @override
  String get spaceStudy => 'Study';

  @override
  String get spaceHealth => 'Health';

  @override
  String get spacePersonal => 'Personal';

  @override
  String get spaceArchive => 'Archive';

  @override
  String tasksCount(String count) {
    return '$count tasks';
  }

  @override
  String archivedCount(String count) {
    return '$count completed';
  }

  @override
  String get dailyHabitsTitle => 'Daily Habits';

  @override
  String get currentWeek => 'This week';

  @override
  String get templateMorningPower => 'Power Morning';

  @override
  String get templateNightCalm => 'Evening Wind-down';

  @override
  String get vaultTitle => 'Settings & Security';

  @override
  String get weeklyCompletion => 'Task Completion';

  @override
  String get totalFocusTime => 'Total Focus Time';

  @override
  String get weeklyProductivityTitle => 'Weekly Activity';

  @override
  String peakDayLabel(String day) {
    return 'Peak: $day';
  }

  @override
  String get timeBySpaceTitle => 'Time by Space';

  @override
  String get exportBackupTitle => 'Export Backup';

  @override
  String lastSavedSubtitle(String time) {
    return 'Last backup: $time';
  }

  @override
  String get restoreBackupTitle => 'Restore Backup';

  @override
  String get restoreBackupSubtitle => 'Import tasks and stats from file';

  @override
  String get appLockTitle => 'App Lock';

  @override
  String get appLockSubtitle => 'PIN, fingerprint, or face unlock';

  @override
  String get localAlarmsTitle => 'Reminders & Notifications';

  @override
  String get localAlarmsSubtitle => 'Notify on scheduled tasks';

  @override
  String get deviceStorageTitle => 'On-Device Data Size';

  @override
  String get settingsAppearanceTitle => 'Appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'Follow System';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get languageFa => 'فارسی (Jalali Calendar)';

  @override
  String get languageEn => 'English (Gregorian)';

  @override
  String get filtersTitle => 'Filter Today\'s Tasks';

  @override
  String get filtersTooltip => 'Filters';

  @override
  String get filtersResetAll => 'Reset Filters';

  @override
  String filtersShowCount(String count) {
    return 'Show $count tasks';
  }

  @override
  String get filterSectionStatus => 'Task Status';

  @override
  String get filterSectionPriority => 'Priority';

  @override
  String get filterSectionSpace => 'Space & Category';

  @override
  String get filterAll => 'All';

  @override
  String get filterRemaining => 'Remaining';

  @override
  String get filterCompleted => 'Completed';

  @override
  String get filterRoutine => 'Routines';

  @override
  String get filterWithReminder => 'Has Reminder';

  @override
  String get filterAllPriorities => 'All Priorities';

  @override
  String get filterAllSpaces => 'All Spaces';

  @override
  String get filterEmptyResults => 'No tasks match the selected filters';

  @override
  String get statsButtonTooltip => 'Stats & History';

  @override
  String get statsScreenTitle => 'Analytics & History';

  @override
  String get statsOverviewChartTitle => 'Last 7 Days Pulse';

  @override
  String get statsViewFull => 'Full Stats';

  @override
  String get statsTasksLegend => 'Tasks';

  @override
  String get statsHabitsLegend => 'Habits';

  @override
  String get statsHabitConsistency => 'Habit Consistency';

  @override
  String get statsPeakDayTitle => 'Peak Day';

  @override
  String get statsHabitsBreakdownTitle => 'Habit Consistency (Last 7 Days)';

  @override
  String get statsRecentHistoryTitle => 'Completed Task History';

  @override
  String get statsNoHabitsYet => 'No habits tracked yet.';

  @override
  String get statsNoCompletedHistory => 'No completed tasks recorded yet.';

  @override
  String get securitySectionTitle => 'Security & App Lock';

  @override
  String get biometricUnlockTitle => 'Biometric Unlock';

  @override
  String get biometricUnlockSubtitle => 'Use fingerprint or face alongside PIN';

  @override
  String get changePinTitle => 'Set or Change 4-Digit PIN';

  @override
  String get changePinSubtitle => 'Backup PIN when biometrics are unavailable';

  @override
  String get lockSessionTitle => 'When to Re-Lock App';

  @override
  String get lockSessionPerLaunch => 'On App Close';

  @override
  String get lockSessionFiveMin => 'After 5 min';

  @override
  String get lockSessionImmediate => 'Every Exit';

  @override
  String get lockTimingDescPerLaunch =>
      'Stays unlocked while open; locks again only when you close and reopen the app.';

  @override
  String get lockTimingDescFiveMin =>
      'Re-locks when you return after being away for 5 minutes or more.';

  @override
  String get lockTimingDescImmediate =>
      'Re-locks immediately every time you leave and return to the app.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingCtaFirst => 'Let\'s Go';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Start Using Damchin';

  @override
  String get onboardingReplayTitle => 'Replay Welcome Guide';

  @override
  String get onboarding1Badge => 'Smart Daily Flow';

  @override
  String get onboarding1Title => 'Welcome to Damchin — Shape Your Day';

  @override
  String get onboarding1Desc =>
      'Don\'t just list tasks—pick your top 3 priorities and place them on your hourly timeline for a calmer, clearer day.';

  @override
  String get onboarding2Badge => 'Deep Focus & Calm';

  @override
  String get onboarding2Title => 'Sink Into Deep Focus';

  @override
  String get onboarding2Desc =>
      'Link any task to Pomodoro, turn on calming offline music, and finish what matters without distractions.';

  @override
  String get onboarding3Badge => 'Spaces & Habits';

  @override
  String get onboarding3Title => 'Small Steps, Lasting Habits';

  @override
  String get onboarding3Desc =>
      'Organize work, study, health, and personal life in dedicated spaces—and keep your weekly habit streaks alive.';

  @override
  String get onboarding4Badge => 'Offline & Private';

  @override
  String get onboarding4Title => 'Your Data Stays Yours';

  @override
  String get onboarding4Desc =>
      'No cloud, no sign-up—everything stays right on your device, protected by biometric lock and local backups.';

  @override
  String get onboardingQuickLang => 'Language';

  @override
  String get onboardingLangFa => 'Persian (Jalali)';

  @override
  String get onboardingLangEn => 'English';

  @override
  String get onboardingQuickTheme => 'Theme';

  @override
  String get onboardingThemeLight => 'Dual Light';

  @override
  String get onboardingThemeDark => 'Midnight Dark';

  @override
  String get permissionsDialogTitle => 'Required App Permissions';

  @override
  String get permissionsDialogSubtitle =>
      'Damchin asks only for essential permissions for these clear reasons:';

  @override
  String get permNotificationsTitle => 'Notifications & Reminders';

  @override
  String get permNotificationsReason =>
      'Needed to deliver scheduled task alerts even when the app is closed or in the background.';

  @override
  String get permExactAlarmsTitle => 'Exact-Time Alarms';

  @override
  String get permExactAlarmsReason =>
      'Allows reminders to ring at the exact minute you scheduled without OS battery delays.';

  @override
  String get permBiometricsTitle => 'Biometric Unlock (Optional)';

  @override
  String get permBiometricsReason =>
      'Used only if you enable App Lock in Settings, as a fast shortcut alongside your 4-digit PIN.';

  @override
  String get permStatusGranted => 'Granted';

  @override
  String get permissionsAllowCta => 'Allow Permissions';

  @override
  String get permissionsNotNow => 'Not Now';

  @override
  String get permManageSettingTitle => 'App Permissions';

  @override
  String get permManageSettingSubtitle =>
      'Review reasons and enable reminder permissions';

  @override
  String get tomorrowLabel => 'Tomorrow';

  @override
  String get dayAfterTomorrowLabel => 'Day After';

  @override
  String get upcomingTabLabel => 'Upcoming';

  @override
  String get upcomingHeaderTitle => 'Upcoming Schedule';

  @override
  String upcomingDaysOverviewSummary(String tasks, String days) {
    return '$tasks tasks across $days upcoming days';
  }

  @override
  String dayPlannedDuration(String hours, String minutes) {
    return '${hours}h ${minutes}m planned';
  }

  @override
  String topPrioritiesForDay(String day) {
    return 'Top Priorities • $day';
  }

  @override
  String get topUpcomingPriorities => 'Top Upcoming Priorities';

  @override
  String get backToToday => 'Today';

  @override
  String get emptyDayTitle => 'Nothing scheduled for this day yet';

  @override
  String get emptyUpcomingTitle => 'No upcoming tasks scheduled yet';

  @override
  String get addForThisDay => 'Add task for this day';

  @override
  String get overdueBadge => 'Overdue';

  @override
  String get moveToToday => 'Move to Today';

  @override
  String get moveToTomorrow => 'Move to Tomorrow';

  @override
  String get quickMoveLabel => 'Quick Reschedule';

  @override
  String inDaysCount(String days) {
    return 'In $days days';
  }

  @override
  String get statsLast7DaysBadge => 'Last 7 Days';

  @override
  String get statsAll7DaysChip => 'All 7 Days';

  @override
  String get statsYesterdayLabel => 'Yesterday';

  @override
  String get statsNoCompleted7Days =>
      'No completed tasks recorded in the last 7 days.';

  @override
  String statsTotalRecordedArchive(String count) {
    return 'Full recorded archive: $count completed tasks';
  }

  @override
  String get statsDownloadPdfCta => 'Download Behavioral PDF';

  @override
  String get statsDownloadPdfSubtitle =>
      'Includes complete history and progress analysis charts';

  @override
  String get statsDownloadPdfTooltip => 'Export PDF Report';

  @override
  String get statsPdfGenerating => 'Generating PDF...';

  @override
  String get statsPdfSavedSuccess => 'PDF activity report saved successfully';

  @override
  String get statsPdfShareAction => 'Share / Open';

  @override
  String get focusPomodoroSubtitle => 'Timeboxing with the Pomodoro Technique';

  @override
  String get pomodoroGuideTooltip => 'About Pomodoro';

  @override
  String get pomodoroIntroBadge => 'Why Pomodoro?';

  @override
  String get pomodoroIntroTitle => 'What Is the Pomodoro Technique?';

  @override
  String get pomodoroIntroDesc =>
      'Split deep work into focused 25-minute sprints followed by 5-minute breaks—helping your mind stay sharp, energized, and free of distractions.';

  @override
  String get pomodoroBenefit1Title => 'Beat Procrastination';

  @override
  String get pomodoroBenefit1Desc =>
      'Committing to just 25 minutes makes starting any big task effortless.';

  @override
  String get pomodoroBenefit2Title => 'Distraction-Free Focus';

  @override
  String get pomodoroBenefit2Desc =>
      'Timeboxed sprints guard your attention against interruptions.';

  @override
  String get pomodoroBenefit3Title => 'Sustainable Energy';

  @override
  String get pomodoroBenefit3Desc =>
      'Regular short breaks keep mental fatigue away all day long.';

  @override
  String get pomodoroStep1 => '1. Pick a task';

  @override
  String get pomodoroStep2 => '2. Focus 25m';

  @override
  String get pomodoroStep3 => '3. Break 5m';

  @override
  String get lockUnlockPreferenceTitle => 'Unlock Screen Behavior';

  @override
  String get lockUnlockChooseOnScreen => 'Choose (PIN or Biometric)';

  @override
  String get lockUnlockAutoBiometric => 'Auto Biometric Prompt';

  @override
  String get tourReplayTitle => 'Quick Tour of App Sections';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourPrev => 'Back';

  @override
  String get tourNext => 'Next';

  @override
  String get tourFinish => 'Let\'s Go!';

  @override
  String tourStepBadge(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String get tour1Title => 'Shape Today Without the Overwhelm';

  @override
  String get tour1Desc =>
      'Your Home view keeps today, tomorrow, and upcoming days together—switch dates with one tap at the top so tomorrow never catches you off guard.';

  @override
  String get tour1Goal =>
      'How to use: Tap any task to check off subtasks inside its popup, and tap the + button whenever a new task comes to mind.';

  @override
  String get tour2Title => 'Give Every Hour a Clear Purpose';

  @override
  String get tour2Desc =>
      'A to-do list isn\'t enough on its own. Switch between Week and Month views and place tasks right onto your hourly timeline.';

  @override
  String get tour2Goal =>
      'How to use: Pick any unscheduled task at the bottom and snap it straight to a free hour in your day.';

  @override
  String get tour3Title => 'Press Play & Sink Into Deep Flow';

  @override
  String get tour3Desc =>
      'Link any task to your Pomodoro timer, turn on soothing offline music, and work in calm sprints with short breaks that keep energy high.';

  @override
  String get tour3Goal =>
      'How to use: Filter your 1, 3, or 7-day focus log right below the timer and export an analytical Focus PDF anytime.';

  @override
  String get tour4Title => 'Organize Life & Keep Streaks Alive';

  @override
  String get tour4Desc =>
      'Separate work, study, health, and personal life into clean spaces, and check off daily habits to watch your streak flame grow.';

  @override
  String get tour4Goal =>
      'How to use: Tap the 7-day habit circles—even if you haven\'t checked today yet, yesterday\'s streak stays safe until midnight!';

  @override
  String get tour5Title => 'See Your Growth, Stay 100% Private';

  @override
  String get tour5Desc =>
      'Tap the chart icon on Home to inspect 7-day analytics and export polished PDF reports—everything stays offline right on your phone.';

  @override
  String get tour5Goal =>
      'How to use: Add a PIN or Fingerprint lock and create local JSON backups anytime from Settings.';

  @override
  String get focusHistoryTitle => '7-Day Focus History';

  @override
  String get focusHistoryRange1d => 'Past Day';

  @override
  String get focusHistoryRange3d => 'Past 3 Days';

  @override
  String get focusHistoryRange7d => 'Past Week';

  @override
  String get focusHistoryEmpty =>
      'No focus sessions recorded in this period yet.';

  @override
  String focusHistorySessionsCount(String count) {
    return '$count sessions';
  }

  @override
  String focusHistoryAllTimeSummary(String days, String sessions) {
    return 'All-time Pomodoro archive: $days active days • $sessions sessions';
  }

  @override
  String get focusDownloadPdfCta => 'Download Focus PDF Report';

  @override
  String get focusDownloadPdfSubtitle =>
      'Includes all recorded focus days and analytical charts';

  @override
  String get focusPdfSavedSuccess =>
      'Focus analytics PDF report saved successfully';

  @override
  String get focusFreeSessionTitle => 'Pomodoro Focus Sprint';

  @override
  String statsCompletedOfTotal(String done, String total) {
    return '$done of $total tasks';
  }

  @override
  String statsRatioShort(String done, String total) {
    return '$done of $total';
  }

  @override
  String get alarmOffLabel => 'Off';

  @override
  String get alarmTurnOffTooltip => 'Turn off reminder';

  @override
  String get durationTitle => 'Planned Duration';

  @override
  String durationLabel(String duration) {
    return 'Duration: $duration';
  }

  @override
  String get hoursUnit => 'Hours';

  @override
  String get minutesUnit => 'Minutes';

  @override
  String get presetCustom => 'Custom';

  @override
  String get focusCustomTitle => 'Customize Focus Timer';

  @override
  String get focusWorkDurationLabel => 'Focus Duration (Hours & Minutes)';

  @override
  String get focusBreakDurationLabel => 'Break Duration (Minutes)';

  @override
  String get focusUnlinkTask => 'Detach task from timer';

  @override
  String get applyLabel => 'Apply';

  @override
  String get focusModePomodoro => 'Pomodoro Technique';

  @override
  String get focusModeCustom => 'Custom Timer';

  @override
  String get focusBreakOffLabel => 'No break';

  @override
  String get focusEditCustomButton => 'Set Hours & Min';
}
