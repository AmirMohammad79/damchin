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
  testWidgets('Navigating to Spaces and adding a new habit works without crashing', (tester) async {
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

    // Navigate to Spaces & Habits tab.
    await tester.tap(find.text('فضاها'));
    await tester.pumpAndSettle();

    expect(find.text('فضاها و عادت‌ها'), findsOneWidget);

    // Tap '+ جدید' button to open Add Habit sheet.
    await tester.tap(find.text('+ جدید'));
    await tester.pumpAndSettle();

    // Tapping save on empty field shows inline validation.
    await tester.tap(find.text('ذخیره کار'));
    await tester.pumpAndSettle();
    expect(find.text('لطفاً عنوان عادت را وارد کنید'), findsOneWidget);

    // Enter a new habit and tap Save.
    await tester.enterText(
      find.byKey(const ValueKey('add_habit_title_field')),
      'مدیتیشن ۱۰ دقیقه‌ای',
    );
    await tester.tap(find.text('ذخیره کار'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('مدیتیشن ۱۰ دقیقه‌ای'), findsOneWidget);
    expect(find.textContaining('اضافه شد'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
