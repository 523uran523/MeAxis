import 'dart:convert';
import 'package:flutter/widgets.dart';
import '../../l10n/app_localizations.dart';

enum TaskStatus {
  queue,
  inProgress,
  review,
  done;

  static TaskStatus fromDb(String? value) => switch (value) {
    'in_progress' => TaskStatus.inProgress,
    'review' => TaskStatus.review,
    'done' => TaskStatus.done,
    _ => TaskStatus.queue,
  };
}

enum TaskPriority {
  low,
  medium,
  high,
  urgent;

  static TaskPriority fromDb(String? value) => switch (value) {
    'low' => TaskPriority.low,
    'high' => TaskPriority.high,
    'urgent' => TaskPriority.urgent,
    _ => TaskPriority.medium,
  };
}

enum RepeatTrigger { schedule, afterCompletion }

/// Задача или событие.
///
/// Событие живёт в календаре и не участвует в канбане, статистике фокуса и
/// «задачах на сегодня»: иначе день рождения съедал бы очередь дел.
enum TaskKind {
  task,
  event;

  static TaskKind fromDb(String? value) =>
      value == 'event' ? TaskKind.event : TaskKind.task;

  String get dbValue => name;
}

extension TaskKindLabel on TaskKind {
  String label(BuildContext context) => switch (this) {
    TaskKind.task => AppLocalizations.of(context)!.taskKindTask,
    TaskKind.event => AppLocalizations.of(context)!.taskKindEvent,
  };

  String hint(BuildContext context) => switch (this) {
    TaskKind.task => AppLocalizations.of(context)!.taskKindTaskHint,
    TaskKind.event => AppLocalizations.of(context)!.taskKindEventHint,
  };
}

enum RepeatType {
  daily,
  weekly,
  monthly,
  yearly,
  weekdays,
  everyNDays,
  everyNWeeks,
  everyNMonths,
  custom,
}

class RepeatRule {
  const RepeatRule({
    required this.type,
    this.interval = 1,
    this.weekdays = const <int>[],
    this.endAt,
    this.endCount,
    this.trigger = RepeatTrigger.schedule,
    this.occurrence = 1,
  });

  final RepeatType type;
  final int interval;
  final List<int> weekdays;
  final DateTime? endAt;
  final int? endCount;
  final RepeatTrigger trigger;
  final int occurrence;

  RepeatRule copyWith({
    RepeatType? type,
    int? interval,
    List<int>? weekdays,
    DateTime? endAt,
    int? endCount,
    RepeatTrigger? trigger,
    int? occurrence,
  }) {
    return RepeatRule(
      type: type ?? this.type,
      interval: interval ?? this.interval,
      weekdays: weekdays ?? this.weekdays,
      endAt: endAt ?? this.endAt,
      endCount: endCount ?? this.endCount,
      trigger: trigger ?? this.trigger,
      occurrence: occurrence ?? this.occurrence,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'interval': interval,
    'weekdays': weekdays,
    'endAt': endAt?.millisecondsSinceEpoch,
    'endCount': endCount,
    'trigger': trigger.name,
    'occurrence': occurrence,
  };

  factory RepeatRule.fromJson(Map<String, dynamic> json) => RepeatRule(
    type: RepeatType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => RepeatType.daily,
    ),
    interval: (json['interval'] as int?) ?? 1,
    weekdays: (json['weekdays'] as List?)?.cast<int>() ?? const <int>[],
    endAt: json['endAt'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(json['endAt'] as int),
    endCount: json['endCount'] as int?,
    trigger: json['trigger'] == RepeatTrigger.afterCompletion.name
        ? RepeatTrigger.afterCompletion
        : RepeatTrigger.schedule,
    occurrence: (json['occurrence'] as int?) ?? 1,
  );

  bool get isEmpty => false;
}

extension TaskStatusLabel on TaskStatus {
  String label(BuildContext context) => switch (this) {
    TaskStatus.queue => AppLocalizations.of(context)!.tskStatusNew,
    TaskStatus.inProgress => AppLocalizations.of(context)!.tskStatusProgress,
    TaskStatus.review => AppLocalizations.of(context)!.tskStatusReview,
    TaskStatus.done => AppLocalizations.of(context)!.tskStatusDone,
  };

