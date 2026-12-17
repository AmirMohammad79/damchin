import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/services/local_alarm_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> recordedCalls;
  late bool notificationsEnabled;
  late bool exactAlarmsPermitted;

  setUp(() {
    recordedCalls = [];
    notificationsEnabled = false;
    exactAlarmsPermitted = true;

    AndroidFlutterLocalNotificationsPlugin.registerWith();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      recordedCalls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'areNotificationsEnabled':
          return notificationsEnabled;
        case 'requestNotificationsPermission':
          notificationsEnabled = true;
          return true;
        case 'canScheduleExactNotifications':
          return exactAlarmsPermitted;
        case 'requestExactAlarmsPermission':
          return exactAlarmsPermitted;
        case 'pendingNotificationRequests':
          return <Map<String, dynamic>>[];
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('stableNotificationId is positive, non-zero, and deterministic', () {
    final id1 = LocalAlarmService.stableNotificationId('task_arch');
    final id2 = LocalAlarmService.stableNotificationId('task_arch');
    final id3 = LocalAlarmService.stableNotificationId('task_walk');

    expect(id1, equals(id2));
    expect(id1, greaterThan(0));
    expect(id1, isNot(equals(id3)));
  });

  test('resolveNextAlarmTime handles past one-shot vs daily repeat rollover', () {
    final now = DateTime(2026, 12, 12, 15, 0);
    final pastOneShot = DateTime(2026, 12, 12, 10, 0);
    final futureOneShot = DateTime(2026, 12, 12, 18, 0);

    expect(
      LocalAlarmService.resolveNextAlarmTime(pastOneShot, repeatRule: 'none', now: now),
      isNull,
    );
    expect(
      LocalAlarmService.resolveNextAlarmTime(futureOneShot, repeatRule: 'none', now: now),
      equals(futureOneShot),
    );
    expect(
      LocalAlarmService.resolveNextAlarmTime(pastOneShot, repeatRule: 'daily', now: now),
      equals(DateTime(2026, 12, 13, 10, 0)),
    );
  });

  test('ensurePermissions creates channel and requests runtime notification permission', () async {
    final service = LocalAlarmService();
    final granted = await service.ensurePermissions();

    expect(granted, isTrue);
    expect(recordedCalls.map((c) => c.method), containsAll([
      'initialize',
      'createNotificationChannel',
      'areNotificationsEnabled',
      'requestNotificationsPermission',
    ]));
  });

  test('scheduleTaskAlarm uses exactAllowWhileIdle and falls back to inexact when exact denied', () async {
    final service = LocalAlarmService();
    final futureTime = DateTime.now().add(const Duration(hours: 2));

    exactAlarmsPermitted = true;
    final okExact = await service.scheduleTaskAlarm(
      taskId: 't_exact',
      title: 'یادآور دقیق',
      body: '',
      alarmTime: futureTime,
      repeatRule: 'daily',
      isPersian: true,
    );
    expect(okExact, isTrue);

    final exactCall = recordedCalls.lastWhere((c) => c.method == 'zonedSchedule');
    final exactArgs = Map<String, dynamic>.from(exactCall.arguments as Map);
    final exactSpecs = Map<String, dynamic>.from(exactArgs['platformSpecifics'] as Map);
    expect(exactSpecs['scheduleMode'], equals('exactAllowWhileIdle'));
    expect(exactArgs['matchDateTimeComponents'], isNotNull);
    expect(exactArgs['title'], equals('🔁 یادآور دقیق'));
    expect(
      exactArgs['body'],
      equals(
        LocalAlarmService.buildNotificationBody(
          't_exact',
          '',
          repeatRule: 'daily',
          isPersian: true,
        ),
      ),
    );

    exactAlarmsPermitted = false;
    final okInexact = await service.scheduleTaskAlarm(
      taskId: 't_inexact',
      title: 'یادآور غیر دقیق',
      body: 'توضیحات',
      alarmTime: futureTime,
    );
    expect(okInexact, isTrue);

    final inexactCall = recordedCalls.lastWhere((c) => c.method == 'zonedSchedule');
    final inexactArgs = Map<String, dynamic>.from(inexactCall.arguments as Map);
    final inexactSpecs = Map<String, dynamic>.from(inexactArgs['platformSpecifics'] as Map);
    expect(inexactSpecs['scheduleMode'], equals('inexactAllowWhileIdle'));
  });

  test('scheduleBackgroundTestNotification schedules OS notification and cancelTaskAlarm cancels by stable ID', () async {
    final service = LocalAlarmService();
    final scheduled = await service.scheduleBackgroundTestNotification(isPersian: true);
    expect(scheduled, isTrue);

    expect(
      recordedCalls.any((c) => c.method == 'zonedSchedule'),
      isTrue,
    );

    await service.cancelTaskAlarm('task_123');
    final cancelCall = recordedCalls.lastWhere((c) => c.method == 'cancel');
    final cancelArgs = Map<String, dynamic>.from(cancelCall.arguments as Map);
    expect(cancelArgs['id'], equals(LocalAlarmService.stableNotificationId('task_123')));

    final synced = await service.syncAllTaskAlarms([
      TaskWithDetails(
        task: Task(
          id: 'sync_1',
          title: 'Sync Task',
          note: '',
          spaceId: 'space_work',
          priority: TaskPriority.medium,
          isPinnedTop3: false,
          isRoutine: false,
          isCompleted: false,
          isArchived: false,
          durationMinutes: 30,
          alarmTime: DateTime.now().add(const Duration(minutes: 30)),
          snoozeMinutes: 10,
          repeatRule: 'none',
          linkedToPomodoro: false,
          createdAt: DateTime.now(),
        ),
        space: const Space(
          id: 'space_work',
          titleFa: 'کار',
          titleEn: 'Work',
          iconAsset: 'assets/vectors/07_space_work.svg',
          accentColorHex: 0xFF4546B4,
          isSystem: true,
          sortOrder: 1,
        ),
        subtasks: const [],
      ),
    ]);
    expect(synced, equals(1));
  });

  test('resolveNextAlarmTime & resolveSatMonWedOccurrences handle sat_mon_wed repeat', () {
    // 2026-12-13 is Sunday.
    final now = DateTime(2026, 12, 13, 10, 0);
    final pastAlarm = DateTime(2026, 12, 13, 9, 0);

    final next = LocalAlarmService.resolveNextAlarmTime(
      pastAlarm,
      repeatRule: 'sat_mon_wed',
      now: now,
    );
    // Earliest valid Sat/Mon/Wed after Sunday Dec 13 is Monday Dec 14 09:00.
    expect(next, equals(DateTime(2026, 12, 14, 9, 0)));

    final occurrences = LocalAlarmService.resolveSatMonWedOccurrences(
      pastAlarm,
      now: now,
    );
    expect(occurrences.length, equals(3));
    expect(
      occurrences.map((d) => d.weekday).toSet(),
      equals({DateTime.saturday, DateTime.monday, DateTime.wednesday}),
    );
    expect(occurrences.every((d) => d.isAfter(now)), isTrue);
  });

  test('scheduleTaskAlarmDetailed schedules 3 weekly alarms for sat_mon_wed and cancels all on cancelTaskAlarm', () async {
    final service = LocalAlarmService();
    final baseTime = DateTime.now().add(const Duration(hours: 1));

    final result = await service.scheduleTaskAlarmDetailed(
      taskId: 'task_smw',
      title: 'تمرین سه‌روزه',
      body: '',
      alarmTime: baseTime,
      repeatRule: 'sat_mon_wed',
      isPersian: true,
    );

    expect(result.scheduled, isTrue);
    final zonedCalls = recordedCalls.where((c) => c.method == 'zonedSchedule').toList();
    expect(zonedCalls.length, equals(3));
    for (final call in zonedCalls) {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      expect(args['matchDateTimeComponents'], isNotNull);
    }

    recordedCalls.clear();
    await service.cancelTaskAlarm('task_smw');
    final cancelCalls = recordedCalls.where((c) => c.method == 'cancel').toList();
    expect(cancelCalls.length, equals(5));
    final lastCancelArgs = Map<String, dynamic>.from(cancelCalls.last.arguments as Map);
    expect(lastCancelArgs['id'], equals(LocalAlarmService.stableNotificationId('task_smw')));
  });

  test('scheduleTaskAlarmDetailed reports notificationsDenied and timeInPast instead of silently succeeding', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      recordedCalls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'areNotificationsEnabled':
          return false;
        case 'requestNotificationsPermission':
          return false;
        case 'canScheduleExactNotifications':
          return true;
        default:
          return null;
      }
    });

    final service = LocalAlarmService();
    final denied = await service.scheduleTaskAlarmDetailed(
      taskId: 't_denied',
      title: 'Denied',
      body: '',
      alarmTime: DateTime.now().add(const Duration(hours: 1)),
    );
    expect(denied.scheduled, isFalse);
    expect(denied.failureReason, equals(AlarmScheduleFailureReason.notificationsDenied));

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      recordedCalls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'areNotificationsEnabled':
          return true;
        case 'canScheduleExactNotifications':
          return true;
        default:
          return null;
      }
    });

    final past = await service.scheduleTaskAlarmDetailed(
      taskId: 't_past',
      title: 'Past',
      body: '',
      alarmTime: DateTime.now().subtract(const Duration(minutes: 5)),
    );
    expect(past.scheduled, isFalse);
    expect(past.failureReason, equals(AlarmScheduleFailureReason.timeInPast));
  });

  test('scheduled task notification embeds snooze actions & payload and snooze action reschedules separately', () async {
    final service = LocalAlarmService();
    final baseTime = DateTime.now().add(const Duration(hours: 1));

    final ok = await service.scheduleTaskAlarm(
      taskId: 'task_snooze',
      title: 'جلسه تیم',
      body: 'بررسی تسک‌ها',
      alarmTime: baseTime,
      snoozeMinutes: 15,
      repeatRule: 'daily',
      isPersian: true,
    );
    expect(ok, isTrue);

    final zonedCall = recordedCalls.lastWhere((c) => c.method == 'zonedSchedule');
    final args = Map<String, dynamic>.from(zonedCall.arguments as Map);
    final specs = Map<String, dynamic>.from(args['platformSpecifics'] as Map);
    final actions = (specs['actions'] as List)
        .map((a) => Map<String, dynamic>.from(a as Map))
        .toList();

    expect(actions.length, equals(2));
    expect(actions[0]['id'], equals(LocalAlarmService.snoozePrimaryActionId));
    expect(actions[0]['title'], equals('تعویق ۱۵ دقیقه'));
    expect(actions[0]['showsUserInterface'], isFalse);
    expect(actions[1]['id'], equals(LocalAlarmService.snoozeAltActionId));
    expect(actions[1]['title'], equals('تعویق ۳۰ دقیقه'));

    final payloadStr = args['payload'] as String?;
    final parsed = AlarmNotificationPayload.tryParse(payloadStr);
    expect(parsed, isNotNull);
    expect(parsed!.taskId, equals('task_snooze'));
    expect(parsed.snoozeMinutes, equals(15));

    recordedCalls.clear();
    final handled = await service.handleNotificationResponse(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: LocalAlarmService.snoozePrimaryActionId,
        payload: payloadStr,
      ),
    );
    expect(handled, isTrue);

    final snoozeCall = recordedCalls.lastWhere((c) => c.method == 'zonedSchedule');
    final snoozeArgs = Map<String, dynamic>.from(snoozeCall.arguments as Map);
    // Uses dedicated snooze ID so the daily repeating alarm on base ID stays intact.
    expect(
      snoozeArgs['id'],
      equals(LocalAlarmService.snoozeNotificationId('task_snooze')),
    );
    expect(
      snoozeArgs['id'],
      isNot(equals(LocalAlarmService.stableNotificationId('task_snooze'))),
    );
    expect(snoozeArgs['matchDateTimeComponents'], isNull);

    // Cancel clears snooze ID as well as base ID.
    recordedCalls.clear();
    await service.cancelTaskAlarm('task_snooze');
    final cancelledIds = recordedCalls
        .where((c) => c.method == 'cancel')
        .map((c) => Map<String, dynamic>.from(c.arguments as Map)['id'])
        .toList();
    expect(
      cancelledIds,
      containsAll([
        LocalAlarmService.snoozeNotificationId('task_snooze'),
        LocalAlarmService.stableNotificationId('task_snooze'),
      ]),
    );
  });

  test('handleNotificationResponse handles alternative snooze duration and legacy plain taskId payload', () async {
    final service = LocalAlarmService();

    final okAlt = await service.handleNotificationResponse(
      const NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: LocalAlarmService.snoozeAltActionId,
        payload: 'legacy_task_id',
      ),
    );
    expect(okAlt, isTrue);

    final snoozeCall = recordedCalls.lastWhere((c) => c.method == 'zonedSchedule');
    final snoozeArgs = Map<String, dynamic>.from(snoozeCall.arguments as Map);
    final payload = AlarmNotificationPayload.tryParse(snoozeArgs['payload'] as String?);
    expect(payload, isNotNull);
    expect(payload!.taskId, equals('legacy_task_id'));
    expect(payload.snoozeMinutes, equals(10));
    expect(snoozeArgs['title'], contains('⏳'));
  });
}
