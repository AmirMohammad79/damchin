import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../database/damchin_database.dart';

@pragma('vm:entry-point')
Future<void> damchinBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalAlarmService().handleNotificationResponse(response);
}

class AlarmNotificationPayload {
  final String taskId;
  final String title;
  final String body;
  final int snoozeMinutes;
  final bool isPersian;

  const AlarmNotificationPayload({
    required this.taskId,
    required this.title,
    required this.body,
    required this.snoozeMinutes,
    required this.isPersian,
  });

  String encode() => jsonEncode(<String, dynamic>{
        'taskId': taskId,
        'title': title,
        'body': body,
        'snoozeMinutes': snoozeMinutes,
        'isPersian': isPersian,
      });

  static AlarmNotificationPayload? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final taskId = decoded['taskId']?.toString().trim() ?? '';
        if (taskId.isEmpty) return null;
        final isPersian = decoded['isPersian'] is bool
            ? decoded['isPersian'] as bool
            : true;
        final rawSnooze = decoded['snoozeMinutes'];
        final snoozeMinutes = rawSnooze is num
            ? rawSnooze.toInt().clamp(1, 240)
            : 10;
        final rawTitle = decoded['title']?.toString().trim() ?? '';
        final title = rawTitle.isNotEmpty
            ? rawTitle
            : (isPersian ? 'یادآور دم‌چین' : 'Damchin Reminder');
        final body = decoded['body']?.toString() ?? '';
        return AlarmNotificationPayload(
          taskId: taskId,
          title: title,
          body: body,
          snoozeMinutes: snoozeMinutes,
          isPersian: isPersian,
        );
      }
    } catch (_) {
      // Legacy plain taskId payload fallback below.
    }
    return AlarmNotificationPayload(
      taskId: raw.trim(),
      title: 'یادآور دم‌چین',
      body: '',
      snoozeMinutes: 10,
      isPersian: true,
    );
  }
}

enum AlarmScheduleFailureReason {
  notificationsDenied,
  timeInPast,
  alarmsDisabled,
  unsupportedOrFailed,
}

class AlarmScheduleResult {
  final bool scheduled;
  final bool usedExactAlarm;
  final AlarmScheduleFailureReason? failureReason;

  const AlarmScheduleResult({
    required this.scheduled,
    this.usedExactAlarm = true,
    this.failureReason,
  });
}

