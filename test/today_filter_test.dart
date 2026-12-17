import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/features/today/presentation/today_controller.dart';
import 'package:damchin/features/today/presentation/today_filter_sheet.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets('TodayScreen top filter button opens interactive filter sheet and filters tasks clearly', (tester) async {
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

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_urgent_work',
        title: 'ارسال گزارش فوری',
        spaceId: 'space_work',
        priority: const Value(TaskPriority.urgent),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(9 * 60),
        alarmTime: Value(DateTime(today.year, today.month, today.day, 9, 30)),
      ),
      const [],
    );

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_done_study',
        title: 'مرور درس انگلیسی',
        spaceId: 'space_study',
        priority: const Value(TaskPriority.medium),
        isCompleted: const Value(true),
        completedAt: Value(now),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(11 * 60),
      ),
      const [],
    );

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't_routine_health',
        title: 'ورزش صبحگاهی',
        spaceId: 'space_health',
        priority: const Value(TaskPriority.high),
        isRoutine: const Value(true),
        repeatRule: const Value('daily'),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(8 * 60),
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

    // All three tasks exist (scroll down slightly if 3rd task sits below fold)
    expect(find.text('ارسال گزارش فوری'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -340));
    await tester.pumpAndSettle();
    expect(find.text('ورزش صبحگاهی'), findsOneWidget);
    expect(find.text('مرور درس انگلیسی'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 340));
    await tester.pumpAndSettle();

    // Tap the top filter button next to Settings
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();

    // Verify all sections and filter options are visible
    expect(find.text('فیلتر کارهای امروز'), findsOneWidget);
    expect(find.text('وضعیت کارها'), findsOneWidget);
    expect(find.text('اولویت'), findsOneWidget);
    expect(find.text('فضا و دسته‌بندی'), findsOneWidget);
    expect(find.text('نمایش ۳ کار'), findsOneWidget);

    // Filter by "انجام‌شده" (Completed)
    await tester.tap(find.text('انجام‌شده'));
    await tester.pumpAndSettle();
    expect(find.text('نمایش ۱ کار'), findsOneWidget);

    // Apply & close sheet
    await tester.tap(find.text('نمایش ۱ کار'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(find.text('مرور درس انگلیسی'), findsOneWidget);
    expect(find.text('ورزش صبحگاهی'), findsNothing);
    expect(find.text('پاک کردن فیلترها'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
    await tester.pumpAndSettle();

    // Open filter sheet again, reset, and pick "دارای یادآور" + space "مطالعه" (0 matches)
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('پاک کردن فیلترها').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('دارای یادآور'));
    await tester.pumpAndSettle();
    expect(find.text('نمایش ۱ کار'), findsOneWidget);

    await tester.tap(find.text('مطالعه').last);
    await tester.pumpAndSettle();
    expect(find.text('نمایش ۰ کار'), findsOneWidget);

    await tester.tap(find.text('نمایش ۰ کار'));
    await tester.pumpAndSettle();

    // Scroll into light zone so _EmptyTodayState is built & visible above nav bar
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -360));
    await tester.pumpAndSettle();

    // Empty state should offer to reset filters rather than empty prompt
    expect(find.text('هیچ کاری با فیلترهای انتخابی پیدا نشد'), findsOneWidget);

    // Reset via empty-state button
    await tester.tap(find.text('پاک کردن فیلترها').last);
    await tester.pumpAndSettle();

    expect(find.text('ارسال گزارش فوری'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(find.text('ورزش صبحگاهی'), findsOneWidget);
    expect(find.text('مرور درس انگلیسی'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  test('TodayFilterNotifier toggles and resets fields predictably', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(todayFilterProvider.notifier);
    expect(container.read(todayFilterProvider).hasActiveFilters, isFalse);

    notifier.setFilterMode(TodayFilterMode.routine);
    notifier.setPriority(TaskPriority.high);
    notifier.setSpaceId('space_work');
    notifier.toggleOnlyWithReminder();

    final active = container.read(todayFilterProvider);
    expect(active.hasActiveFilters, isTrue);
    expect(active.activeFilterCount, 4);
    expect(active.mode, TodayFilterMode.routine);
    expect(active.priority, TaskPriority.high);
    expect(active.spaceId, 'space_work');
    expect(active.onlyWithReminder, isTrue);

    // Tapping same priority/space toggles it back off
    notifier.setPriority(TaskPriority.high);
    notifier.setSpaceId('space_work');
    expect(container.read(todayFilterProvider).priority, isNull);
    expect(container.read(todayFilterProvider).spaceId, isNull);
    expect(container.read(todayFilterProvider).activeFilterCount, 2);

    notifier.setSearchQuery('گزارش');
    notifier.resetFilters();
    expect(container.read(todayFilterProvider).hasActiveFilters, isFalse);
    expect(container.read(todayFilterProvider).searchQuery, 'گزارش');

    notifier.resetFilters(clearSearch: true);
    expect(container.read(todayFilterProvider).searchQuery, isEmpty);
  });

  testWidgets(
    'TodayFilterSheet stays above system bottom nav bar and renders cleanly on compact 320px @ 1.3x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              padding: EdgeInsets.only(top: 24, bottom: 48),
              viewPadding: EdgeInsets.only(top: 24, bottom: 48),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              theme: DamchinTheme.light(),
              locale: const Locale('fa'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const Scaffold(body: TodayFilterSheet()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Activate a filter so the Reset button also appears in the header on 320px @ 1.3x
      await tester.tap(find.text('روتین‌ها'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final ctaFinder = find.byKey(const ValueKey('filter_apply_button'));
      expect(ctaFinder, findsOneWidget);

      final ctaRect = tester.getRect(ctaFinder);
      // Must stay clearly above the 48px Android system navigation bar (568 - 48 = 520)
      expect(ctaRect.bottom, lessThanOrEqualTo(520.0));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