  String get dbValue => switch (this) {
    TaskStatus.queue => 'queue',
    TaskStatus.inProgress => 'in_progress',
    TaskStatus.review => 'review',
    TaskStatus.done => 'done',
  };
}

extension RepeatTypeLabel on RepeatType {
  String label(BuildContext context) => switch (this) {
    RepeatType.custom => AppLocalizations.of(context)!.tdCustomReminder,
    RepeatType.daily => AppLocalizations.of(context)!.tdDaily,
    RepeatType.everyNDays => AppLocalizations.of(context)!.tdEveryNDays,
    RepeatType.everyNMonths => AppLocalizations.of(context)!.tdMonthly,
    RepeatType.everyNWeeks => AppLocalizations.of(context)!.tdWeekly,
    RepeatType.monthly => AppLocalizations.of(context)!.tdMonthly,
    RepeatType.weekdays => AppLocalizations.of(context)!.tdWeekdays,
    RepeatType.weekly => AppLocalizations.of(context)!.tdWeekly,
    RepeatType.yearly => AppLocalizations.of(context)!.tdYearly,
  };
}

extension TaskPriorityLabel on TaskPriority {
  String label(BuildContext context) => switch (this) {
    TaskPriority.low => AppLocalizations.of(context)!.tskPriorityLow,
    TaskPriority.medium => AppLocalizations.of(context)!.tskPriorityNormal,
    TaskPriority.high => AppLocalizations.of(context)!.tskPriorityHigh,
    TaskPriority.urgent => AppLocalizations.of(context)!.tskPriorityUrgent,
  };

  String get dbValue => switch (this) {
    TaskPriority.low => 'low',
    TaskPriority.medium => 'medium',
    TaskPriority.high => 'high',
    TaskPriority.urgent => 'urgent',
  };
}

class Task {
  const Task({
    required this.id,
    this.projectId,
    this.memberId,
    required this.title,
    this.description = '',
    this.status = TaskStatus.queue,
    this.priority = TaskPriority.medium,
    this.deadlineAt,
    this.startAt,
    this.allDay = false,
    this.durationMinutes,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.deletedAt,
    this.pinned = false,
    this.repeat,
    this.archived = false,
    this.kind = TaskKind.task,
    this.rotationMemberIds = const <String>[],
  });

  final String id;
  final String? projectId;
  final String? memberId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? deadlineAt;
  final DateTime? startAt;
  final bool allDay;
  final int? durationMinutes;
  final double sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? deletedAt;
  final bool pinned;
  final RepeatRule? repeat;
  final bool archived;
  final TaskKind kind;

  /// Порядок исполнителей для ротации дел; пусто — обычная задача.
  final List<String> rotationMemberIds;

  Task copyWith({
    Object? id = _unset,
    Object? projectId = _unset,
    Object? memberId = _unset,
    Object? title = _unset,
    Object? description = _unset,
    Object? status = _unset,
    Object? priority = _unset,
    Object? deadlineAt = _unset,
    Object? startAt = _unset,
    Object? allDay = _unset,
    Object? durationMinutes = _unset,
    Object? sortOrder = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
    Object? completedAt = _unset,
    Object? deletedAt = _unset,
    Object? pinned = _unset,
    Object? repeat = _unset,
    Object? archived = _unset,
    Object? kind = _unset,
    Object? rotationMemberIds = _unset,
  }) {
    return Task(
      id: id == _unset ? this.id : id as String,
      projectId: projectId == _unset ? this.projectId : projectId as String?,
      memberId: memberId == _unset ? this.memberId : memberId as String?,
      title: title == _unset ? this.title : title as String,
      description: description == _unset
          ? this.description
          : description as String,
      status: status == _unset ? this.status : status as TaskStatus,
      priority: priority == _unset ? this.priority : priority as TaskPriority,
      deadlineAt: deadlineAt == _unset
          ? this.deadlineAt
          : deadlineAt as DateTime?,
      startAt: startAt == _unset ? this.startAt : startAt as DateTime?,
      allDay: allDay == _unset ? this.allDay : allDay as bool,
      durationMinutes: durationMinutes == _unset
          ? this.durationMinutes
          : durationMinutes as int?,
      sortOrder: sortOrder == _unset ? this.sortOrder : sortOrder as double,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      completedAt: completedAt == _unset
          ? this.completedAt
          : completedAt as DateTime?,
      deletedAt: deletedAt == _unset ? this.deletedAt : deletedAt as DateTime?,
      pinned: pinned == _unset ? this.pinned : pinned as bool,
      repeat: repeat == _unset ? this.repeat : repeat as RepeatRule?,
      archived: archived == _unset ? this.archived : archived as bool,
      kind: kind == _unset ? this.kind : kind as TaskKind,
      rotationMemberIds: rotationMemberIds == _unset
          ? this.rotationMemberIds
          : (rotationMemberIds as List<String>),
    );
  }

