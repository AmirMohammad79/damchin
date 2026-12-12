import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';
import 'package:damchin/main.dart';

void main() {
  testWidgets('Task copy works from detail popup & editor with clipboard, same-day, and tomorrow options and dedicated messages', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? clipboardContent;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>;
        clipboardContent = args['text'] as String?;
      } else if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': clipboardContent};
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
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
    final tomorrow = today.add(const Duration(days: 1));

    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'orig_task',
        title: 'مرور کد پروژه',
        note: const Value('بررسی تست‌ها و عملکرد'),
        spaceId: 'space_work',
        isCompleted: const Value(true),
        completedAt: Value(now),
        scheduledDate: Value(today),
        startMinuteOfDay: const Value(10 * 60),
      ),
      [
        SubtasksCompanion.insert(
          id: 'orig_sub_1',
          taskId: 'orig_task',
          title: 'اجرای تست واحد',
          isCompleted: const Value(true),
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

    // 1. Copy button should NOT be shown on a brand-new unsaved task
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('task_editor_copy_btn')), findsNothing);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    // 2. Tap existing task -> opens detail popup -> tap copy button -> Clipboard copy
    await tester.tap(find.text('مرور کد پروژه'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task_detail_copy_btn')));
    await tester.pumpAndSettle();

    expect(find.text('کپی و تکثیر کار'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('copy_option_clipboard')));
    await tester.pumpAndSettle();

    expect(clipboardContent, contains('مرور کد پروژه'));
    expect(clipboardContent, contains('بررسی تست‌ها و عملکرد'));
    expect(clipboardContent, contains('☑ اجرای تست واحد'));
    expect(
      find.text('متن کار «مرور کد پروژه» در کلیپ‌بورد کپی شد'),
      findsOneWidget,
    );

    // 3. Duplicate for same day from popup -> resets status/subtasks & shows copy message
    await tester.tap(find.byKey(const ValueKey('task_detail_copy_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('copy_option_same_day')));
    await tester.pumpAndSettle();

    expect(find.textContaining('کپی کار «مرور کد پروژه (کپی)»'), findsOneWidget);
    expect(find.text('مرور کد پروژه (کپی)'), findsOneWidget);

    final allAfterSameDay = await db.watchAllActiveTasks().first;
    final copiedSameDay =
        allAfterSameDay.firstWhere((t) => t.task.title == 'مرور کد پروژه (کپی)');
    expect(copiedSameDay.task.isCompleted, isFalse);
    expect(copiedSameDay.subtasks.single.isCompleted, isFalse);

    // 4. Open editor for original task and copy to tomorrow
    await tester.tap(find.text('مرور کد پروژه'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ویرایش کار'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task_editor_copy_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('copy_option_tomorrow')));
    await tester.pumpAndSettle();

    expect(find.text('کپی کار «مرور کد پروژه» برای فردا ساخته شد'), findsOneWidget);

    final allAfterTomorrow = await db.watchAllActiveTasks().first;
    final tomorrowCopies = allAfterTomorrow.where((t) {
      final d = t.task.scheduledDate;
      return d != null &&
          DateTime(d.year, d.month, d.day) == tomorrow &&
          t.task.title == 'مرور کد پروژه';
    }).toList();
    expect(tomorrowCopies.length, 1);
    expect(tomorrowCopies.single.task.isCompleted, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
