class UnifiedGoal {
  UnifiedGoal({
    required this.id,
    required this.title,
    required this.type,
    this.targetAmountMinor,
    this.currentAmountMinor = 0,
    this.autoContributionMinor = 0,
    this.projectId,
    this.taskCountTarget,
    this.taskCountCurrent = 0,
    this.deadline,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.deletedAt,
    this.deviceId,
  });

  final String id;
  final String title;
  final String type; // financial, task, mixed
  final int? targetAmountMinor;
  final int currentAmountMinor;
  final int autoContributionMinor;
  final String? projectId;
  final int? taskCountTarget;
  final int taskCountCurrent;
  final DateTime? deadline;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? deletedAt;
  final String? deviceId;

  double? get targetProgress =>
      (targetAmountMinor != null && targetAmountMinor! > 0)
      ? currentAmountMinor / targetAmountMinor!
      : null;

  double? get taskProgress => (taskCountTarget != null && taskCountTarget! > 0)
      ? taskCountCurrent / taskCountTarget!
      : null;

  UnifiedGoal copyWith({
    String? title,
    String? type,
    int? targetAmountMinor,
    int? currentAmountMinor,
    int? autoContributionMinor,
    String? projectId,
    int? taskCountTarget,
    int? taskCountCurrent,
    DateTime? deadline,
    String? notes,
    DateTime? updatedAt,
    DateTime? completedAt,
    DateTime? deletedAt,
    String? deviceId,
  }) {
    return UnifiedGoal(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      targetAmountMinor: targetAmountMinor ?? this.targetAmountMinor,
      currentAmountMinor: currentAmountMinor ?? this.currentAmountMinor,
      autoContributionMinor:
          autoContributionMinor ?? this.autoContributionMinor,
      projectId: projectId ?? this.projectId,
      taskCountTarget: taskCountTarget ?? this.taskCountTarget,
      taskCountCurrent: taskCountCurrent ?? this.taskCountCurrent,
      deadline: deadline ?? this.deadline,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'type': type,
    'target_amount_minor': targetAmountMinor,
    'current_amount_minor': currentAmountMinor,
    'auto_contribution_minor': autoContributionMinor,
    'project_id': projectId,
    'task_count_target': taskCountTarget,
    'task_count_current': taskCountCurrent,
    'deadline': deadline?.toIso8601String(),
    'notes': notes,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'completed_at': completedAt?.millisecondsSinceEpoch,
    'deleted_at': deletedAt?.millisecondsSinceEpoch,
    'device_id': deviceId,
  };

  static UnifiedGoal fromMap(Map<String, dynamic> map) {
    return UnifiedGoal(
      id: map['id'] as String,
      title: map['title'] as String,
      type: map['type'] as String,
      targetAmountMinor: (map['target_amount_minor'] as num?)?.toInt(),
      currentAmountMinor: (map['current_amount_minor'] as num?)?.toInt() ?? 0,
      autoContributionMinor:
          (map['auto_contribution_minor'] as num?)?.toInt() ?? 0,
      projectId: map['project_id'] as String?,
      taskCountTarget: (map['task_count_target'] as num?)?.toInt(),
      taskCountCurrent: (map['task_count_current'] as num?)?.toInt() ?? 0,
      deadline: (map['deadline'] as String?) != null
          ? DateTime.parse(map['deadline'] as String)
          : null,
      notes: map['notes'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as num).toInt(),
      ),
      completedAt: (map['completed_at'] as num?) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (map['completed_at'] as num).toInt(),
            ),
      deletedAt: (map['deleted_at'] as num?) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (map['deleted_at'] as num).toInt(),
            ),
      deviceId: map['device_id'] as String?,
    );
  }
}
