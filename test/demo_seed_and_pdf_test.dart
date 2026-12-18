import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/demo/damchin_demo_seed.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/services/history_pdf_service.dart';
import 'package:damchin/core/settings/app_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('DamchinDemoSeed produces consistent 14-day stats (275m focus, 3 habits, valid PDF)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await DamchinDemoSeed.seedShowcaseState(db: db, prefs: prefs);

    final container = ProviderContainer(
      overrides: [
        damchinDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await container.read(allActiveTasksProvider.future);
    await container.read(spacesWithCountsProvider.future);
    await container.read(habitsWithLogsProvider.future);
    await container.read(weeklyFocusSessionsProvider.future);
    await container.read(allFocusSessionsProvider.future);

    final stats = container.read(localVaultStatsProvider);
    final spaces = container.read(spacesWithCountsProvider).valueOrNull ?? const [];
    final habits = container.read(habitsWithLogsProvider).valueOrNull ?? const [];

    expect(stats.totalFocusMinutes, 275);
    expect(habits.length, 3);
    expect(stats.allCompletedTasks.length, greaterThanOrEqualTo(35));

    final pdfService = HistoryPdfService(db);
    final bytes = await pdfService.buildHistoryReportBytes(
      stats: stats,
      spaces: spaces,
      habits: habits,
      isFa: true,
    );
    expect(bytes.length, greaterThan(10000));
    expect(ascii.decode(bytes.sublist(0, 7)), '%PDF-1.');
  });
}
