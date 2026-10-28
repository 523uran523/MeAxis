import 'package:flutter/material.dart';
import '../../../data/models/task.dart';

/// Extensions для FocusStore, добавляющие логику для экрана "Сегодня"
extension FocusStoreToday on FocusStore {
  /// Просроченные задачи
  List<Task> get overdueTasks {
    final now = DateTime.now();
    return allTasks
        .where((t) =>
            t.deadline != null &&
            t.deadline!.isBefore(now) &&
            t.status != 'done')
        .toList();
  }

  /// Задачи на сегодня
  List<Task> get todayTasks {
    final now = DateTime.now();
    return allTasks
        .where((t) =>
            t.deadline != null &&
            t.deadline!.year == now.year &&
            t.deadline!.month == now.month &&
            t.deadline!.day == now.day &&
            t.status != 'done')
        .toList();
  }

  /// Задачи без даты (приоритетные)
  List<Task> get noDueDateTasks {
    return allTasks
        .where((t) => t.deadline == null && t.status != 'done')
        .toList()
        .sublist(0, (allTasks.length.clamp(0, 5)));
  }

  /// Привычки на сегодня (все не архивированные)
  List<Task> get todayRoutines {
    return allTasks
        .where((t) => t.archived == false && t.status != 'done')
        .take(10)
        .toList();
  }

  /// Задачи на завтра
  List<Task> get tomorrowTasks {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return allTasks
        .where((t) =>
            t.deadline != null &&
            t.deadline!.year == tomorrow.year &&
            t.deadline!.month == tomorrow.month &&
            t.deadline!.day == tomorrow.day)
        .toList();
  }
}
