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
  String get localAttachment => 'Attach file';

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
  String get lockSessionTitle => 'Lock Session Behavior';

  @override
  String get lockSessionPerLaunch => 'Per Session';

  @override
  String get lockSessionFiveMin => 'After 5 min';

  @override
  String get lockSessionImmediate => 'Immediate';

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
  String get copyTaskTooltip => 'Copy & Duplicate Task';

  @override
  String get copySheetTitle => 'Copy & Duplicate Task';

  @override
  String get copyDuplicateSameDayTitle => 'Duplicate for Same Day';

  @override
  String get copyDuplicateSameDaySubtitle =>
      'Creates an active copy with unchecked subtasks';

  @override
  String get copyDuplicateTomorrowTitle => 'Copy to Tomorrow';

  @override
  String get copyDuplicateTomorrowSubtitle =>
      'Creates a fresh copy scheduled for tomorrow';

  @override
  String get copyClipboardTitle => 'Copy Task Text to Clipboard';

  @override
  String get copyClipboardSubtitle =>
      'Copies title, notes, and subtasks as plain text';

  @override
  String copyClipboardSuccess(String title) {
    return 'Copied \"$title\" to clipboard';
  }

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
}
