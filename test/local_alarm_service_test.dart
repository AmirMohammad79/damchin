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
    expect(exactArgs['body'], equals('زمان انجام این کار فرا رسیده است'));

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
}
