class FocusSession {
  const FocusSession({
    required this.id,
    this.title,
    this.tag,
    required this.startedAt,
    this.endedAt,
    required this.durationMinutes,
    this.breakMinutes = 0,
    this.completed = true,
    this.note,
    this.taskId,
  });

  final String id;
  final String? title;
  final String? tag;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationMinutes;
  final int breakMinutes;
  final bool completed;
  final String? note;
  final String? taskId;

  FocusSession copyWith({
    Object? id = _unset,
    Object? title = _unset,
    Object? tag = _unset,
    Object? startedAt = _unset,
    Object? endedAt = _unset,
    Object? durationMinutes = _unset,
    Object? breakMinutes = _unset,
    Object? completed = _unset,
    Object? note = _unset,
    Object? taskId = _unset,
  }) {
    return FocusSession(
      id: id == _unset ? this.id : id as String,
      title: title == _unset ? this.title : title as String?,
      tag: tag == _unset ? this.tag : tag as String?,
      startedAt: startedAt == _unset ? this.startedAt : startedAt as DateTime,
      endedAt: endedAt == _unset ? this.endedAt : endedAt as DateTime?,
      durationMinutes: durationMinutes == _unset
          ? this.durationMinutes
          : durationMinutes as int,
      breakMinutes: breakMinutes == _unset
          ? this.breakMinutes
          : breakMinutes as int,
      completed: completed == _unset ? this.completed : completed as bool,
      note: note == _unset ? this.note : note as String?,
      taskId: taskId == _unset ? this.taskId : taskId as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'tag': tag,
      'started_at': _civilEpoch(startedAt),
      'ended_at': endedAt == null ? null : _civilEpoch(endedAt!),
      'duration_minutes': durationMinutes,
      'break_minutes': breakMinutes,
      'completed': completed ? 1 : 0,
      'note': note,
      'task_id': taskId,
    };
  }

  factory FocusSession.fromMap(Map<String, Object?> map) {
    return FocusSession(
      id: map['id'] as String,
      title: map['title'] as String?,
      tag: map['tag'] as String?,
      startedAt: _fromCivil(map['started_at'] as int),
      endedAt: map['ended_at'] == null
          ? null
          : _fromCivil(map['ended_at'] as int),
      durationMinutes: (map['duration_minutes'] as int?) ?? 0,
      breakMinutes: (map['break_minutes'] as int?) ?? 0,
      completed: (map['completed'] as int? ?? 1) == 1,
      note: map['note'] as String?,
      taskId: map['task_id'] as String?,
    );
  }

  static const Object _unset = Object();
}

int _civilEpoch(DateTime value) => DateTime.utc(
  value.year,
  value.month,
  value.day,
  value.hour,
  value.minute,
  value.second,
  value.millisecond,
).millisecondsSinceEpoch;

DateTime _fromCivil(int value) =>
    DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
