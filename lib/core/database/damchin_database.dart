import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'damchin_database.g.dart';

enum TaskPriority { low, medium, high, urgent }
enum FocusPreset { classic25, deep50, freeflow, custom }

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

  double get progressRatio {
    if (task.isCompleted) return 1.0;
    if (subtasks.isEmpty) return 0.0;
    return (completedSubtasksCount / subtasks.length).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressRatio * 100).round();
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

  int currentStreak({DateTime? referenceDay}) =>
      DamchinDatabase.calculateStreak(
        completedDateKeys,
        referenceDay: referenceDay,
      );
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
          await _createIndexes();
          await _seedDefaultSpaces();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA temp_store = MEMORY;');
          await customStatement('PRAGMA cache_size = -4000;');
          await customStatement('PRAGMA synchronous = NORMAL;');
          try {
            await customStatement('PRAGMA journal_mode = WAL;');
          } catch (_) {
            // Ignore on platforms or in-memory executors that disallow WAL.
          }
          await _createIndexes();
        },
      );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_archived_sched '
      'ON tasks (is_archived, is_completed, scheduled_date);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_space_id ON tasks (space_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_subtasks_task_sort '
      'ON subtasks (task_id, sort_order);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_habit_logs_habit_date '
      'ON habit_logs (habit_id, date_key);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_focus_sessions_completed '
      'ON focus_sessions (completed_at);',
    );
  }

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

  Future<List<TaskWithDetails>> _fetchAllActiveTasks() async {
    final query = select(tasks).join([
      innerJoin(spaces, spaces.id.equalsExp(tasks.spaceId)),
    ])
      ..where(tasks.isArchived.equals(false))
      ..orderBy([
        OrderingTerm(expression: tasks.isCompleted),
        OrderingTerm(expression: tasks.startMinuteOfDay),
        OrderingTerm(expression: tasks.priority, mode: OrderingMode.desc),
      ]);

    final rows = await query.get();
    if (rows.isEmpty) return const <TaskWithDetails>[];

    final taskIds = [for (final row in rows) row.readTable(tasks).id];
    final allSubtasks = await (select(subtasks)
          ..where((s) => s.taskId.isIn(taskIds))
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
  }

  Stream<List<TaskWithDetails>> watchAllActiveTasks() {
    return customSelect(
      'SELECT 1',
      readsFrom: {tasks, spaces, subtasks},
    ).watch().asyncMap((_) => _fetchAllActiveTasks());
  }

  Stream<List<SpaceWithCount>> watchSpacesWithCounts() {
    const sql = '''
      SELECT
        s.*,
        CASE
          WHEN s.system_key = 'archive' THEN (
            SELECT COUNT(*) FROM tasks t
            WHERE t.is_completed = 1 OR t.is_archived = 1
          )
          ELSE (
            SELECT COUNT(*) FROM tasks t
            WHERE t.space_id = s.id AND t.is_archived = 0 AND t.is_completed = 0
          )
        END AS task_count
      FROM spaces s
      ORDER BY s.sort_order ASC
    ''';

    return customSelect(sql, readsFrom: {spaces, tasks}).watch().map(
          (rows) => rows
              .map(
                (row) => SpaceWithCount(
                  space: spaces.map(row.data),
                  taskCount: row.read<int>('task_count'),
                ),
              )
              .toList(),
        );
  }

  Stream<List<HabitWithLogs>> watchHabitsWithLogs() {
    return select(habits).watch().asyncMap((habitList) async {
      if (habitList.isEmpty) return const <HabitWithLogs>[];
      final logs = await select(habitLogs).get();
      final byHabit = <String, Set<String>>{};
      for (final log in logs) {
        byHabit.putIfAbsent(log.habitId, () => <String>{}).add(log.dateKey);
      }
      return habitList
          .map((h) => HabitWithLogs(habit: h, completedDateKeys: byHabit[h.id] ?? const {}))
          .toList();
    });
  }

  Stream<List<FocusSession>> watchFocusSessionsSince(DateTime since) {
    return (select(focusSessions)
          ..where((f) => f.completedAt.isBiggerOrEqualValue(since))
          ..orderBy([(f) => OrderingTerm.desc(f.completedAt)]))
        .watch();
  }

  Stream<List<FocusSession>> watchAllFocusSessions() {
    return (select(focusSessions)
          ..orderBy([(f) => OrderingTerm.desc(f.completedAt)]))
        .watch();
  }

  Future<List<FocusSession>> getAllFocusSessions() {
    return (select(focusSessions)
          ..orderBy([(f) => OrderingTerm.desc(f.completedAt)]))
        .get();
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
    DateTime? alarmTime,
  }) async {
    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        scheduledDate: Value(DateTime(date.year, date.month, date.day)),
        startMinuteOfDay: Value(startMinuteOfDay),
        alarmTime: alarmTime == null ? const Value.absent() : Value(alarmTime),
      ),
    );
  }

  Future<void> rescheduleTaskDate({
    required String taskId,
    required DateTime date,
    DateTime? alarmTime,
  }) async {
    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        scheduledDate: Value(DateTime(date.year, date.month, date.day)),
        alarmTime: alarmTime == null ? const Value.absent() : Value(alarmTime),
      ),
    );
  }

  Future<void> clearTaskAlarm(String taskId) async {
    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      const TasksCompanion(
        alarmTime: Value(null),
        startMinuteOfDay: Value(null),
      ),
    );
  }

  Future<void> deleteTaskById(String taskId) async {
    await (delete(tasks)..where((t) => t.id.equals(taskId))).go();
  }

  static int calculateStreak(Set<String> keys, {DateTime? referenceDay}) {
    if (keys.isEmpty) return 0;
    final ref = referenceDay ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    DateTime cursor;
    if (keys.contains(toDateKey(today))) {
      cursor = today;
    } else if (keys.contains(toDateKey(yesterday))) {
      cursor = yesterday;
    } else {
      return 0;
    }

    var streak = 0;
    while (keys.contains(toDateKey(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  Future<void> toggleHabitForDate(String habitId, DateTime date) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(date.year, date.month, date.day);
    if (targetDay.isAfter(today)) return;

    final key = toDateKey(targetDay);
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
      final streak = calculateStreak(keys, referenceDay: today);
      await (update(habits)..where((h) => h.id.equals(habitId)))
          .write(HabitsCompanion(streakDays: Value(streak)));
    });
  }

  Future<void> addHabit(HabitsCompanion companion) => into(habits).insert(companion);

  Future<void> recordFocusSession(FocusSessionsCompanion companion) =>
      into(focusSessions).insert(companion);

  Future<String> exportAllToJsonString() async {
    final results = await Future.wait([
      select(spaces).get(),
      select(tasks).get(),
      select(subtasks).get(),
      select(habits).get(),
      select(habitLogs).get(),
      select(focusSessions).get(),
    ]);
    final spacesList = results[0] as List<Space>;
    final tasksList = results[1] as List<Task>;
    final subtasksList = results[2] as List<Subtask>;
    final habitsList = results[3] as List<Habit>;
    final logsList = results[4] as List<HabitLog>;
    final sessionsList = results[5] as List<FocusSession>;
    final version = schemaVersion;

    return _runEncodeBackup(
      version: version,
      spaces: spacesList,
      tasks: tasksList,
      subtasks: subtasksList,
      habits: habitsList,
      logs: logsList,
      sessions: sessionsList,
    );
  }

  static Future<String> _runEncodeBackup({
    required int version,
    required List<Space> spaces,
    required List<Task> tasks,
    required List<Subtask> subtasks,
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<FocusSession> sessions,
  }) {
    return Isolate.run(() {
      final payload = {
        'app': 'DamchinLocalTaskManager',
        'schemaVersion': version,
        'exportedAt': DateTime.now().toIso8601String(),
        'spaces': spaces.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'subtasks': subtasks.map((e) => e.toJson()).toList(),
        'habits': habits.map((e) => e.toJson()).toList(),
        'habitLogs': logs.map((e) => e.toJson()).toList(),
        'focusSessions': sessions.map((e) => e.toJson()).toList(),
      };
      return const JsonEncoder.withIndent('  ').convert(payload);
    });
  }

  static Future<_ParsedBackupPayload> _runParseBackup(String rawJson) =>
      Isolate.run(() => _parseBackupPayload(rawJson));

  Future<void> restoreFromJsonString(String rawJson) async {
    final parsed = await _runParseBackup(rawJson);

    await transaction(() async {
      await delete(habitLogs).go();
      await delete(habits).go();
      await delete(focusSessions).go();
      await delete(subtasks).go();
      await delete(tasks).go();
      await delete(spaces).go();

      await batch((b) {
        if (parsed.spaces.isNotEmpty) b.insertAll(spaces, parsed.spaces);
        if (parsed.tasks.isNotEmpty) b.insertAll(tasks, parsed.tasks);
        if (parsed.subtasks.isNotEmpty) b.insertAll(subtasks, parsed.subtasks);
        if (parsed.habits.isNotEmpty) b.insertAll(habits, parsed.habits);
        if (parsed.habitLogs.isNotEmpty) b.insertAll(habitLogs, parsed.habitLogs);
        if (parsed.focusSessions.isNotEmpty) {
          b.insertAll(focusSessions, parsed.focusSessions);
        }
      });
    });
  }

  static _ParsedBackupPayload _parseBackupPayload(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    if (decoded['app'] != 'DamchinLocalTaskManager') {
      throw const FormatException('Invalid Damchin backup file');
    }

    return _ParsedBackupPayload(
      spaces: (decoded['spaces'] as List<dynamic>? ?? const [])
          .map((e) => Space.fromJson(e as Map<String, dynamic>))
          .toList(),
      tasks: (decoded['tasks'] as List<dynamic>? ?? const [])
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtasks: (decoded['subtasks'] as List<dynamic>? ?? const [])
          .map((e) => Subtask.fromJson(e as Map<String, dynamic>))
          .toList(),
      habits: (decoded['habits'] as List<dynamic>? ?? const [])
          .map((e) => Habit.fromJson(e as Map<String, dynamic>))
          .toList(),
      habitLogs: (decoded['habitLogs'] as List<dynamic>? ?? const [])
          .map((e) => HabitLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      focusSessions: (decoded['focusSessions'] as List<dynamic>? ?? const [])
          .map((e) => FocusSession.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<int> getDatabaseSizeBytes() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, 'damchin_local_db.sqlite'));
      if (await dbFile.exists()) {
        return await dbFile.length();
      }
      final countRows = await customSelect('PRAGMA page_count;').get();
      final sizeRows = await customSelect('PRAGMA page_size;').get();
      if (countRows.isNotEmpty && sizeRows.isNotEmpty) {
        final pages = countRows.first.data.values.first as int? ?? 0;
        final pageSize = sizeRows.first.data.values.first as int? ?? 0;
        if (pages > 0 && pageSize > 0) return pages * pageSize;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }
}

class _ParsedBackupPayload {
  final List<Space> spaces;
  final List<Task> tasks;
  final List<Subtask> subtasks;
  final List<Habit> habits;
  final List<HabitLog> habitLogs;
  final List<FocusSession> focusSessions;

  const _ParsedBackupPayload({
    required this.spaces,
    required this.tasks,
    required this.subtasks,
    required this.habits,
    required this.habitLogs,
    required this.focusSessions,
  });
}
