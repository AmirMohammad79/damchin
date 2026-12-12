import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LocalAlarmService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void>? _initializing;

  Future<void> initialize() async {
    if (_initialized) return;
    return _initializing ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    try {
      tz.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
      );
      _initialized = true;
    } catch (_) {
      // Ignore on unsupported platforms or when notification channel init fails.
    } finally {
      _initializing = null;
    }
  }

  Future<void> scheduleTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required DateTime alarmTime,
  }) async {
    try {
      await initialize();
      if (!_initialized || alarmTime.isBefore(DateTime.now())) return;

      final notifId = taskId.hashCode & 0x7FFFFFFF;
      final scheduledTz = tz.TZDateTime.from(alarmTime, tz.local);

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'damchin_local_alarms',
          'Damchin Local Alarms',
          channelDescription: 'Offline on-device task alarms and reminders',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      );

      try {
        await _plugin.zonedSchedule(
          notifId,
          title,
          body,
          scheduledTz,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {
        // Fallback when exact alarm permission is not granted on Android 12+.
        await _plugin.zonedSchedule(
          notifId,
          title,
          body,
          scheduledTz,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {
      // Never block task saving if platform alarm scheduling fails.
    }
  }

  Future<void> snoozeTaskAlarm({
    required String taskId,
    required String title,
    required String body,
    required int snoozeMinutes,
  }) async {
    final nextTime = DateTime.now().add(Duration(minutes: snoozeMinutes));
    await scheduleTaskAlarm(
      taskId: taskId,
      title: title,
      body: body,
      alarmTime: nextTime,
    );
  }

  Future<void> cancelTaskAlarm(String taskId) async {
    try {
      await initialize();
      if (!_initialized) return;
      await _plugin.cancel(taskId.hashCode & 0x7FFFFFFF);
    } catch (_) {
      // Ignore cancellation errors on unsupported platforms.
    }
  }
}
