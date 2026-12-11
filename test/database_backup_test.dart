import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/database/damchin_database.dart';

void main() {
  late DamchinDatabase db;

  setUp(() {
    db = DamchinDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds 6 default system spaces on initial creation', () async {
    final spaces = await db.watchSpacesWithCounts().first;
    expect(spaces.length, 6);
    expect(spaces.map((e) => e.space.systemKey), containsAll([
      'inbox',
      'work',
      'study',
      'health',
      'personal',
      'archive',
    ]));
  });

  test('creates task with subtasks, toggles completion, and cascades delete', () async {
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 't1',
        title: 'تست معماری',
        spaceId: 'space_work',
        priority: const Value(TaskPriority.urgent),
      ),
      [SubtasksCompanion.insert(id: 's1', taskId: 't1', title: 'زیرکار اول')],
    );

    await db.toggleTaskCompletion('t1', true);
    var active = await db.watchAllActiveTasks().first;
    expect(active.length, 1);
    expect(active.first.task.isCompleted, isTrue);
    expect(active.first.subtasks.length, 1);

    await db.deleteTaskById('t1');
    active = await db.watchAllActiveTasks().first;
    expect(active, isEmpty);
  });

  test('exports and restores full local JSON backup losslessly', () async {
    await db.upsertTaskWithSubtasks(
      TasksCompanion.insert(
        id: 'backup_task',
        title: 'پشتیبان آفلاین',
        spaceId: 'space_personal',
      ),
      const [],
    );
    await db.addHabit(HabitsCompanion.insert(id: 'h1', title: 'مطالعه'));
    await db.toggleHabitForDate('h1', DateTime.now());

    final jsonBackup = await db.exportAllToJsonString();

    await db.deleteTaskById('backup_task');
    expect(await db.watchAllActiveTasks().first, isEmpty);

    await db.restoreFromJsonString(jsonBackup);

    final restoredTasks = await db.watchAllActiveTasks().first;
    final restoredHabits = await db.watchHabitsWithLogs().first;

    expect(restoredTasks.length, 1);
    expect(restoredTasks.first.task.title, 'پشتیبان آفلاین');
    expect(restoredHabits.length, 1);
    expect(restoredHabits.first.habit.streakDays, 1);
  });
}
