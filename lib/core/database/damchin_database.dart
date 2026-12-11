import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'damchin_database.g.dart';

enum TaskPriority { low, medium, high, urgent }
enum FocusPreset { classic25, deep50, freeflow }

class Spaces extends Table {
  TextColumn get id => text()();
  TextColumn get systemKey => text().nullable()();
  TextColumn get titleFa => text()();
  TextColumn get titleEn => text()();
  TextColumn get iconAsset => text()();
  IntColumn get accentColorHex => integer()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get spaceId => text().references(Spaces, #id)();
  IntColumn get priority => intEnum<TaskPriority>().withDefault(const Constant(1))();
  BoolColumn get isPinnedTop3 => boolean().withDefault(const Constant(false))();
  BoolColumn get isRoutine => boolean().withDefault(const Constant(false))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();

  DateTimeColumn get scheduledDate => dateTime().nullable()();
  IntColumn get startMinuteOfDay => integer().nullable()();
  IntColumn get durationMinutes => integer().withDefault(const Constant(30))();
  DateTimeColumn get alarmTime => dateTime().nullable()();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(10))();
  TextColumn get repeatRule => text().withDefault(const Constant('none'))();

  BoolColumn get linkedToPomodoro => boolean().withDefault(const Constant(false))();
  TextColumn get localAttachmentPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Subtasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get streakDays => integer().withDefault(const Constant(0))();
  IntColumn get accentColorHex => integer().withDefault(const Constant(0xFF7B74FF))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();
  TextColumn get dateKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text().nullable()();
  TextColumn get spaceId => text().nullable()();
  IntColumn get preset => intEnum<FocusPreset>().withDefault(const Constant(0))();
  IntColumn get durationMinutes => integer()();
  DateTimeColumn get completedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class TaskWithDetails {
  final Task task;
  final Space space;
  final List<Subtask> subtasks;

  const TaskWithDetails({
    required this.task,
    required this.space,
    required this.subtasks,
  });

  int get completedSubtasksCount => subtasks.where((s) => s.isCompleted).length;
}

class SpaceWithCount {
  final Space space;
  final int taskCount;

  const SpaceWithCount({required this.space, required this.taskCount});
}

class HabitWithLogs {
  final Habit habit;
  final Set<String> completedDateKeys;

  const HabitWithLogs({required this.habit, required this.completedDateKeys});

