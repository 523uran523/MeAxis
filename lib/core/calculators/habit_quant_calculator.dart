import '../../data/models/habit.dart';

/// Прогресс привычки за период (день, неделя, месяц).
class HabitPeriodProgress {
  const HabitPeriodProgress({
    required this.periodStart,
    required this.value,
    required this.target,
  });

  final DateTime periodStart;
  final int value;
  final int target;

  bool get isDone => target > 0 && value >= target;

  double get ratio => target <= 0 ? 0 : (value / target).clamp(0.0, 1.0);
}

/// Серии и прогресс квантованных привычек.
///
/// Дневная привычка (`period = day`, `target = 1`) ведёт себя как раньше:
/// серия — это подряд идущие отмеченные дни. Для недельных и месячных привычек
/// серия считается по периодам: «3 раза в неделю × 4 недели» — это четыре
/// подряд недели, где набрано минимум 3 отметки.
class HabitQuantCalculator {
  const HabitQuantCalculator._();

  /// Значение дня из карты «день → значение».
  ///
  /// Старые отметки хранятся с `value = 0`, что означает «сделано один раз»:
  /// иначе привычки, заведённые до появления квантов, потеряли бы прогресс.
  static int dayValue(Habit habit, Map<int, int> values, DateTime day) {
    final raw = values[_stamp(day)];
    if (raw == null) return 0;
    if (raw <= 0) return 1;
    return raw;
  }

  static int _stamp(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Начало периода, в который попадает [day].
  static DateTime periodStart(Habit habit, DateTime day) {
    final date = _dateOnly(day);
    return switch (habit.period) {
      'week' => date.subtract(Duration(days: date.weekday - DateTime.monday)),
      'month' => DateTime(date.year, date.month),
      _ => date,
    };
  }

  /// Сколько набрано за период, содержащий [day].
  static int valueInPeriod(
    Habit habit,
    Map<int, int> values,
    DateTime day,
  ) {
    final start = periodStart(habit, day);
    final end = switch (habit.period) {
      'week' => start.add(const Duration(days: 7)),
      'month' => DateTime(start.year, start.month + 1),
      _ => start.add(const Duration(days: 1)),
    };
    var total = 0;
    for (var cursor = start;
        cursor.isBefore(end);
        cursor = cursor.add(const Duration(days: 1))) {
      total += dayValue(habit, values, cursor);
    }
    return total;
  }

  static HabitPeriodProgress progressFor(
    Habit habit,
    Map<int, int> values,
    DateTime day,
  ) {
    return HabitPeriodProgress(
      periodStart: periodStart(habit, day),
      value: valueInPeriod(habit, values, day),
      target: habit.targetCount,
    );
  }

  /// Серия завершённых периодов, включая текущий, если он уже набран.
  ///
  /// Дневные привычки сохраняют прежнее прощение: одна пропущенная отметка в
  /// календарной неделе не рвёт серию. Недельные и месячные привычки прощения
  /// не получают — «3 раза в неделю» либо набрано, либо нет.
  static int streak(
    Habit habit,
    Map<int, int> values, {
    required DateTime today,
    int maxPeriods = 365,
  }) {
    final start = _dateOnly(today);
    if (habit.period == 'day') {
      return _dailyStreak(habit, values, start, maxPeriods);
    }
    var count = 0;
    var cursor = periodStart(habit, start);
    // Текущий период не набран — серия ещё не порвана, просто считаем прошлые.
    if (!progressFor(habit, values, cursor).isDone) {
      cursor = _previousPeriod(habit, cursor);
    }
    for (var i = 0; i < maxPeriods; i++) {
      if (!progressFor(habit, values, cursor).isDone) break;
      count++;
      cursor = _previousPeriod(habit, cursor);
    }
    return count;
  }

  static DateTime _previousPeriod(Habit habit, DateTime start) {
    return switch (habit.period) {
      'week' => start.subtract(const Duration(days: 7)),
      'month' => DateTime(start.year, start.month - 1),
      _ => start.subtract(const Duration(days: 1)),
    };
  }

  static int _dailyStreak(
    Habit habit,
    Map<int, int> values,
    DateTime today,
    int maxPeriods,
  ) {
    var count = 0;
    var missesInWeek = 0;
    DateTime? weekStart;
    var cursor = today;
    for (var i = 0; i < maxPeriods; i++) {
      final start = cursor.subtract(
        Duration(days: cursor.weekday - DateTime.monday),
      );
      if (weekStart != start) {
        weekStart = start;
        missesInWeek = 0;
      }
      final done = dayValue(habit, values, cursor) >= habit.targetCount;
      if (done) {
        count++;
      } else if (missesInWeek < 1) {
        missesInWeek++;
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }
}
