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
import 'package:damchin/features/today/presentation/stats_analytics_screen.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets('TodayScreen shows compact overview chart and opens StatsAnalyticsScreen while Settings has no charts', (tester) async {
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
        id: 'completed_task_1',
        title: 'ارسال گزارش ماهانه',
        spaceId: 'space_work',
        durationMinutes: const Value(45),
        isCompleted: const Value(true),
        completedAt: Value(now),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(10 * 60),
      ),
      const [],
    );

    await db.addHabit(
      HabitsCompanion.insert(
        id: 'habit_stats_read',
        title: 'مطالعه روزانه',
        streakDays: const Value(1),
      ),
    );
    await db.toggleHabitForDate('habit_stats_read', today);

    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_1',
        taskId: const Value('completed_task_1'),
        spaceId: const Value('space_work'),
        durationMinutes: 50,
      ),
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

    // Home shows larger analytical 7-day chart and analytics button
    expect(find.text('روند ۷ روز اخیر'), findsOneWidget);
    expect(find.text('آمار کامل'), findsOneWidget);
    expect(find.textContaining('۱ کار • ۱ عادت • ۵۰ دقیقه تمرکز'), findsOneWidget);
    expect(find.byTooltip('آمار و سوابق'), findsOneWidget);
    expect(find.text('آمار، نمودارها و سوابق'), findsNothing);

    // Tap analytics icon to open StatsAnalyticsScreen
    await tester.tap(find.byTooltip('آمار و سوابق'));
    await tester.pumpAndSettle();

    expect(find.text('آمار، نمودارها و سوابق'), findsOneWidget);
    expect(find.text('تکمیل کارها'), findsOneWidget);
    expect(find.text('ثبات عادت‌ها'), findsOneWidget);
    expect(find.text('مجموع زمان تمرکز'), findsOneWidget);
    expect(find.text('اوج عملکرد'), findsOneWidget);
    expect(find.text('عملکرد هفتگی'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();

    expect(find.text('روند عادت‌های روزانه (۷ روز اخیر)'), findsOneWidget);
    expect(find.text('مطالعه روزانه'), findsOneWidget);
    expect(find.text('زمان بر اساس فضا'), findsOneWidget);
    expect(find.text('سوابق کارهای انجام‌شده'), findsOneWidget);
    expect(find.text('ارسال گزارش ماهانه'), findsOneWidget);

    // Go back to TodayScreen and open Settings
    await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    // Settings screen focuses on settings/security and no longer shows charts
    expect(find.text('تنظیمات و امنیت'), findsOneWidget);
    expect(find.text('عملکرد هفتگی'), findsNothing);
    expect(find.text('زمان بر اساس فضا'), findsNothing);
    expect(find.text('تهیه نسخه پشتیبان'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });

  testWidgets('StatsAnalyticsScreen renders without overflow on compact 320px @ 1.3x', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DamchinDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: DamchinTheme.light(),
          locale: const Locale('fa'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: widget!,
          ),
          home: const StatsAnalyticsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('آمار، نمودارها و سوابق'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