  bool isCompletedOn(DateTime date) =>
      completedDateKeys.contains(DamchinDatabase.toDateKey(date));
}

@DriftDatabase(
  tables: [Spaces, Tasks, Subtasks, Habits, HabitLogs, FocusSessions],
)
class DamchinDatabase extends _$DamchinDatabase {
  DamchinDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'damchin_local_db'));

  @override
  int get schemaVersion => 1;

  static String toDateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedDefaultSpaces();
        },
      );

  Future<void> _seedDefaultSpaces() async {
    final defaults = [
      SpacesCompanion.insert(
        id: 'space_inbox',
        systemKey: const Value('inbox'),
        titleFa: 'صندوق',
        titleEn: 'Inbox',
        iconAsset: 'assets/vectors/06_space_inbox.svg',
        accentColorHex: 0xFF06B6D4,
        isSystem: const Value(true),
        sortOrder: const Value(0),
      ),
      SpacesCompanion.insert(
        id: 'space_work',
        systemKey: const Value('work'),
        titleFa: 'کار',
        titleEn: 'Work',
        iconAsset: 'assets/vectors/07_space_work.svg',
        accentColorHex: 0xFF4546B4,
        isSystem: const Value(true),
        sortOrder: const Value(1),
      ),
      SpacesCompanion.insert(
        id: 'space_study',
        systemKey: const Value('study'),
        titleFa: 'مطالعه',
        titleEn: 'Study',
        iconAsset: 'assets/vectors/08_space_study.svg',
        accentColorHex: 0xFFF59E0B,
        isSystem: const Value(true),
        sortOrder: const Value(2),
      ),
      SpacesCompanion.insert(
        id: 'space_health',
        systemKey: const Value('health'),
        titleFa: 'سلامت',
        titleEn: 'Health',
        iconAsset: 'assets/vectors/09_space_health.svg',
        accentColorHex: 0xFFE11D48,
        isSystem: const Value(true),
        sortOrder: const Value(3),
      ),
      SpacesCompanion.insert(
        id: 'space_personal',
        systemKey: const Value('personal'),
        titleFa: 'شخصی',
        titleEn: 'Personal',
        iconAsset: 'assets/vectors/10_space_personal.svg',
        accentColorHex: 0xFF10B981,
        isSystem: const Value(true),
        sortOrder: const Value(4),
      ),
      SpacesCompanion.insert(
        id: 'space_archive',
        systemKey: const Value('archive'),
        titleFa: 'بایگانی',
        titleEn: 'Archive',
        iconAsset: 'assets/vectors/11_space_archive.svg',
        accentColorHex: 0xFF64748B,
        isSystem: const Value(true),
        sortOrder: const Value(5),
      ),
    ];

    await batch((b) => b.insertAllOnConflictUpdate(spaces, defaults));
  }

  Stream<List<TaskWithDetails>> watchAllActiveTasks() {
    final query = select(tasks).join([
      innerJoin(spaces, spaces.id.equalsExp(tasks.spaceId)),
    ])
      ..where(tasks.isArchived.equals(false))
      ..orderBy([
        OrderingTerm(expression: tasks.isCompleted),
        OrderingTerm(expression: tasks.startMinuteOfDay),
        OrderingTerm(expression: tasks.priority, mode: OrderingMode.desc),
      ]);

    return query.watch().asyncMap((rows) async {
      final allSubtasks = await (select(subtasks)
            ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
          .get();

      final groupedSubs = <String, List<Subtask>>{};
      for (final sub in allSubtasks) {
        groupedSubs.putIfAbsent(sub.taskId, () => []).add(sub);
      }

      return rows.map((row) {
        final task = row.readTable(tasks);
        final space = row.readTable(spaces);
        return TaskWithDetails(
          task: task,
          space: space,
          subtasks: groupedSubs[task.id] ?? const [],
        );
      }).toList();
    });
  }

  Stream<List<SpaceWithCount>> watchSpacesWithCounts() {
    return select(spaces).watch().asyncMap((spaceList) async {
      final allTasks = await select(tasks).get();
      final result = <SpaceWithCount>[];

      for (final sp in spaceList..sort((a, b) => a.sortOrder.compareTo(b.sortOrder))) {
        final count = sp.systemKey == 'archive'
            ? allTasks.where((t) => t.isCompleted || t.isArchived).length
            : allTasks
                .where((t) => t.spaceId == sp.id && !t.isArchived && !t.isCompleted)
                .length;
        result.add(SpaceWithCount(space: sp, taskCount: count));
      }
      return result;
    });
  }

  Stream<List<HabitWithLogs>> watchHabitsWithLogs() {
    return select(habits).watch().asyncMap((habitList) async {
      final logs = await select(habitLogs).get();
      final byHabit = <String, Set<String>>{};
      for (final log in logs) {
        byHabit.putIfAbsent(log.habitId, () => <String>{}).add(log.dateKey);
      }
      return habitList
          .map((h) => HabitWithLogs(habit: h, completedDateKeys: byHabit[h.id] ?? {}))
          .toList();
    });
  }

  Stream<List<FocusSession>> watchFocusSessionsSince(DateTime since) {
    return (select(focusSessions)
          ..where((f) => f.completedAt.isBiggerOrEqualValue(since)))
        .watch();
  }

  Future<void> upsertTaskWithSubtasks(
    TasksCompanion taskCompanion,
    List<SubtasksCompanion> subtaskCompanions,
  ) async {
    await transaction(() async {
      await into(tasks).insertOnConflictUpdate(taskCompanion);
      final taskId = taskCompanion.id.value;
      await (delete(subtasks)..where((s) => s.taskId.equals(taskId))).go();
      if (subtaskCompanions.isNotEmpty) {
        await batch((b) => b.insertAll(subtasks, subtaskCompanions));
      }
    });
  }

  Future<void> toggleTaskCompletion(String taskId, bool isDone) async {
    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        isCompleted: Value(isDone),
        completedAt: Value(isDone ? DateTime.now() : null),
      ),
    );
  }

  Future<void> toggleSubtaskCompletion(String subtaskId, bool isDone) async {
    await (update(subtasks)..where((s) => s.id.equals(subtaskId))).write(
      SubtasksCompanion(isCompleted: Value(isDone)),
    );
  }

  Future<void> scheduleTaskOnTimeline({
    required String taskId,
    required DateTime date,
    required int startMinuteOfDay,
  }) async {
    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        scheduledDate: Value(DateTime(date.year, date.month, date.day)),
        startMinuteOfDay: Value(startMinuteOfDay),
      ),
    );
  }

  Future<void> deleteTaskById(String taskId) async {
    await (delete(tasks)..where((t) => t.id.equals(taskId))).go();
  }

  Future<void> toggleHabitForDate(String habitId, DateTime date) async {
    final key = toDateKey(date);
    final existing = await (select(habitLogs)
          ..where((l) => l.habitId.equals(habitId) & l.dateKey.equals(key)))
        .getSingleOrNull();

    await transaction(() async {
      if (existing != null) {
        await (delete(habitLogs)..where((l) => l.id.equals(existing.id))).go();
      } else {
        await into(habitLogs).insert(
          HabitLogsCompanion.insert(
            id: '${habitId}_$key',
            habitId: habitId,
            dateKey: key,
          ),
        );
      }

      final allLogs = await (select(habitLogs)
            ..where((l) => l.habitId.equals(habitId)))
          .get();
      final keys = allLogs.map((e) => e.dateKey).toSet();
      int streak = 0;
      var cursor = DateTime.now();
      while (keys.contains(toDateKey(cursor))) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }
      await (update(habits)..where((h) => h.id.equals(habitId)))
          .write(HabitsCompanion(streakDays: Value(streak)));
    });
  }

  Future<void> addHabit(HabitsCompanion companion) => into(habits).insert(companion);

  Future<void> recordFocusSession(FocusSessionsCompanion companion) =>
      into(focusSessions).insert(companion);

  Future<String> exportAllToJsonString() async {
    final payload = {
      'app': 'DamchinLocalTaskManager',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'spaces': (await select(spaces).get()).map((e) => e.toJson()).toList(),
      'tasks': (await select(tasks).get()).map((e) => e.toJson()).toList(),
      'subtasks': (await select(subtasks).get()).map((e) => e.toJson()).toList(),
      'habits': (await select(habits).get()).map((e) => e.toJson()).toList(),
      'habitLogs': (await select(habitLogs).get()).map((e) => e.toJson()).toList(),
      'focusSessions':
          (await select(focusSessions).get()).map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> restoreFromJsonString(String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    if (decoded['app'] != 'DamchinLocalTaskManager') {
      throw const FormatException('Invalid Damchin backup file');
    }

    await transaction(() async {
      await delete(habitLogs).go();
      await delete(habits).go();
      await delete(focusSessions).go();
      await delete(subtasks).go();
      await delete(tasks).go();
      await delete(spaces).go();

      final spRows = (decoded['spaces'] as List<dynamic>? ?? [])
          .map((e) => Space.fromJson(e as Map<String, dynamic>))
          .toList();
      final taskRows = (decoded['tasks'] as List<dynamic>? ?? [])
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList();
      final subRows = (decoded['subtasks'] as List<dynamic>? ?? [])
          .map((e) => Subtask.fromJson(e as Map<String, dynamic>))
          .toList();
      final habitRows = (decoded['habits'] as List<dynamic>? ?? [])
          .map((e) => Habit.fromJson(e as Map<String, dynamic>))
          .toList();
      final logRows = (decoded['habitLogs'] as List<dynamic>? ?? [])
          .map((e) => HabitLog.fromJson(e as Map<String, dynamic>))
          .toList();
      final focusRows = (decoded['focusSessions'] as List<dynamic>? ?? [])
          .map((e) => FocusSession.fromJson(e as Map<String, dynamic>))
          .toList();

      await batch((b) {
        if (spRows.isNotEmpty) b.insertAll(spaces, spRows);
        if (taskRows.isNotEmpty) b.insertAll(tasks, taskRows);
        if (subRows.isNotEmpty) b.insertAll(subtasks, subRows);
        if (habitRows.isNotEmpty) b.insertAll(habits, habitRows);
        if (logRows.isNotEmpty) b.insertAll(habitLogs, logRows);
        if (focusRows.isNotEmpty) b.insertAll(focusSessions, focusRows);
      });
    });
  }

  Future<int> getDatabaseSizeBytes() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, 'damchin_local_db.sqlite'));
      if (await dbFile.exists()) {
        return await dbFile.length();
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }
}