class AlarmPermissionStatus {
  final bool platformSupported;
  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  const AlarmPermissionStatus({
    required this.platformSupported,
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  bool get allGranted => notificationsGranted && exactAlarmsGranted;
  bool get shouldPromptAtStartup => platformSupported && !allGranted;
}

class LocalAlarmService {
  static const String channelId = 'damchin_local_alarms';
  static const String channelName = 'Damchin Reminders';
  static const String channelDescription =
      'Scheduled task alarms and background reminders';
  static const String snoozePrimaryActionId = 'damchin_snooze_primary';
  static const String snoozeAltActionId = 'damchin_snooze_alt';
  static const int _testNotifId = 999001;
  static const List<int> _satMonWedWeekdays = <int>[
    DateTime.saturday,
    DateTime.monday,
    DateTime.wednesday,
  ];

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _timeZoneInitialized = false;
  Future<void>? _initializing;

  LocalAlarmService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Deterministic snooze notification ID separate from repeating task alarms.
  static int snoozeNotificationId(String taskId) =>
      stableNotificationId('$taskId#snooze');

  static const List<String> _faOneShotBodies = <String>[
    'وقتشه این کار رو با تمرکز و خیال راحت تیک بزنی ✨',
    'یک قدم کوچیک کافیه؛ همین الان دست‌به‌کار شو! 🚀',
    'نوبت این کار رسیده؛ چند دقیقه تمرکز کل روزت رو می‌سازه 🌱',
    'الان بهترین زمان برای انجامشه؛ بریم سراغش 💪',
    'وقت عمل رسید؛ قدم‌به‌قدم انجامش بده و از لیست خطش بزن ✅',
  ];

  static const List<String> _enOneShotBodies = <String>[
    'Time to check this one off with calm focus ✨',
    'Just one small step to start—you’ve got this! 🚀',
    'Your planned moment is here; let’s make it count 🌱',
    'Right on schedule—dive in and finish strong 💪',
    'Ready when you are; knock it out and clear your mind ✅',
  ];

  static const List<String> _faRepeatBodies = <String>[
    'زنجیره موفقیتت منتظرته! نوبت کار منظم امروزت رسیده 🔥',
    'تداومِ کوچیک، نتیجه‌های بزرگ می‌سازه؛ وقت انجامشه 🌟',
    'روال همیشگی امروزت شروع شد؛ ریتم رو زنده نگه دار ✨',
    'هر بار تکرار، یک قدم به هدفت نزدیک‌تر؛ بزن بریم 💫',
  ];

  static const List<String> _enRepeatBodies = <String>[
    'Keep your streak alive—it’s time for your routine 🔥',
    'Small consistent steps build big results; let’s go 🌟',
    'Your regular rhythm is up—stay in the flow ✨',
    'Another win for your habit chain today 💫',
  ];

  static const List<String> _faSnoozeBodies = <String>[
    'زمان تعویق تموم شد! الان وقت انجام این کاره ⏳✨',
    'یه یادآوری دوباره و مهربون تا یادت نره؛ بریم سراغش 💪',
    'فرصت استراحت تموم شد؛ همین الان تیکش رو بزن و راحت شو 🚀',
  ];

  static const List<String> _enSnoozeBodies = <String>[
    'Snooze is up! Ready to tackle this one now? ⏳✨',
    'Gentle nudge—back on your radar so it doesn’t slip 💪',
    'Time’s up on the pause; knock it out right now 🚀',
  ];

  @visibleForTesting
  static String buildNotificationTitle(
    String rawTitle, {
    String repeatRule = 'none',
    bool isSnooze = false,
    bool isPersian = true,
  }) {
    final clean = rawTitle.trim().isNotEmpty
        ? rawTitle.trim()
        : (isPersian ? 'یادآور دم‌چین' : 'Damchin Reminder');
    if (isSnooze) {
      return isPersian ? '⏳ یادآور مجدد: $clean' : '⏳ Snoozed: $clean';
    }
    if (repeatRule == 'daily' || repeatRule == 'sat_mon_wed') {
      return '🔁 $clean';
    }
    return '⏰ $clean';
  }

  @visibleForTesting
  static String buildNotificationBody(
    String taskId,
    String rawNote, {
    String repeatRule = 'none',
    bool isSnooze = false,
    bool isPersian = true,
  }) {
    final cleanNote = rawNote.trim();
    if (cleanNote.isNotEmpty) {
      if (isSnooze) {
        return isPersian
            ? 'یادآور دوباره • $cleanNote'
            : 'Snoozed • $cleanNote';
      }
      return isPersian ? '📝 $cleanNote' : '📝 $cleanNote';
    }

    final seed = stableNotificationId(taskId);
    if (isSnooze) {
      final pool = isPersian ? _faSnoozeBodies : _enSnoozeBodies;
      return pool[seed % pool.length];
    }
    if (repeatRule == 'daily' || repeatRule == 'sat_mon_wed') {
      final pool = isPersian ? _faRepeatBodies : _enRepeatBodies;
      return pool[seed % pool.length];
    }
    final pool = isPersian ? _faOneShotBodies : _enOneShotBodies;
    return pool[seed % pool.length];
  }

  static int altSnoozeMinutes(int primaryMinutes) =>
      primaryMinutes == 30 ? 15 : 30;

  static String _formatLocalizedDigits(int value, {required bool isPersian}) {
    final raw = value.toString();
    if (!isPersian) return raw;
    const faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return raw.replaceAllMapped(
      RegExp(r'\d'),
      (match) => faDigits[int.parse(match[0]!)],
    );
  }

  /// Deterministic positive 31-bit notification ID across app restarts & AOT builds.
  static int stableNotificationId(String taskId) {
    var hash = 0x811c9dc5;
    for (final unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    final id = hash & 0x7FFFFFFF;
    return id == 0 ? 1 : id;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    return _initializing ??= _doInitialize();
  }

  void _ensureTimeZone() {
    if (_timeZoneInitialized) return;
    tz.initializeTimeZones();
    _configureLocalTimeZone();
    _timeZoneInitialized = true;
  }

  void _configureLocalTimeZone() {
    final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
    if (offsetMs == 12600000) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
        return;
      } catch (_) {}
    }
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == offsetMs) {
        tz.setLocalLocation(loc);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  Future<void> _doInitialize() async {
    try {
      _ensureTimeZone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: handleNotificationResponse,
        onDidReceiveBackgroundNotificationResponse:
            damchinBackgroundNotificationResponse,
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
      }

      _initialized = true;
    } catch (_) {
      // Ignore on unsupported platforms (e.g., unit tests without native channels).
    } finally {
      _initializing = null;
    }
  }

  /// Inspects OS notification & exact-alarm permission state without triggering prompts.
  Future<AlarmPermissionStatus> checkPermissionsStatus() async {
    try {
      await initialize();
      if (!_initialized) {
        return const AlarmPermissionStatus(
          platformSupported: false,
          notificationsGranted: false,
          exactAlarmsGranted: false,
        );
      }

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final notif = await androidPlugin.areNotificationsEnabled() ?? true;
        final exact = await androidPlugin.canScheduleExactNotifications() ?? true;
        return AlarmPermissionStatus(
          platformSupported: true,
          notificationsGranted: notif,
          exactAlarmsGranted: exact,
        );
      }

      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosPlugin != null) {
        final perms = await iosPlugin.checkPermissions();
        final granted = perms?.isEnabled ?? false;
        return AlarmPermissionStatus(
          platformSupported: true,
          notificationsGranted: granted,
          exactAlarmsGranted: true,
        );
      }

      return const AlarmPermissionStatus(
        platformSupported: false,
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    } catch (_) {
      return const AlarmPermissionStatus(
        platformSupported: false,
        notificationsGranted: false,
        exactAlarmsGranted: false,
      );
    }
  }

