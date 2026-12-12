import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../database/damchin_database.dart';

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
  static const int _testNotifId = 999001;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _timeZoneInitialized = false;
  Future<void>? _initializing;

  LocalAlarmService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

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
      return candidate;
    }
    if (!alarmTime.isAfter(reference)) return null;
    return alarmTime;
  }

  NotificationDetails _buildDetails() {
    return const NotificationDetails(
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
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<bool> scheduleTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required DateTime alarmTime,
    String repeatRule = 'none',
    bool isPersian = true,
  }) async {
    try {
      await initialize();
      if (!_initialized) return false;

      final targetTime = resolveNextAlarmTime(
        alarmTime,
        repeatRule: repeatRule,
      );
      if (targetTime == null) return false;

      final notifId = stableNotificationId(taskId);
      final scheduledTz = tz.TZDateTime.from(targetTime, tz.local);
      final effectiveBody = body.trim().isNotEmpty
          ? body.trim()
          : (isPersian
              ? 'زمان انجام این کار فرا رسیده است'
              : 'Time for your scheduled task');

      final matchComponents =
          repeatRule == 'daily' ? DateTimeComponents.time : null;

      await _zonedScheduleWithFallback(
        id: notifId,
        title: title,
        body: effectiveBody,
        scheduledDate: scheduledTz,
        matchDateTimeComponents: matchComponents,
        payload: taskId,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {
    final details = _buildDetails();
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
        return;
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
  }

  Future<void> snoozeTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required int snoozeMinutes,
    bool isPersian = true,
  }) async {
    final nextTime = DateTime.now().add(Duration(minutes: snoozeMinutes));
    await scheduleTaskAlarm(
      taskId: taskId,
      title: title,
      body: body,
      alarmTime: nextTime,
      isPersian: isPersian,
    );
  }

  Future<void> cancelTaskAlarm(String taskId) async {
    try {
      await initialize();
      if (!_initialized) return;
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
      if (t.isCompleted || t.isArchived || t.alarmTime == null) continue;
      final ok = await scheduleTaskAlarm(
        taskId: t.id,
        title: t.title,
        body: t.note,
        alarmTime: t.alarmTime!,
        repeatRule: t.repeatRule,
        isPersian: isPersian,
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
