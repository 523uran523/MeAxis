import 'money_visibility.dart';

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
    this.ownerMemberId,
    this.visibility = MoneyVisibility.shared,
    this.isPaused = false,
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

  /// `null` = общая цель семьи.
  final String? ownerMemberId;

  final MoneyVisibility visibility;

  final bool isPaused;

  bool get isDone => currentMinor >= targetMinor;
  double get progress =>
      targetMinor <= 0 ? 0 : (currentMinor / targetMinor).clamp(0.0, 1.0);

  Goal copyWith({
    Object? title = const Object(),
    Object? targetMinor = const Object(),
    Object? currentMinor = const Object(),
    Object? monthlyContributionMinor = const Object(),
    Object? accountId = const Object(),
    Object? dueDate = const Object(),
    Object? note = const Object(),
    Object? updatedAt = const Object(),
    Object? ownerMemberId = const Object(),
    Object? visibility = const Object(),
    Object? isPaused = const Object(),
  }) {
    return Goal(
      id: id,
      title: title is String ? title : this.title,
      targetMinor: targetMinor is int ? targetMinor : this.targetMinor,
      currentMinor: currentMinor is int ? currentMinor : this.currentMinor,
      monthlyContributionMinor: monthlyContributionMinor is int
          ? monthlyContributionMinor
          : this.monthlyContributionMinor,
      accountId: accountId == const Object()
          ? this.accountId
          : (accountId as String?),
      dueDate: dueDate == const Object()
          ? this.dueDate
          : (dueDate as DateTime?),
      note: note == const Object() ? this.note : (note as String?),
      createdAt: createdAt,
      updatedAt: updatedAt is DateTime ? updatedAt : this.updatedAt,
      deletedAt: deletedAt,
      ownerMemberId: ownerMemberId == const Object()
          ? this.ownerMemberId
          : (ownerMemberId as String?),
      visibility: visibility == const Object()
          ? this.visibility
          : visibility as MoneyVisibility,
      isPaused: isPaused == const Object() ? this.isPaused : isPaused as bool,
    );
  }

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
    'owner_member_id': ownerMemberId,
    'visibility': visibility.name,
    'is_paused': isPaused ? 1 : 0,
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
        : DateTime.fromMillisecondsSinceEpoch((map['due_date'] as num).toInt()),
    note: map['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    deletedAt: (map['deleted_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['deleted_at'] as num).toInt(),
          ),
    ownerMemberId: map['owner_member_id'] as String?,
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),
    isPaused: (map['is_paused'] as num?)?.toInt() == 1,
  );

  Map<String, dynamic> toJson() => toMap();
  static Goal fromJson(Map<String, dynamic> json) => fromMap(json);
}
