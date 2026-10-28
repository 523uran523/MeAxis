class TaskReminder {
  const TaskReminder({
    required this.id,
    required this.taskId,
    required this.triggerAt,
    this.kind = 'exact',
    this.snoozedUntil,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final DateTime triggerAt;
  final String kind;
  final DateTime? snoozedUntil;
  final DateTime createdAt;

  TaskReminder copyWith({
    String? id,
    String? taskId,
    DateTime? triggerAt,
    String? kind,
    DateTime? snoozedUntil,
    DateTime? createdAt,
  }) {
    return TaskReminder(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      triggerAt: triggerAt ?? this.triggerAt,
      kind: kind ?? this.kind,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'task_id': taskId,
        'trigger_at': _civilEpoch(triggerAt),
        'kind': kind,
        'snoozed_until':
            snoozedUntil == null ? null : _civilEpoch(snoozedUntil!),
        'created_at': _civilEpoch(createdAt),
      };

  factory TaskReminder.fromMap(Map<String, Object?> m) => TaskReminder(
        id: m['id'] as String,
        taskId: m['task_id'] as String,
        triggerAt: _fromCivil(m['trigger_at'] as int? ?? 0),
        kind: m['kind'] as String? ?? 'exact',
        snoozedUntil: m['snoozed_until'] == null
            ? null
            : _fromCivil(m['snoozed_until'] as int),
        createdAt: _fromCivil(m['created_at'] as int? ?? 0),
      );
}

int _civilEpoch(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day, value.hour, value.minute,
            value.second, value.millisecond)
        .millisecondsSinceEpoch;

DateTime _fromCivil(int value) =>
    DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);