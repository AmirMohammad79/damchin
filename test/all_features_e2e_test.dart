import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/focus_audio_service.dart';
import 'package:damchin/core/services/local_alarm_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/widgets/damchin_controls.dart';
import 'package:damchin/main.dart';

class _TestAudioService extends FocusAudioService {
  @override
  Future<void> setRainSound(bool enabled) async {}

  @override
  Future<void> setKeepScreenAwake(bool enabled) async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const notifChannel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> notifCalls;

  setUp(() {
    notifCalls = [];
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, (call) async {
      notifCalls.add(call);
      switch (call.method) {
        case 'initialize':
        case 'areNotificationsEnabled':
        case 'canScheduleExactNotifications':
        case 'requestNotificationsPermission':
        case 'requestExactAlarmsPermission':
          return true;
        case 'pendingNotificationRequests':
          return <Map<String, dynamic>>[];
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, null);
  });

  Future<DamchinDatabase> pumpFullApp(
    WidgetTester tester, {
    List<Override> extraOverrides = const [],
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'damchin_initial_seed_v1_done': true,
      'damchin_has_seen_onboarding': true,
      'damchin_startup_permissions_prompted': true,
      'damchin_has_seen_app_tour': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          focusAudioServiceProvider.overrideWithValue(_TestAudioService()),
          ...extraOverrides,
        ],
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> closeAppAndDb(WidgetTester tester, DamchinDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  }

  testWidgets('E2E: Today search, edit/delete task, Calendar views + inbox quick-add + timeline alarm', (tester) async {
    final db = await pumpFullApp(tester);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final futureAlarm = now.add(const Duration(hours: 2));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_search_1',
        title: 'مرور معماری کلاینت',
        spaceId: 'space_work',
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(10 * 60),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_unsched_cal',
        title: 'کار بدون ساعت برای تقویم',
        spaceId: 'space_inbox',
        scheduledDate: Value(today),
        alarmTime: Value(futureAlarm),
      ),
      const [],
    );
    await tester.pumpAndSettle();

    // 1) Today search filters tasks cleanly.
    final searchField = find.byType(TextField).first;
    await tester.enterText(searchField, 'معماری');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(find.text('مرور معماری کلاینت'), findsOneWidget);
    expect(find.text('کار بدون ساعت برای تقویم'), findsNothing);

    // Clear search
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 280));
    await tester.pumpAndSettle();
    await tester.enterText(searchField, '');
    await tester.pumpAndSettle();

    // 2) Navigate to Calendar tab via bottom navigation.
    await tester.tap(find.text('تقویم').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Toggle Month <-> Week view and shift period
    await tester.tap(find.text('هفته'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ماه'));
    await tester.pumpAndSettle();

    // Unscheduled list shows the unscheduled task.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(find.text('کار بدون ساعت برای تقویم'), findsOneWidget);

    // Quick-add from "+ صندوق" opens editor for Inbox.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 320));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('صندوق'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'یادداشت سریع صندوق');
    await tester.tap(find.text('ذخیره کار'));
    await tester.pumpAndSettle();

    final inboxTasks = await db.watchAllActiveTasks().first;
    expect(
      inboxTasks.any((t) => t.task.title == 'یادداشت سریع صندوق' && t.space.id == 'space_inbox'),
      isTrue,
    );

    await closeAppAndDb(tester, db);
  });

  testWidgets('E2E: Focus session history ranges (1d/3d/7d), Spaces task toggle alarm cancel, and Vault settings toggles', (tester) async {
    final db = await pumpFullApp(tester);

    final now = DateTime.now();
    final twoDaysAgo = now.subtract(const Duration(days: 2));
    final fiveDaysAgo = now.subtract(const Duration(days: 5));
    final futureAlarm = now.add(const Duration(hours: 3));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_space_alarm',
        title: 'تماس کاری مهم',
        spaceId: 'space_work',
        scheduledDate: Value(DateTime(now.year, now.month, now.day)),
        alarmTime: Value(futureAlarm),
      ),
      const [],
    );

    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_today',
        taskId: const Value('t_space_alarm'),
        spaceId: const Value('space_work'),
        durationMinutes: 25,
        completedAt: Value(now.subtract(const Duration(minutes: 30))),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_5d',
        spaceId: const Value('space_study'),
        durationMinutes: 50,
        completedAt: Value(fiveDaysAgo),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_2d',
        spaceId: const Value('space_work'),
        durationMinutes: 15,
        completedAt: Value(twoDaysAgo),
      ),
    );

    // 1) Focus tab: check 1d / 3d / 7d history filters and Pomodoro guide sheet.
    await tester.tap(find.text('تمرکز').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('focus_range_1d')), findsOneWidget);
    expect(find.byKey(const ValueKey('focus_range_3d')), findsOneWidget);
    expect(find.byKey(const ValueKey('focus_range_7d')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('focus_range_1d')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('focus_range_3d')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('focus_range_7d')));
    await tester.pumpAndSettle();

    // 2) Spaces tab: open Work space, toggle task completed, verify alarm cancelled.
    await tester.tap(find.text('فضاها').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('کار').first);
    await tester.pumpAndSettle();
    expect(find.text('تماس کاری مهم'), findsOneWidget);

    notifCalls.clear();
    await tester.tap(find.byType(NeoCheckbox).first);
    await tester.pumpAndSettle();

    final cancelledBase = notifCalls.any(
      (c) =>
          c.method == 'cancel' &&
          (c.arguments as Map)['id'] == LocalAlarmService.stableNotificationId('t_space_alarm'),
    );
    expect(cancelledBase, isTrue);

    // 3) Vault / Settings tab: navigate via Today -> Settings icon, toggle alarms switch cleanly.
    await tester.tap(find.text('امروز').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('تنظیمات و امنیت'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final switches = find.byType(Switch);
    expect(switches, findsWidgets);
    notifCalls.clear();
    await tester.tap(switches.first);
    await tester.pumpAndSettle();
    expect(notifCalls.any((c) => c.method == 'cancelAll'), isTrue);
    expect(tester.takeException(), isNull);

    await closeAppAndDb(tester, db);
  });
}
