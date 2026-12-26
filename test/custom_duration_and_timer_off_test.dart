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
import 'package:damchin/core/services/focus_audio_service.dart';
import 'package:damchin/core/services/history_pdf_service.dart';
import 'package:damchin/core/services/local_alarm_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/core/widgets/damchin_duration_picker_dialog.dart';
import 'package:damchin/features/focus/presentation/focus_controller.dart';
import 'package:damchin/features/focus/presentation/focus_screen.dart';
import 'package:damchin/features/task_editor/presentation/task_editor_sheet.dart';
import 'package:damchin/features/today/presentation/task_detail_dialog.dart';

class _TrackingAlarmService extends LocalAlarmService {
  final List<String> cancelledTaskIds = [];

  @override
  Future<void> initialize() async {}

  @override
  Future<AlarmPermissionStatus> checkPermissionsStatus() async =>
      const AlarmPermissionStatus(
        platformSupported: true,
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );

  @override
  Future<bool> ensurePermissions({bool requestExact = true}) async => true;

  @override
  Future<void> cancelTaskAlarm(String taskId) async {
    cancelledTaskIds.add(taskId);
  }
}

class _NoopAudioService extends FocusAudioService {
  @override
  Future<void> setRainSound(bool enabled) async {}

  @override
  Future<void> setKeepScreenAwake(bool enabled) async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets(
    'Task editor allows turning off existing task alarm and setting custom hours/minutes duration',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'damchin_initial_seed_v1_done': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeAlarms = _TrackingAlarmService();

      final today = DateTime.now();
      final scheduled = DateTime(today.year, today.month, today.day);
      final existingAlarm = DateTime(today.year, today.month, today.day, 16, 45);

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 'task_custom_1',
          title: 'توسعه ماژول زمان‌بندی',
          spaceId: 'space_work',
          scheduledDate: Value(scheduled),
          startMinuteOfDay: const Value(16 * 60 + 45),
          alarmTime: Value(existingAlarm),
          durationMinutes: const Value(45),
        ),
        const [],
      );

      final item = (await db.watchAllActiveTasks().first).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            localAlarmServiceProvider.overrideWithValue(fakeAlarms),
          ],
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: DamchinTaskEditorSheet(existingTask: item),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Turn off existing alarm
      final clearAlarmFinder =
          find.byKey(const ValueKey('task_editor_clear_alarm_btn'));
      expect(clearAlarmFinder, findsOneWidget);
      await tester.ensureVisible(clearAlarmFinder);
      await tester.pumpAndSettle();
      await tester.tap(clearAlarmFinder);
      await tester.pumpAndSettle();

      expect(clearAlarmFinder, findsNothing);
      expect(find.textContaining('خاموش'), findsWidgets);

      // 2. Customize task hours & minutes freely (3 hours 25 minutes)
      final durationPill =
          find.byKey(const ValueKey('task_editor_duration_pill'));
      await tester.ensureVisible(durationPill);
      await tester.pumpAndSettle();
      await tester.tap(durationPill);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('duration_hours_field')),
        '3',
      );
      await tester.enterText(
        find.byKey(const ValueKey('duration_minutes_field')),
        '25',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('duration_confirm_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('۳ ساعت و ۲۵ دقیقه'), findsOneWidget);

      await tester.tap(find.text('ذخیره کار'));
      await tester.pumpAndSettle();

      final saved = (await db.watchAllActiveTasks().first).first.task;
      expect(saved.alarmTime, isNull);
      expect(saved.startMinuteOfDay, isNull);
      expect(saved.durationMinutes, 3 * 60 + 25);
      expect(fakeAlarms.cancelledTaskIds, contains('task_custom_1'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'TaskDetailDialog clears task alarm directly when clear button is tapped',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'damchin_initial_seed_v1_done': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeAlarms = _TrackingAlarmService();

      final today = DateTime.now();
      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 'task_detail_alarm',
          title: 'مرور نوت‌ها',
          spaceId: 'space_study',
          scheduledDate: Value(DateTime(today.year, today.month, today.day)),
          startMinuteOfDay: const Value(14 * 60),
          alarmTime: Value(DateTime(today.year, today.month, today.day, 14, 0)),
          durationMinutes: const Value(135),
        ),
        const [],
      );
      final item = (await db.watchAllActiveTasks().first).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            localAlarmServiceProvider.overrideWithValue(fakeAlarms),
          ],
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: DamchinTaskDetailDialog(
                taskId: 'task_detail_alarm',
                initialItem: item,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('۲ ساعت و ۱۵ دقیقه'), findsOneWidget);
      final detailClear =
          find.byKey(const ValueKey('task_detail_clear_alarm_btn'));
      expect(detailClear, findsOneWidget);

      await tester.tap(detailClear);
      await tester.pumpAndSettle();

      final updated = (await db.watchAllActiveTasks().first).first.task;
      expect(updated.alarmTime, isNull);
      expect(updated.startMinuteOfDay, isNull);
      expect(fakeAlarms.cancelledTaskIds, contains('task_detail_alarm'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'FocusScreen two-mode (Pomodoro / Custom Timer) configures custom hours, records session in history & stats, and builds PDFs cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'damchin_initial_seed_v1_done': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db.upsertTaskWithSubtasks(
        TasksCompanion.insert(
          id: 'focus_task_1',
          title: 'طراحی سیستم جدید',
          spaceId: 'space_work',
        ),
        const [],
      );

      final container = ProviderContainer(
        overrides: [
          damchinDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          focusAudioServiceProvider.overrideWithValue(_NoopAudioService()),
        ],
      );
      addTearDown(container.dispose);

      container.read(focusControllerProvider.notifier).setLinkedTask('focus_task_1');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const FocusScreen(bottomNavigationBar: SizedBox(height: 60)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Custom Timer mode tab
      await tester.tap(find.byKey(const ValueKey('focus_mode_custom')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(container.read(focusControllerProvider).preset, FocusPreset.custom);

      // Customize 2h 10m focus & 0m break (no break)
      await tester.tap(find.byKey(const ValueKey('preset_custom_pill')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('focus_custom_hours_field')),
        '2',
      );
      await tester.enterText(
        find.byKey(const ValueKey('focus_custom_minutes_field')),
        '10',
      );
      await tester.enterText(
        find.byKey(const ValueKey('focus_break_minutes_field')),
        '0',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('duration_confirm_btn')));
      await tester.pumpAndSettle();

      final focusState = container.read(focusControllerProvider);
      expect(focusState.preset, FocusPreset.custom);
      expect(focusState.totalSeconds, (2 * 60 + 10) * 60);
      expect(focusState.customBreakMinutes, 0);
      expect(find.text('۰۲:۱۰:۰۰'), findsOneWidget);
      expect(find.textContaining('بدون استراحت'), findsOneWidget);

      // Complete session cleanly -> records 130m FocusPreset.custom session & skips 0m break
      await container
          .read(focusControllerProvider.notifier)
          .completeCurrentSession(autoTriggered: true);
      await tester.pumpAndSettle();

      expect(container.read(focusControllerProvider).isBreakPhase, isFalse);
      final sessions = await container.read(allFocusSessionsProvider.future);
      expect(sessions.length, 1);
      expect(sessions.first.preset, FocusPreset.custom);
      expect(sessions.first.durationMinutes, 130);

      // Verify custom session appears in Focus history UI, Vault Stats, and both PDF reports
      expect(find.text('تایمر شخصی'), findsWidgets);
      final stats = container.read(localVaultStatsProvider);
      expect(stats.totalFocusMinutes, 130);

      final spaces = container.read(spacesWithCountsProvider).valueOrNull ?? const [];
      final habits = container.read(habitsWithLogsProvider).valueOrNull ?? const [];
      final pdfService = HistoryPdfService(db);

      final focusPdfBytes = await pdfService.buildFocusReportBytes(
        sessions: sessions,
        allTasks: await container.read(allActiveTasksProvider.future),
        spaces: spaces,
        isFa: true,
      );
      expect(focusPdfBytes.length, greaterThan(5000));
      expect(ascii.decode(focusPdfBytes.sublist(0, 7)), '%PDF-1.');

      final historyPdfBytes = await pdfService.buildHistoryReportBytes(
        stats: stats,
        spaces: spaces,
        habits: habits,
        isFa: true,
      );
      expect(historyPdfBytes.length, greaterThan(5000));
      expect(ascii.decode(historyPdfBytes.sublist(0, 7)), '%PDF-1.');

      // Also check detaching linked task
      await tester.tap(find.text('تغییر'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('focus_unlink_task_btn')));
      await tester.pumpAndSettle();
      expect(container.read(focusControllerProvider).linkedTaskId, isNull);

      // Switch back to Pomodoro mode
      await tester.tap(find.byKey(const ValueKey('focus_mode_pomodoro')));
      await tester.pumpAndSettle();
      expect(container.read(focusControllerProvider).preset, FocusPreset.classic25);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  for (final vp in const [
    (name: 'compact 320x568 @ 1.3x', size: Size(320, 568), scale: 1.3),
    (name: 'tablet 840x1024 @ 1.15x', size: Size(840, 1024), scale: 1.15),
  ]) {
    testWidgets(
      'New custom duration dialogs and custom Focus mode fit cleanly without overflow on ${vp.name}',
      (tester) async {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'damchin_initial_seed_v1_done': true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = DamchinDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        final container = ProviderContainer(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            focusAudioServiceProvider.overrideWithValue(_NoopAudioService()),
          ],
        );
        addTearDown(container.dispose);

        container.read(focusControllerProvider.notifier).setCustomDurations(
              focusMinutes: 135,
              breakMinutes: 15,
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: DamchinTheme.light(),
              locale: const Locale('fa'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(vp.scale),
                ),
                child: child!,
              ),
              home: const FocusScreen(bottomNavigationBar: SizedBox(height: 60)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('preset_custom_pill')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('duration_confirm_btn')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: DamchinTheme.light(),
              locale: const Locale('fa'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(vp.scale),
                ),
                child: child!,
              ),
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => showDamchinDurationPickerDialog(
                      ctx,
                      initialMinutes: 150,
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      },
    );
  }
}
