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
import 'package:damchin/features/today/presentation/task_detail_dialog.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets('Task editor uses bordered title/note fields and tapping task opens detail popup with live subtask progress', (tester) async {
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
    addTearDown(db.close);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'task_sub_test',
        title: 'آماده‌سازی ارائه',
        note: const Value('مرور اسلایدهای کلیدی'),
        spaceId: 'space_work',
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(10 * 60),
      ),
      [
        SubtasksCompanion.insert(
          id: 'sub_1',
          taskId: 'task_sub_test',
          title: 'طراحی اسلاید اول',
          sortOrder: const Value(0),
        ),
        SubtasksCompanion.insert(
          id: 'sub_2',
          taskId: 'task_sub_test',
          title: 'تمرین سخنرانی',
          sortOrder: const Value(1),
        ),
      ],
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

    // Scroll task card into clear view above floating bottom nav bar
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();

    // Home card shows initial 0% progress
    expect(find.text('آماده‌سازی ارائه'), findsOneWidget);
    expect(find.text('۰%'), findsWidgets);

    // Tap task card on Home -> opens popup dialog (not editor sheet directly)
    await tester.tap(find.text('آماده‌سازی ارائه'));
    await tester.pumpAndSettle();

    expect(find.text('درصد پیشرفت'), findsOneWidget);
    expect(find.text('طراحی اسلاید اول'), findsOneWidget);
    expect(find.text('تمرین سخنرانی'), findsOneWidget);
    expect(find.text('ویرایش کار'), findsOneWidget);

    // Check off first subtask inside popup -> updates progress to 50%
    await tester.tap(find.text('طراحی اسلاید اول'));
    await tester.pumpAndSettle();

    expect(find.text('۵۰%'), findsWidgets);
    expect(find.text('۱ از ۲ انجام‌شده'), findsOneWidget);

    // Close popup -> Home card also reflects 50% and 1/2 subtasks
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    expect(find.text('۵۰%'), findsOneWidget);
    expect(find.text('۱ از ۲ زیرکار'), findsOneWidget);

    // Open New Task sheet via + FAB and verify bordered title & note fields exist
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('task_editor_title_field')),
    );
    final noteField = tester.widget<TextField>(
      find.byKey(const ValueKey('task_editor_note_field')),
    );
    expect(titleField.decoration?.enabledBorder, isA<OutlineInputBorder>());
    expect(noteField.decoration?.enabledBorder, isA<OutlineInputBorder>());

    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('DamchinTaskDetailDialog renders cleanly on compact 320px @ 1.3x', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'compact_task',
        title: 'یک کار نمونه با عنوان نسبتاً طولانی برای بررسی ریسپانسیو',
        note: const Value('یادداشت نمونه'),
        spaceId: 'space_work',
        scheduledDate: Value(DateTime(now.year, now.month, now.day)),
      ),
      [
        SubtasksCompanion.insert(
          id: 'c_sub_1',
          taskId: 'compact_task',
          title: 'زیرکار اول',
        ),
      ],
    );

    final initial = (await db.watchAllActiveTasks().first).first;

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
          home: Scaffold(
            body: DamchinTaskDetailDialog(
              taskId: 'compact_task',
              initialItem: initial,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('زیرکار اول'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
