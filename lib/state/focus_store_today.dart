import 'package:meaxis/state/focus_store.dart';
import 'package:meaxis/data/models/task.dart';

extension FocusStoreToday on FocusStore {
  List<Task> get overdueTasks {
    final now = DateTime.now();
    return tasks
        .where(
          (t) =>
              t.deadlineAt != null &&
              t.deadlineAt!.isBefore(now) &&
              t.status != TaskStatus.done,
        )
        .toList();
  }

  List<Task> get todayTasks {
    final now = DateTime.now();
    return tasks
        .where(
          (t) =>
              t.deadlineAt != null &&
              t.deadlineAt!.year == now.year &&
              t.deadlineAt!.month == now.month &&
              t.deadlineAt!.day == now.day &&
              t.status != TaskStatus.done,
        )
        .toList();
  }

  List<Task> get noDueDateTasks {
    return tasks
        .where((t) => t.deadlineAt == null && t.status != TaskStatus.done)
        .toList()
        .take(5)
        .toList();
  }

  List<Task> get todayRoutines {
    return tasks
        .where((t) => !t.archived && t.status != TaskStatus.done)
        .take(10)
        .toList();
  }

  List<Task> get tomorrowTasks {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return tasks
        .where(
          (t) =>
              t.deadlineAt != null &&
              t.deadlineAt!.year == tomorrow.year &&
              t.deadlineAt!.month == tomorrow.month &&
              t.deadlineAt!.day == tomorrow.day,
        )
        .toList();
  }

  Future<void> completeTask(Task task) =>
      moveTaskStatus(task.id, TaskStatus.done);
}
