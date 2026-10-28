
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.targetMinor,
    this.currentMinor = 0,
    this.monthlyContributionMinor = 0,
    this.accountId,
    this.dueDate,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final int targetMinor;
  final int currentMinor;
  final int monthlyContributionMinor;
  final String? accountId;
  final DateTime? dueDate;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDone => currentMinor >= targetMinor;
  double get progress =>
      targetMinor <= 0 ? 0 : (currentMinor / targetMinor).clamp(0.0, 1.0);

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'target_minor': targetMinor,
        'current_minor': currentMinor,
        'monthly_contribution_minor': monthlyContributionMinor,
        'account_id': accountId,
        'due_date': dueDate?.millisecondsSinceEpoch,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': deletedAt?.millisecondsSinceEpoch,
      };

  static Goal fromMap(Map<String, dynamic> map) => Goal(
        id: map['id'] as String,
        title: map['title'] as String,
        targetMinor: (map['target_minor'] as num?)?.toInt() ?? 0,
        currentMinor: (map['current_minor'] as num?)?.toInt() ?? 0,
        monthlyContributionMinor:
            (map['monthly_contribution_minor'] as num?)?.toInt() ?? 0,
        accountId: map['account_id'] as String?,
        dueDate: (map['due_date'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (map['due_date'] as num).toInt()),
        note: map['note'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            (map['updated_at'] as num).toInt()),
        deletedAt: (map['deleted_at'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (map['deleted_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static Goal fromJson(Map<String, dynamic> json) => fromMap(json);
}
