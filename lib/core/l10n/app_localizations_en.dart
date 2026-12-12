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
  String get toggleRainSound => 'Rain Sound';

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
  String get vaultTitle => 'Stats & Settings';

  @override
  String get weeklyCompletion => 'Weekly Completion';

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
}
