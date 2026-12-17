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
import 'package:damchin/core/widgets/damchin_date_picker_dialog.dart';
import 'package:damchin/features/task_editor/presentation/task_editor_sheet.dart';

void main() {
  testWidgets(
    'showDamchinDatePicker renders Jalali calendar in Persian, supports month change & date selection without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final anchor = DateTime(2026, 12, 16); // ۲۵ آذر ۱۴۰۵
      final targetDate = DateTime(2026, 12, 26); // ۶ دی ۱۴۰۵
      DateTime? pickedResult;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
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
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      pickedResult = await showDamchinDatePicker(
                        context: context,
                        initialDate: anchor,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2032),
                      );
                    },
                    child: const Text('OPEN_PICKER'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('OPEN_PICKER'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.byType(DamchinJalaliDatePickerDialog), findsOneWidget);
      expect(find.text('آذر ۱۴۰۵'), findsOneWidget);
      expect(find.text('ش'), findsOneWidget);
      expect(find.text('ج'), findsOneWidget);

      // Move to next Jalali month (دی ۱۴۰۵) and pick 6 Dey (2026-12-26)
      await tester.tap(find.byKey(const ValueKey('damchin_date_next_month')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('دی ۱۴۰۵'), findsOneWidget);

      final cellKey = ValueKey(
        'damchin_date_cell_${DamchinDatabase.toDateKey(targetDate)}',
      );
      await tester.ensureVisible(find.byKey(cellKey));
      await tester.tap(find.byKey(cellKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('damchin_date_confirm_btn')));
      await tester.pumpAndSettle();
      expect(pickedResult, targetDate);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'TaskEditorSheet opens Jalali date picker when scheduling task/reminder date in Persian',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DamchinDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            damchinDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: DamchinTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: DamchinTaskEditorSheet(
                initialDate: DateTime(2026, 12, 16),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final dateBtn = find.byIcon(Icons.today_rounded);
      await tester.ensureVisible(dateBtn);
      await tester.tap(dateBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DamchinJalaliDatePickerDialog), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('damchin_date_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(DamchinJalaliDatePickerDialog), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