  bool get isDeleted => deletedAt != null;
  bool get isRepeated => repeat != null && !repeat!.isEmpty;
  bool get isEvent => kind == TaskKind.event;
  bool get hasRotation => rotationMemberIds.isNotEmpty;

  Map<String, Object?> toMap() => {
    'id': id,
    'project_id': projectId,
    'member_id': memberId,
    'title': title,
    'description': description,
    'status': status.dbValue,
    'priority': priority.dbValue,
    'deadline_at': deadlineAt == null ? null : _civilEpoch(deadlineAt!),
    'start_at': startAt == null ? null : _civilEpoch(startAt!),
    'all_day': allDay ? 1 : 0,
    'duration_minutes': durationMinutes,
    'sort_order': sortOrder,
    'created_at': _civilEpoch(createdAt),
    'updated_at': _civilEpoch(updatedAt),
    'completed_at': completedAt == null ? null : _civilEpoch(completedAt!),
    'deleted_at': deletedAt == null ? null : _civilEpoch(deletedAt!),
    'pinned': pinned ? 1 : 0,
    'repeat_rule': repeat == null ? null : jsonEncode(repeat!.toJson()),
    'archived': archived ? 1 : 0,
    'kind': kind.dbValue,
    'rotation_member_ids': rotationMemberIds.isEmpty
        ? null
        : jsonEncode(rotationMemberIds),
  };

  factory Task.fromMap(Map<String, Object?> m) {
    RepeatRule? repeat;
    final rawRepeat = m['repeat_rule'] as String?;
    if (rawRepeat != null && rawRepeat.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRepeat);
        if (decoded is Map<String, dynamic>) {
          repeat = RepeatRule.fromJson(decoded);
        }
      } catch (_) {}
    }
    var rotation = const <String>[];
    final rawRotation = m['rotation_member_ids'] as String?;
    if (rawRotation != null && rawRotation.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRotation);
        if (decoded is List) {
          rotation = decoded.map((value) => value.toString()).toList();
        }
      } catch (_) {}
    }
    return Task(
      id: m['id'] as String,
      projectId: m['project_id'] as String?,
      memberId: m['member_id'] as String?,
      title: m['title'] as String,
      description: m['description'] as String? ?? '',
      status: TaskStatus.fromDb(m['status'] as String?),
      priority: TaskPriority.fromDb(m['priority'] as String?),
      deadlineAt: m['deadline_at'] == null
          ? null
          : _fromCivil(m['deadline_at'] as int),
      startAt: m['start_at'] == null ? null : _fromCivil(m['start_at'] as int),
      allDay: (m['all_day'] as int? ?? 0) == 1,
      durationMinutes: m['duration_minutes'] as int?,
      sortOrder: (m['sort_order'] as num?)?.toDouble() ?? 0,
      createdAt: _fromCivil(m['created_at'] as int? ?? 0),
      updatedAt: _fromCivil(m['updated_at'] as int? ?? 0),
      completedAt: m['completed_at'] == null
          ? null
          : _fromCivil(m['completed_at'] as int),
      deletedAt: m['deleted_at'] == null
          ? null
          : _fromCivil(m['deleted_at'] as int),
      pinned: (m['pinned'] as int? ?? 0) == 1,
      repeat: repeat,
      archived: (m['archived'] as int? ?? 0) == 1,
      kind: TaskKind.fromDb(m['kind'] as String?),
      rotationMemberIds: rotation,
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
