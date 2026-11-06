import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/core/calculators/habit_quant_calculator.dart';
import 'package:meaxis/data/models/habit.dart';

int stamp(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch;

Habit habit({
  int target = 1,
  String period = 'day',
  String unit = 'times',
}) {
  return Habit(
    id: 'h1',
    title: 'Зарядка',
    createdAt: DateTime(2026, 1, 1),
    targetCount: target,
    period: period,
    unit: unit,
  );
}

void main() {
  group('HabitQuantCalculator', () {
    test('дневная привычка считает серию по дням', () {
      final today = DateTime(2026, 3, 15);
      final values = <int, int>{
        for (var i = 0; i < 5; i++) stamp(today.subtract(Duration(days: i))): 1,
      };
      expect(HabitQuantCalculator.streak(habit(), values, today: today), 5);
    });

    test('недельная привычка 3/нед не рвёт серию в дни отдыха', () {
      final today = DateTime(2026, 3, 15);
      final weekly = habit(target: 3, period: 'week');
      final values = <int, int>{};
      // Четыре полные недели: ровно 3 отметки в каждой, с пропусками.
      var weekStart = HabitQuantCalculator.periodStart(weekly, today);
      for (var week = 0; week < 4; week++) {
        for (final offset in <int>[0, 2, 4]) {
          values[stamp(weekStart.add(Duration(days: offset)))] = 1;
        }
        weekStart = weekStart.subtract(const Duration(days: 7));
      }
      expect(HabitQuantCalculator.streak(weekly, values, today: today), 4);
    });

    test('недельная привычка без набранной нормы прерывает серию', () {
      final today = DateTime(2026, 3, 15);
      final weekly = habit(target: 3, period: 'week');
      final values = <int, int>{};
      final thisWeek = HabitQuantCalculator.periodStart(weekly, today);
      // Прошлая неделя набрана, позапрошлая — только 1 из 3.
      final lastWeek = thisWeek.subtract(const Duration(days: 7));
      for (final offset in <int>[0, 2, 4]) {
        values[stamp(lastWeek.add(Duration(days: offset)))] = 1;
      }
      values[stamp(thisWeek.subtract(const Duration(days: 14)))] = 1;
      expect(HabitQuantCalculator.streak(weekly, values, today: today), 1);
    });

    test('текущая неполная неделя не считается, но и не рвёт серию', () {
      final today = DateTime(2026, 3, 15);
      final weekly = habit(target: 3, period: 'week');
      final values = <int, int>{};
      final thisWeek = HabitQuantCalculator.periodStart(weekly, today);
      final lastWeek = thisWeek.subtract(const Duration(days: 7));
      for (final offset in <int>[0, 2, 4]) {
        values[stamp(lastWeek.add(Duration(days: offset)))] = 1;
      }
      // На текущей неделе только одна отметка из трёх.
      values[stamp(thisWeek)] = 1;
      expect(HabitQuantCalculator.streak(weekly, values, today: today), 1);
    });

    test('дневная привычка с целью 3 не считается выполненной за 1 отметку', () {
      final today = DateTime(2026, 3, 15);
      final values = <int, int>{stamp(today): 1};
      final daily3 = habit(target: 3);
      expect(HabitQuantCalculator.streak(daily3, values, today: today), 0);
      expect(
        HabitQuantCalculator.progressFor(daily3, values, today).isDone,
        isFalse,
      );
    });

    test('старая отметка с value = 0 считается выполнением дня', () {
      final today = DateTime(2026, 3, 15);
      final values = <int, int>{stamp(today): 0};
      expect(HabitQuantCalculator.dayValue(habit(), values, today), 1);
      expect(HabitQuantCalculator.streak(habit(), values, today: today), 1);
    });

    test('минутная привычка накапливает значение периода', () {
      final today = DateTime(2026, 3, 15);
      final values = <int, int>{
        stamp(today): 20,
        stamp(today.subtract(const Duration(days: 1))): 15,
      };
      final minutes = habit(target: 30, period: 'week', unit: 'minutes');
      final progress = HabitQuantCalculator.progressFor(minutes, values, today);
      expect(progress.value, 35);
      expect(progress.isDone, isTrue);
      expect(progress.ratio, 1.0);
    });
  });
}
