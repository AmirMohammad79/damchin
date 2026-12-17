import 'package:shared_preferences/shared_preferences.dart';
import 'damchin_database.dart';

/// Ensures Damchin ships with a completely clean database (no demo/test tasks,
/// habits, or focus sessions) while safely cleaning leftover dev sample IDs
/// if upgrading from a pre-release build.
abstract final class DamchinSeedData {
  static const _kLegacySeedDoneKey = 'damchin_initial_seed_v1_done';
  static const _kReleasePurgeDoneKey = 'damchin_release_sample_purge_v1_done';

  static const List<String> sampleTaskIds = [
    'task_arch',
    'task_sqlite',
    'task_walk',
    'task_backup',
    'task_unscheduled_1',
    'task_unscheduled_2',
  ];

  static const List<String> sampleHabitIds = [
    'habit_water',
    'habit_read',
  ];

  static const List<String> sampleFocusSessionIds = [
    'focus_1',
    'focus_2',
    'focus_3',
  ];

  static Future<void> purgeSampleSeedDataIfNeeded({
    required DamchinDatabase db,
    required SharedPreferences prefs,
  }) async {
    if (prefs.getBool(_kReleasePurgeDoneKey) == true) return;

    if (prefs.getBool(_kLegacySeedDoneKey) == true) {
      final hasSampleTasks = await (db.select(db.tasks)
            ..where((t) => t.id.isIn(sampleTaskIds))
            ..limit(1))
          .get();
      final hasSampleHabits = await (db.select(db.habits)
            ..where((h) => h.id.isIn(sampleHabitIds))
            ..limit(1))
          .get();
      final hasSampleSessions = await (db.select(db.focusSessions)
            ..where((f) => f.id.isIn(sampleFocusSessionIds))
            ..limit(1))
          .get();

      if (hasSampleTasks.isNotEmpty ||
          hasSampleHabits.isNotEmpty ||
          hasSampleSessions.isNotEmpty) {
        await db.transaction(() async {
          await (db.delete(db.focusSessions)
                ..where((f) => f.id.isIn(sampleFocusSessionIds)))
              .go();
          await (db.delete(db.habitLogs)
                ..where((l) => l.habitId.isIn(sampleHabitIds)))
              .go();
          await (db.delete(db.habits)
                ..where((h) => h.id.isIn(sampleHabitIds)))
              .go();
          await (db.delete(db.subtasks)
                ..where((s) => s.taskId.isIn(sampleTaskIds)))
              .go();
          await (db.delete(db.tasks)
                ..where((t) => t.id.isIn(sampleTaskIds)))
              .go();
        });
      }
    }

    await prefs.setBool(_kReleasePurgeDoneKey, true);
  }
}