  /// Requests OS notification & exact-alarm permissions on Android 13+/14+ and iOS.
  Future<bool> ensurePermissions({bool requestExact = true}) async {
    try {
      await initialize();
      if (!_initialized) return false;

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        var enabled = await androidPlugin.areNotificationsEnabled() ?? true;
        if (!enabled) {
          enabled = await androidPlugin.requestNotificationsPermission() ?? false;
        }
        if (requestExact) {
          final canExact =
              await androidPlugin.canScheduleExactNotifications() ?? true;
          if (!canExact) {
            await androidPlugin.requestExactAlarmsPermission();
          }
        }
        return enabled;
      }

      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosPlugin != null) {
        final granted = await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  static DateTime? resolveNextAlarmTime(
    DateTime alarmTime, {
    required String repeatRule,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    if (repeatRule == 'daily') {
      var candidate = DateTime(
        reference.year,
        reference.month,
        reference.day,
        alarmTime.hour,
        alarmTime.minute,
      );
      if (!candidate.isAfter(reference)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      final alarmSlot = DateTime(
        alarmTime.year,
        alarmTime.month,
        alarmTime.day,
        alarmTime.hour,
        alarmTime.minute,
      );
      if (alarmSlot.isAfter(candidate)) {
        return alarmSlot;
      }
      return candidate;
    }
    if (repeatRule == 'sat_mon_wed') {
      final occurrences = resolveSatMonWedOccurrences(
        alarmTime,
        now: reference,
      );
      if (occurrences.isEmpty) return null;
      occurrences.sort();
      return occurrences.first;
    }
    if (!alarmTime.isAfter(reference)) return null;
    return alarmTime;
  }

  /// Resolves the next occurrence for each weekday of the Sat/Mon/Wed repeat rule.
  @visibleForTesting
  static List<DateTime> resolveSatMonWedOccurrences(
    DateTime alarmTime, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final alarmSlot = DateTime(
      alarmTime.year,
      alarmTime.month,
      alarmTime.day,
      alarmTime.hour,
      alarmTime.minute,
    );
    final baseline = alarmSlot.isAfter(reference) ? alarmSlot : reference;
    final startDay = DateTime(baseline.year, baseline.month, baseline.day);

    final results = <DateTime>[];
    for (final targetWeekday in _satMonWedWeekdays) {
      var daysAhead = (targetWeekday - startDay.weekday + 7) % 7;
      var candidate = DateTime(
        startDay.year,
        startDay.month,
        startDay.day + daysAhead,
        alarmTime.hour,
        alarmTime.minute,
      );
      if (!candidate.isAfter(reference) ||
          (alarmSlot.isAfter(reference) && candidate.isBefore(alarmSlot))) {
        candidate = candidate.add(const Duration(days: 7));
      }
      results.add(candidate);
    }
    return results;
  }

  static int _satMonWedNotificationId(String taskId, int weekday) {
    final suffix = switch (weekday) {
      DateTime.saturday => 'sat',
      DateTime.monday => 'mon',
      DateTime.wednesday => 'wed',
      _ => '$weekday',
    };
    return stableNotificationId('$taskId#$suffix');
  }

  NotificationDetails _buildDetails({
    String? body,
    int? snoozeMinutes,
    bool isPersian = true,
    bool includeSnoozeActions = false,
  }) {
    final actions = <AndroidNotificationAction>[];
    if (includeSnoozeActions) {
      final primaryMin = (snoozeMinutes ?? 10).clamp(1, 240);
      final altMin = altSnoozeMinutes(primaryMin);
      actions.addAll([
        AndroidNotificationAction(
          snoozePrimaryActionId,
          isPersian
              ? 'تعویق ${_formatLocalizedDigits(primaryMin, isPersian: true)} دقیقه'
              : 'Snooze ${primaryMin}m',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          snoozeAltActionId,
          isPersian
              ? 'تعویق ${_formatLocalizedDigits(altMin, isPersian: true)} دقیقه'
              : 'Snooze ${altMin}m',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ]);
    }

    final styleInfo = (body != null && body.trim().isNotEmpty)
        ? BigTextStyleInformation(body.trim())
        : null;

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
        styleInformation: styleInfo,
        actions: actions,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<bool> handleNotificationResponse(NotificationResponse response) async {
    final actionId = response.actionId;
    if (actionId != snoozePrimaryActionId && actionId != snoozeAltActionId) {
      return false;
    }
    final payload = AlarmNotificationPayload.tryParse(response.payload);
    if (payload == null) return false;

    final minutes = actionId == snoozeAltActionId
        ? altSnoozeMinutes(payload.snoozeMinutes)
        : payload.snoozeMinutes;

    return snoozeTaskAlarm(
      taskId: payload.taskId,
      title: payload.title,
      body: payload.body,
      snoozeMinutes: minutes,
      defaultTaskSnoozeMinutes: payload.snoozeMinutes,
      isPersian: payload.isPersian,
    );
  }

  Future<bool> scheduleTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required DateTime alarmTime,
    int snoozeMinutes = 10,
    String repeatRule = 'none',
    bool isPersian = true,
    bool requestPermissionsIfNeeded = true,
  }) async {
    final result = await scheduleTaskAlarmDetailed(
      taskId: taskId,
      title: title,
      body: body,
      alarmTime: alarmTime,
      snoozeMinutes: snoozeMinutes,
      repeatRule: repeatRule,
      isPersian: isPersian,
      requestPermissionsIfNeeded: requestPermissionsIfNeeded,
    );
    return result.scheduled;
  }

  Future<AlarmScheduleResult> scheduleTaskAlarmDetailed({
    required String taskId,
    required String title,
    required String body,
    required DateTime alarmTime,
    int snoozeMinutes = 10,
    String repeatRule = 'none',
    bool isPersian = true,
    bool requestPermissionsIfNeeded = true,
  }) async {
    try {
      await initialize();
      if (!_initialized) {
        return const AlarmScheduleResult(
          scheduled: false,
          usedExactAlarm: false,
          failureReason: AlarmScheduleFailureReason.unsupportedOrFailed,
        );
      }

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        var notificationsAllowed =
            await androidPlugin.areNotificationsEnabled() ?? true;
        if (!notificationsAllowed && requestPermissionsIfNeeded) {
          notificationsAllowed =
              await androidPlugin.requestNotificationsPermission() ?? false;
        }
        if (!notificationsAllowed) {
          return const AlarmScheduleResult(
            scheduled: false,
            usedExactAlarm: false,
            failureReason: AlarmScheduleFailureReason.notificationsDenied,
          );
        }
        if (requestPermissionsIfNeeded) {
          final canExact =
              await androidPlugin.canScheduleExactNotifications() ?? true;
          if (!canExact) {
            await androidPlugin.requestExactAlarmsPermission();
          }
        }
      }

      final effectiveSnooze = snoozeMinutes.clamp(1, 240);
      final cleanTitle = title.trim().isNotEmpty
          ? title.trim()
          : (isPersian ? 'یادآور دم‌چین' : 'Damchin Reminder');
      final cleanNote = body.trim();
      final notifTitle = buildNotificationTitle(
        cleanTitle,
        repeatRule: repeatRule,
        isPersian: isPersian,
      );
      final notifBody = buildNotificationBody(
        taskId,
        cleanNote,
        repeatRule: repeatRule,
        isPersian: isPersian,
      );
      final payload = AlarmNotificationPayload(
        taskId: taskId,
        title: cleanTitle,
        body: cleanNote,
        snoozeMinutes: effectiveSnooze,
        isPersian: isPersian,
      ).encode();

      var usedExact = true;

      if (repeatRule == 'sat_mon_wed') {
        await _plugin.cancel(stableNotificationId(taskId));
        final occurrences = resolveSatMonWedOccurrences(alarmTime);
        for (final occurrence in occurrences) {
          final scheduledTz = tz.TZDateTime.from(occurrence, tz.local);
          final exact = await _zonedScheduleWithFallback(
            id: _satMonWedNotificationId(taskId, occurrence.weekday),
            title: notifTitle,
            body: notifBody,
            scheduledDate: scheduledTz,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: payload,
            snoozeMinutes: effectiveSnooze,
            isPersian: isPersian,
            includeSnoozeActions: true,
          );
          usedExact = usedExact && exact;
        }
        return AlarmScheduleResult(
          scheduled: true,
          usedExactAlarm: usedExact,
        );
      }

      for (final weekday in _satMonWedWeekdays) {
        await _plugin.cancel(_satMonWedNotificationId(taskId, weekday));
      }

      final targetTime = resolveNextAlarmTime(
        alarmTime,
        repeatRule: repeatRule,
      );
      if (targetTime == null) {
        await _plugin.cancel(stableNotificationId(taskId));
        return const AlarmScheduleResult(
          scheduled: false,
          usedExactAlarm: false,
          failureReason: AlarmScheduleFailureReason.timeInPast,
        );
      }

      final notifId = stableNotificationId(taskId);
      final scheduledTz = tz.TZDateTime.from(targetTime, tz.local);
      final matchComponents =
          repeatRule == 'daily' ? DateTimeComponents.time : null;

      usedExact = await _zonedScheduleWithFallback(
        id: notifId,
        title: notifTitle,
        body: notifBody,
        scheduledDate: scheduledTz,
        matchDateTimeComponents: matchComponents,
        payload: payload,
        snoozeMinutes: effectiveSnooze,
        isPersian: isPersian,
        includeSnoozeActions: true,
      );
      return AlarmScheduleResult(
        scheduled: true,
        usedExactAlarm: usedExact,
      );
    } catch (_) {
      return const AlarmScheduleResult(
        scheduled: false,
        usedExactAlarm: false,
        failureReason: AlarmScheduleFailureReason.unsupportedOrFailed,
      );
    }
  }

  Future<bool> _zonedScheduleWithFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
    int? snoozeMinutes,
    bool isPersian = true,
    bool includeSnoozeActions = false,
  }) async {
    final details = _buildDetails(
      body: body,
      snoozeMinutes: snoozeMinutes,
      isPersian: isPersian,
      includeSnoozeActions: includeSnoozeActions,
    );
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = androidPlugin == null
        ? true
        : (await androidPlugin.canScheduleExactNotifications() ?? false);

    if (canExact) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledDate,
          details,
          payload: payload,
          matchDateTimeComponents: matchDateTimeComponents,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        return true;
      } catch (_) {
        // Fallback below if exact alarm scheduling fails at runtime.
      }
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return false;
  }

  Future<bool> snoozeTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required int snoozeMinutes,
    int? defaultTaskSnoozeMinutes,
    bool isPersian = true,
    DateTime? now,
  }) async {
    try {
      await initialize();
      if (!_initialized) return false;

      final delayMinutes = snoozeMinutes.clamp(1, 240);
      final actionDefaultMinutes =
          (defaultTaskSnoozeMinutes ?? delayMinutes).clamp(1, 240);
      final nextTime = (now ?? DateTime.now()).add(Duration(minutes: delayMinutes));
      final scheduledTz = tz.TZDateTime.from(nextTime, tz.local);
      final cleanTitle = title.trim().isNotEmpty
          ? title.trim()
          : (isPersian ? 'یادآور دم‌چین' : 'Damchin Reminder');
      final cleanNote = body.trim();
      final notifTitle = buildNotificationTitle(
        cleanTitle,
        isSnooze: true,
        isPersian: isPersian,
      );
      final notifBody = buildNotificationBody(
        taskId,
        cleanNote,
        isSnooze: true,
        isPersian: isPersian,
      );
      final payload = AlarmNotificationPayload(
        taskId: taskId,
        title: cleanTitle,
        body: cleanNote,
        snoozeMinutes: actionDefaultMinutes,
        isPersian: isPersian,
      ).encode();

      await _zonedScheduleWithFallback(
        id: snoozeNotificationId(taskId),
        title: notifTitle,
        body: notifBody,
        scheduledDate: scheduledTz,
        payload: payload,
        snoozeMinutes: actionDefaultMinutes,
        isPersian: isPersian,
        includeSnoozeActions: true,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelTaskAlarm(String taskId) async {
    try {
      await initialize();
      if (!_initialized) return;
      await _plugin.cancel(snoozeNotificationId(taskId));
      for (final weekday in _satMonWedWeekdays) {
        await _plugin.cancel(_satMonWedNotificationId(taskId, weekday));
      }
      await _plugin.cancel(stableNotificationId(taskId));
    } catch (_) {}
  }

  Future<void> cancelAllAlarms() async {
    try {
      await initialize();
      if (!_initialized) return;
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<int> syncAllTaskAlarms(
    List<TaskWithDetails> tasks, {
    bool isPersian = true,
  }) async {
    var scheduledCount = 0;
    for (final item in tasks) {
      final t = item.task;
      if (t.isCompleted || t.isArchived || t.alarmTime == null) {
        await cancelTaskAlarm(t.id);
        continue;
      }
      final ok = await scheduleTaskAlarm(
        taskId: t.id,
        title: t.title,
        body: t.note,
        alarmTime: t.alarmTime!,
        snoozeMinutes: t.snoozeMinutes,
        repeatRule: t.repeatRule,
        isPersian: isPersian,
        requestPermissionsIfNeeded: false,
      );
      if (ok) scheduledCount++;
    }
    return scheduledCount;
  }

  Future<bool> showInstantTestNotification({bool isPersian = true}) async {
    try {
      final permitted = await ensurePermissions(requestExact: false);
      if (!permitted || !_initialized) return false;
      await _plugin.show(
        _testNotifId,
        isPersian ? 'تست اعلان دم‌چین' : 'Damchin Test Notification',
        isPersian
            ? 'اعلان‌ها به‌درستی فعال هستند.'
            : 'Notifications are working properly.',
        _buildDetails(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> scheduleBackgroundTestNotification({
    Duration delay = const Duration(seconds: 5),
    bool isPersian = true,
  }) async {
    try {
      final permitted = await ensurePermissions(requestExact: true);
      if (!permitted || !_initialized) return false;
      final target = DateTime.now().add(delay);
      final scheduledTz = tz.TZDateTime.from(target, tz.local);
      await _zonedScheduleWithFallback(
        id: _testNotifId + 1,
        title: isPersian ? 'یادآور آزمایشی دم‌چین' : 'Damchin Background Reminder',
        body: isPersian
            ? 'این اعلان حتی پس از بسته شدن برنامه هم ارسال می‌شود.'
            : 'This reminder fires even when the app is closed.',
        scheduledDate: scheduledTz,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      await initialize();
      if (!_initialized) return const [];
      return await _plugin.pendingNotificationRequests();
    } catch (_) {
      return const [];
    }
  }
}
