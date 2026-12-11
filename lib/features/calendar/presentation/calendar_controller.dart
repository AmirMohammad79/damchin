import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/theme/damchin_tokens.dart';

enum CalendarViewMode { month, week }

@immutable
class CalendarUiState {
  final DateTime selectedDate;
  final CalendarViewMode viewMode;

  const CalendarUiState({
    required this.selectedDate,
    this.viewMode = CalendarViewMode.week,
  });

  CalendarUiState copyWith({
    DateTime? selectedDate,
    CalendarViewMode? viewMode,
  }) {
    return CalendarUiState(
      selectedDate: selectedDate ?? this.selectedDate,
      viewMode: viewMode ?? this.viewMode,
    );
  }
}

class CalendarController extends Notifier<CalendarUiState> {
  @override
  CalendarUiState build() {
    final now = DateTime.now();
    return CalendarUiState(
      selectedDate: DateTime(now.year, now.month, now.day),
      viewMode: CalendarViewMode.week,
    );
  }

  void selectDate(DateTime date) {
    state = state.copyWith(selectedDate: DateTime(date.year, date.month, date.day));
  }

  void setViewMode(CalendarViewMode mode) {
    state = state.copyWith(viewMode: mode);
  }

  void shiftPeriod(int delta, {required bool isJalali}) {
    final current = state.selectedDate;
    if (state.viewMode == CalendarViewMode.week) {
      selectDate(current.add(Duration(days: delta * 7)));
      return;
    }

    if (isJalali) {
      final j = Jalali.fromDateTime(current);
      final totalMonths = (j.year * 12 + (j.month - 1)) + delta;
      final newYear = totalMonths ~/ 12;
      final newMonth = (totalMonths % 12) + 1;
      final temp = Jalali(newYear, newMonth, 1);
      final safeDay = j.day.clamp(1, temp.monthLength);
      selectDate(Jalali(newYear, newMonth, safeDay).toDateTime());
    } else {
      final nextMonth = DateTime(current.year, current.month + delta, 1);
      final maxDay = DateUtils.getDaysInMonth(nextMonth.year, nextMonth.month);
      selectDate(DateTime(nextMonth.year, nextMonth.month, current.day.clamp(1, maxDay)));
    }
  }
}

final calendarControllerProvider =
    NotifierProvider<CalendarController, CalendarUiState>(CalendarController.new);

@immutable
class CalendarDayCell {
  final DateTime date;
  final int displayDay;
  final bool isCurrentMonth;
  final bool isWeekend;
  final Color? indicatorDotColor;

  const CalendarDayCell({
    required this.date,
    required this.displayDay,
    required this.isCurrentMonth,
    required this.isWeekend,
    this.indicatorDotColor,
  });
}

abstract final class DamchinCalendarGridBuilder {
  static List<String> weekdayHeaders({required bool isFa}) {
    return isFa
        ? const ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  }

  static String shortWeekdayName(DateTime date, {required bool isFa}) {
    if (isFa) return Jalali.fromDateTime(date).formatter.wN;
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[date.weekday - 1];
  }

  static String localizedDayNumber(DateTime date, {required bool isFa}) {
    return (isFa ? Jalali.fromDateTime(date).day : date.day).toString();
  }

  static Color? resolveDotColor(List<TaskWithDetails> dayTasks) {
    if (dayTasks.isEmpty) return null;
    if (dayTasks.any((t) => !t.task.isCompleted && t.task.priority == TaskPriority.urgent)) {
      return DamchinColors.urgentCoral;
    }
    if (dayTasks.every((t) => t.task.isCompleted)) return DamchinColors.doneEmerald;
    if (dayTasks.any((t) => t.task.isRoutine)) return DamchinColors.routineAmber;
    return DamchinColors.lightPrimary;
  }

