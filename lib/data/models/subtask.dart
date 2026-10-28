class Subtask {
  const Subtask({
    required this.id,
    required this.taskId,
    required this.title,
    this.done = false,
    this.sortOrder = 0,
  });

  final String id;
  final String taskId;
  final String title;
  final bool done;
  final double sortOrder;

  Subtask copyWith({
    String? id,
    String? taskId,
    String? title,
    bool? done,
    double? sortOrder,
  }) {
    return Subtask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      done: done ?? this.done,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'task_id': taskId,
        'title': title,
        'done': done ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Subtask.fromMap(Map<String, Object?> m) => Subtask(
        id: m['id'] as String,
        taskId: m['task_id'] as String,
        title: m['title'] as String,
        done: (m['done'] as int? ?? 0) == 1,
        sortOrder: (m['sort_order'] as num?)?.toDouble() ?? 0,
      );
}