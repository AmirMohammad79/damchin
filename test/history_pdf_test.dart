import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/history_pdf_service.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/features/today/presentation/stats_analytics_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LocalVaultStats separates 7-day history from full archive and HistoryPdfService builds valid FA/EN PDFs', () async {
    SharedPreferences.setMockInitialValues({
      'damchin_initial_seed_v1_done': true,
      'damchin_has_seen_onboarding': true,
    });
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 10, 30);
    final threeDaysAgo = today.subtract(const Duration(days: 3));
    final twentyDaysAgo = today.subtract(const Duration(days: 20));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'h_today',
        title: 'گزارش‌گیری و برنامه‌ریزی امروز',
        spaceId: 'space_work',
        durationMinutes: const Value(40),
        isCompleted: const Value(true),
        completedAt: Value(today),
        scheduledDate: Value(today),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'h_3d',
        title: 'مطالعه فصل سوم کتاب',
        spaceId: 'space_study',
        durationMinutes: const Value(55),
        isCompleted: const Value(true),
        completedAt: Value(threeDaysAgo),
        scheduledDate: Value(threeDaysAgo),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'h_20d',
        title: 'آرشیو قدیمی بیست روز پیش',
        spaceId: 'space_personal',
        durationMinutes: const Value(25),
        isCompleted: const Value(true),
        completedAt: Value(twentyDaysAgo),
        scheduledDate: Value(twentyDaysAgo),
      ),
      const [],
    );
    await db.addHabit(
      HabitsCompanion.insert(
        id: 'hb_1',
        title: 'پیاده‌روی روزانه',
        streakDays: const Value(4),
      ),
    );
    await db.toggleHabitForDate('hb_1', today);
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_hist_1',
        spaceId: const Value('space_work'),
        durationMinutes: 35,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Wait for stream providers to emit
    await container.read(allActiveTasksProvider.future);
    await container.read(spacesWithCountsProvider.future);
    await container.read(habitsWithLogsProvider.future);
    await container.read(weeklyFocusSessionsProvider.future);

    final stats = container.read(localVaultStatsProvider);
    final spaces = container.read(spacesWithCountsProvider).valueOrNull ?? const [];
    final habits = container.read(habitsWithLogsProvider).valueOrNull ?? const [];

    expect(stats.last7DaysCompletedTasks.map((e) => e.task.id), ['h_today', 'h_3d']);
    expect(stats.allCompletedTasks.map((e) => e.task.id), ['h_today', 'h_3d', 'h_20d']);

    final pdfService = HistoryPdfService(db);
    final faBytes = await pdfService.buildHistoryReportBytes(
      stats: stats,
      spaces: spaces,
      habits: habits,
      isFa: true,
    );
    expect(faBytes.length, greaterThan(5000));
    expect(ascii.decode(faBytes.sublist(0, 7)), '%PDF-1.');

    final enBytes = await pdfService.buildHistoryReportBytes(
      stats: stats,
      spaces: spaces,
      habits: habits,
      isFa: false,
    );
    expect(enBytes.length, greaterThan(5000));
    expect(ascii.decode(enBytes.sublist(0, 7)), '%PDF-1.');
  });

  testWidgets('StatsAnalyticsScreen shows 7-day history selector, excludes >7d tasks from 7d list, and exposes full PDF export', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9, 15);
    final yesterday = today.subtract(const Duration(days: 1));
    final twentyDaysAgo = today.subtract(const Duration(days: 20));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'ui_today',
        title: 'کار تکمیل‌شده امروز',
        spaceId: 'space_work',
        isCompleted: const Value(true),
        completedAt: Value(today),
        scheduledDate: Value(today),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'ui_yesterday',
        title: 'کار تکمیل‌شده دیروز',
        spaceId: 'space_study',
        isCompleted: const Value(true),
        completedAt: Value(yesterday),
        scheduledDate: Value(yesterday),
      ),
      const [],
    );
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'ui_old',
        title: 'کار قدیمی خیلی دور',
        spaceId: 'space_personal',
        isCompleted: const Value(true),
        completedAt: Value(twentyDaysAgo),
        scheduledDate: Value(twentyDaysAgo),
      ),
      const [],
    );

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
          home: const StatsAnalyticsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -650));
    await tester.pumpAndSettle();

    expect(find.text('۷ روز گذشته'), findsOneWidget);
    expect(find.text('همه ۷ روز'), findsOneWidget);
    expect(find.text('کار تکمیل‌شده امروز'), findsOneWidget);
    expect(find.text('کار تکمیل‌شده دیروز'), findsOneWidget);
    // Task from 20 days ago is excluded from 7-day history list, but counted in total archive!
    expect(find.text('کار قدیمی خیلی دور'), findsNothing);
    expect(find.text('کل سوابق ثبت‌شده: ۳ کار انجام‌شده'), findsOneWidget);
    expect(find.byKey(const ValueKey('stats_download_pdf_btn')), findsOneWidget);

    // Filter to Yesterday only
    await tester.tap(find.byKey(const ValueKey('history_day_chip_1')));
    await tester.pumpAndSettle();
    expect(find.text('کار تکمیل‌شده دیروز'), findsOneWidget);
    expect(find.text('کار تکمیل‌شده امروز'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  test('HistoryPdfService.buildFocusReportBytes generates valid FA/EN PDF across all recorded focus days', () async {
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 11, 15);
    final tenDaysAgo = today.subtract(const Duration(days: 10));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'focus_task_1',
        title: 'طراحی داشبورد تحلیلی',
        spaceId: 'space_work',
      ),
      const [],
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_pdf_1',
        taskId: const Value('focus_task_1'),
        spaceId: const Value('space_work'),
        preset: const Value(FocusPreset.classic25),
        durationMinutes: 25,
        completedAt: Value(today),
      ),
    );
    await db.recordFocusSession(
      FocusSessionsCompanion.insert(
        id: 'fs_pdf_2',
        spaceId: const Value('space_study'),
        preset: const Value(FocusPreset.deep50),
        durationMinutes: 50,
        completedAt: Value(tenDaysAgo),
      ),
    );

    final allSessions = await db.getAllFocusSessions();
    final allTasks = await db.watchAllActiveTasks().first;
    final spaces = await db.watchSpacesWithCounts().first;
    final service = HistoryPdfService(db);

    final faPdf = await service.buildFocusReportBytes(
      sessions: allSessions,
      allTasks: allTasks,
      spaces: spaces,
      isFa: true,
    );
    expect(faPdf.length, greaterThan(1500));
    expect(utf8.decode(faPdf.sublist(0, 4), allowMalformed: true), '%PDF');

    final enPdf = await service.buildFocusReportBytes(
      sessions: allSessions,
      allTasks: allTasks,
      spaces: spaces,
      isFa: false,
    );
    expect(enPdf.length, greaterThan(1500));
    expect(utf8.decode(enPdf.sublist(0, 4), allowMalformed: true), '%PDF');
  });
}