  static List<CalendarDayCell> buildCells({
    required DateTime anchorDate,
    required CalendarViewMode mode,
    required bool isFa,
    required Map<String, List<TaskWithDetails>> tasksByDateKey,
  }) {
    if (mode == CalendarViewMode.week) {
      final offsetToStart = isFa ? (anchorDate.weekday + 1) % 7 : anchorDate.weekday - 1;
      final weekStart = DateTime(anchorDate.year, anchorDate.month, anchorDate.day - offsetToStart);

      if (!isFa) {
        return List.generate(7, (i) {
          final d = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
          final key = DamchinDatabase.toDateKey(d);
          return CalendarDayCell(
            date: d,
            displayDay: d.day,
            isCurrentMonth: true,
            isWeekend: i == 5 || i == 6,
            indicatorDotColor: resolveDotColor(tasksByDateKey[key] ?? const []),
          );
        });
      }

      final jStart = Jalali.fromDateTime(weekStart);
      var jYear = jStart.year;
      var jMonth = jStart.month;
      var jDay = jStart.day;
      var jMonthLen = jStart.monthLength;

      return List.generate(7, (i) {
        final d = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
        final key = DamchinDatabase.toDateKey(d);
        final displayDay = jDay;
        jDay++;
        if (jDay > jMonthLen) {
          jDay = 1;
          jMonth++;
          if (jMonth > 12) {
            jMonth = 1;
            jYear++;
          }
          jMonthLen = Jalali(jYear, jMonth, 1).monthLength;
        }
        return CalendarDayCell(
          date: d,
          displayDay: displayDay,
          isCurrentMonth: true,
          isWeekend: i == 6,
          indicatorDotColor: resolveDotColor(tasksByDateKey[key] ?? const []),
        );
      });
    }

    if (isFa) {
      final jAnchor = Jalali.fromDateTime(anchorDate);
      final firstOfMonth = Jalali(jAnchor.year, jAnchor.month, 1);
      final firstDate = firstOfMonth.toDateTime();
      final leadingEmpty = (firstDate.weekday + 1) % 7;
      final daysInMonth = firstOfMonth.monthLength;
      final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

      final prevYear = jAnchor.month == 1 ? jAnchor.year - 1 : jAnchor.year;
      final prevMonth = jAnchor.month == 1 ? 12 : jAnchor.month - 1;
      final prevMonthLen = Jalali(prevYear, prevMonth, 1).monthLength;

      return List.generate(totalCells, (i) {
        final offsetFromFirst = i - leadingEmpty;
        final d = DateTime(firstDate.year, firstDate.month, firstDate.day + offsetFromFirst);
        final key = DamchinDatabase.toDateKey(d);
        final int displayDay;
        final bool isCurrentMonth;
        if (offsetFromFirst < 0) {
          displayDay = prevMonthLen + 1 + offsetFromFirst;
          isCurrentMonth = false;
        } else if (offsetFromFirst < daysInMonth) {
          displayDay = offsetFromFirst + 1;
          isCurrentMonth = true;
        } else {
          displayDay = offsetFromFirst - daysInMonth + 1;
          isCurrentMonth = false;
        }
        return CalendarDayCell(
          date: d,
          displayDay: displayDay,
          isCurrentMonth: isCurrentMonth,
          isWeekend: (i % 7) == 6,
          indicatorDotColor: resolveDotColor(tasksByDateKey[key] ?? const []),
        );
      });
    } else {
      final firstDate = DateTime(anchorDate.year, anchorDate.month, 1);
      final leadingEmpty = firstDate.weekday - 1;
      final daysInMonth = DateUtils.getDaysInMonth(anchorDate.year, anchorDate.month);
      final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

      return List.generate(totalCells, (i) {
        final d = DateTime(firstDate.year, firstDate.month, firstDate.day + (i - leadingEmpty));
        final key = DamchinDatabase.toDateKey(d);
        return CalendarDayCell(
          date: d,
          displayDay: d.day,
          isCurrentMonth: d.month == anchorDate.month,
          isWeekend: (i % 7) >= 5,
          indicatorDotColor: resolveDotColor(tasksByDateKey[key] ?? const []),
        );
      });
    }
  }
}

final calendarCellsProvider = Provider.family<List<CalendarDayCell>, bool>((ref, isFa) {
  final viewMode = ref.watch(calendarControllerProvider.select((s) => s.viewMode));
  final periodAnchor = ref.watch(
    calendarControllerProvider.select((s) {
      final d = s.selectedDate;
      if (s.viewMode == CalendarViewMode.week) {
        final offset = isFa ? (d.weekday + 1) % 7 : d.weekday - 1;
        return DateTime(d.year, d.month, d.day - offset);
      }
      if (isFa) {
        final j = Jalali.fromDateTime(d);
        return Jalali(j.year, j.month, 1).toDateTime();
      }
      return DateTime(d.year, d.month, 1);
    }),
  );
  final tasksByDate = ref.watch(tasksByDateKeyProvider);

  return DamchinCalendarGridBuilder.buildCells(
    anchorDate: periodAnchor,
    mode: viewMode,
    isFa: isFa,
    tasksByDateKey: tasksByDate,
  );
});

final tasksByDateKeyProvider = Provider<Map<String, List<TaskWithDetails>>>((ref) {
  final allTasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
  final map = <String, List<TaskWithDetails>>{};
  for (final item in allTasks) {
    final d = item.task.scheduledDate;
    if (d == null) continue;
    map.putIfAbsent(DamchinDatabase.toDateKey(d), () => []).add(item);
  }
  return map;
});

final selectedDayScheduledTasksProvider = Provider<List<TaskWithDetails>>((ref) {
  final selected = ref.watch(calendarControllerProvider.select((s) => s.selectedDate));
  final byDate = ref.watch(tasksByDateKeyProvider);
  final list = (byDate[DamchinDatabase.toDateKey(selected)] ?? const [])
      .where((e) => e.task.startMinuteOfDay != null)
      .toList()
    ..sort((a, b) => (a.task.startMinuteOfDay ?? 0).compareTo(b.task.startMinuteOfDay ?? 0));
  return list;
});

final unscheduledTasksProvider = Provider<List<TaskWithDetails>>((ref) {
  final allTasks = ref.watch(allActiveTasksProvider).valueOrNull ?? const [];
  return allTasks.where((e) => !e.task.isCompleted && e.task.startMinuteOfDay == null).toList();
});

final inboxCountProvider = Provider<int>((ref) {
  final spaces = ref.watch(spacesWithCountsProvider).valueOrNull ?? const [];
  for (final sp in spaces) {
    if (sp.space.systemKey == 'inbox') return sp.taskCount;
  }
  return 0;
});
