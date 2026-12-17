import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/database/damchin_database.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:damchin/core/providers/damchin_providers.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/features/spaces_habits/presentation/spaces_habits_screen.dart';

void main() {
  test('DamchinDatabase.calculateStreak applies grace period and ignores future dates', () async {
    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final twoDaysAgo = DateTime(today.year, today.month, today.day - 2);
    final threeDaysAgo = DateTime(today.year, today.month, today.day - 3);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);

    await db.addHabit(
      HabitsCompanion.insert(
        id: 'h_grace',
        title: 'مطالعه شبانه',
        streakDays: const Value(0),
      ),
    );

    // Log 3 consecutive days ending yesterday (today not logged yet).
    await db.toggleHabitForDate('h_grace', threeDaysAgo);
    await db.toggleHabitForDate('h_grace', twoDaysAgo);
    await db.toggleHabitForDate('h_grace', yesterday);

    var habits = await db.watchHabitsWithLogs().first;
    expect(habits.first.habit.streakDays, 3);
    expect(habits.first.currentStreak(referenceDay: today), 3);

    // Future date toggle is ignored.
    await db.toggleHabitForDate('h_grace', tomorrow);
    habits = await db.watchHabitsWithLogs().first;
    expect(habits.first.isCompletedOn(tomorrow), isFalse);
    expect(habits.first.currentStreak(referenceDay: today), 3);

    // Checking today advances streak from 3 to 4; unchecking falls back to 3.
    await db.toggleHabitForDate('h_grace', today);
    habits = await db.watchHabitsWithLogs().first;
    expect(habits.first.currentStreak(referenceDay: today), 4);

    await db.toggleHabitForDate('h_grace', today);
    habits = await db.watchHabitsWithLogs().first;
    expect(habits.first.currentStreak(referenceDay: today), 3);

    // If neither today nor yesterday is completed, streak expires to 0 automatically.
    expect(
      DamchinDatabase.calculateStreak(
        {DamchinDatabase.toDateKey(twoDaysAgo)},
        referenceDay: today,
      ),
      0,
    );
  });

  testWidgets('SpacesHabitsScreen shows weekday labels, live grace-period streak, and zeroes stale streaks', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DamchinDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    // Habit 1: stale stored streakDays = 7 in DB, but NO logs on today or yesterday -> displays 0 days!
    await db.addHabit(
      HabitsCompanion.insert(
        id: 'h_stale',
        title: 'عادت منقضی‌شده',
        streakDays: const Value(7),
      ),
    );

    // Habit 2: logged yesterday & day before (grace period active!) -> displays 2 days!
    await db.addHabit(
      HabitsCompanion.insert(
        id: 'h_active',
        title: 'نوشیدن آب',
        streakDays: const Value(0),
      ),
    );
    await db.toggleHabitForDate('h_active', DateTime(today.year, today.month, today.day - 2));
    await db.toggleHabitForDate('h_active', yesterday);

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
          home: const SpacesHabitsScreen(
            bottomNavigationBar: SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('۰ روز'), findsOneWidget);
    expect(find.text('۲ روز'), findsOneWidget);
    // Weekday letters appear below the 7 dots
    expect(find.text('ش'), findsWidgets);
    expect(find.text('ج'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
