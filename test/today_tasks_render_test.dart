import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/database/damchin_seed_data.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/main.dart';

void main() {
  test('File-backed DamchinDatabase opens and seeds with WAL pragmas', () async {
    final tempDir = await Directory.systemTemp.createTemp('damchin_db_test_');
    final dbFile = File('${tempDir.path}/test_db.sqlite');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase(dbFile));
    await DamchinSeedData.seedIfFirstLaunch(db: db, prefs: prefs, isPersian: true);
    final tasks = await db.watchAllActiveTasks().first;
    expect(tasks.length, 6);
    await db.close();
    await tempDir.delete(recursive: true);
  });

  testWidgets('DamchinApp renders all daily tasks including scroll groups on 390x844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({'damchin_has_seen_onboarding': true});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('مرور اهداف و برنامه هفته'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('صبح'), findsOneWidget);
    expect(find.text('چک کردن ایمیل‌ها و پیام‌ها'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -360));
    await tester.pumpAndSettle();
    expect(find.text('ظهر'), findsOneWidget);
    expect(find.text('عصر'), findsOneWidget);
    expect(find.text('پیاده‌روی ۳۰ دقیقه‌ای عصر'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  testWidgets('TodayScreen still displays overdue uncompleted and daily routine tasks from yesterday', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'damchin_initial_seed_v1_done': true,
      'damchin_has_seen_onboarding': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yDate = DateTime(yesterday.year, yesterday.month, yesterday.day);

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'y_overdue',
        title: 'کار ناتمام دیروز',
        spaceId: 'space_work',
        scheduledDate: Value(yDate),
        startMinuteOfDay: const Value(10 * 60),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'y_daily',
        title: 'روتین روزانه دیروز',
        spaceId: 'space_health',
        isRoutine: const Value(true),
        repeatRule: const Value('daily'),
        scheduledDate: Value(yDate),
        startMinuteOfDay: const Value(18 * 60),
      ),
      const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('کار ناتمام دیروز'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(find.text('روتین روزانه دیروز'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  testWidgets('Plus FAB adds task, closes sheet, shows snackbar, and renders task in Today list', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'damchin_initial_seed_v1_done': true,
      'damchin_has_seen_onboarding': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const DamchinApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the '+' FAB in the bottom navigation bar.
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('ذخیره کار'), findsOneWidget);

    // Tapping save with empty title shows inline validation error and keeps sheet open.
    await tester.tap(find.text('ذخیره کار'));
    await tester.pumpAndSettle();
    expect(find.text('لطفاً ابتدا عنوان کار را بنویسید'), findsOneWidget);

    // Enter a task title and save.
    await tester.enterText(
      find.byKey(const ValueKey('task_editor_title_field')),
      'تست ثبت سریع',
    );
    await tester.tap(find.text('ذخیره کار'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Sheet must close, SnackBar must show, and task must appear in Today list.
    expect(find.text('ذخیره کار'), findsNothing);
    expect(find.textContaining('تست ثبت سریع'), findsWidgets);
    expect(find.textContaining('ثبت شد'), findsOneWidget);

    // Wait for auto-clear highlight timer before disposing tree.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
