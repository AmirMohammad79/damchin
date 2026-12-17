import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets(
    'TodayScreen switches between Today, Tomorrow, and Upcoming agenda cleanly and allows quick reschedule to Today',
    (tester) async {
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

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      final nextWeek = DateTime(today.year, today.month, today.day + 8);

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 't_today',
          title: 'کار اختصاصی امروز',
          spaceId: 'space_work',
          scheduledDate: Value(today),
          startMinuteOfDay: const Value(9 * 60),
        ),
        const [],
      );

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 't_tomorrow',
          title: 'جلسه فردا صبح',
          spaceId: 'space_work',
          priority: const Value(TaskPriority.urgent),
          scheduledDate: Value(tomorrow),
          startMinuteOfDay: const Value(10 * 60),
        ),
        const [],
      );

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 't_next_week',
          title: 'تحویل پروژه هفته آینده',
          spaceId: 'space_study',
          scheduledDate: Value(nextWeek),
          startMinuteOfDay: const Value(15 * 60),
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

      // Today shows Today's task, not Tomorrow/Next-week tasks.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('کار اختصاصی امروز'), findsOneWidget);
      expect(find.text('جلسه فردا صبح'), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
      await tester.pumpAndSettle();

      // Switch to Tomorrow pill.
      await tester.tap(find.byKey(const ValueKey('day_pill_1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('جلسه فردا صبح'), findsWidgets);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('کار اختصاصی امروز'), findsNothing);
      expect(find.text('تحویل پروژه هفته آینده'), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
      await tester.pumpAndSettle();

      // Switch to All Upcoming mode.
      await tester.tap(find.byKey(const ValueKey('upcoming_mode_pill')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('برنامه روزهای آینده'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -360));
      await tester.pumpAndSettle();
      expect(find.text('جلسه فردا صبح'), findsWidgets);
      expect(find.text('تحویل پروژه هفته آینده'), findsOneWidget);

      // Tap next week's task to open TaskDetailDialog and reschedule to Today.
      await tester.tap(find.text('تحویل پروژه هفته آینده'));
      await tester.pumpAndSettle();
      expect(find.text('انتقال به امروز'), findsOneWidget);
      await tester.tap(find.text('انتقال به امروز'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Rescheduling switches view to Today where the moved task now appears.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -340));
      await tester.pumpAndSettle();
      expect(find.text('تحویل پروژه هفته آینده'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    },
  );

  testWidgets(
    'Upcoming mode renders cleanly without overflow on compact 320px @ 1.3x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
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

      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final futureDay = DateTime(now.year, now.month, now.day + 4);

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 'c_tom',
          title: 'برنامه‌ریزی کارهای فردا در صفحه کوچک',
          spaceId: 'space_work',
          scheduledDate: Value(tomorrow),
        ),
        const [],
      );
      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 'c_fut',
          title: 'مراجعه یا پیگیری کارهای هفته پیش‌رو',
          spaceId: 'space_personal',
          scheduledDate: Value(futureDay),
        ),
        const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: DamchinApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('upcoming_mode_pill')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    },
  );
}
