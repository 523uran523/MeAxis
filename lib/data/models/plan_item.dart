import 'money_visibility.dart';

class PlanItem {
  const PlanItem({
    required this.id,
    required this.monthKey,
    required this.kind,
    this.categoryId,
    this.memberId,
    this.plannedMinor = 0,
    this.actualMinor,
    this.title,
    this.note,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.visibility = MoneyVisibility.shared,
  });

  final String id;
  final String monthKey; // YYYY-MM
  final String kind; // income, mandatory, categoryLimit, saving, reserve
  final String? categoryId;
  final String? memberId;
  final int plannedMinor;
  final int? actualMinor;
  final String? title;
  final String? note;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Строка плана тоже бывает личной (карманные ребёнку, личный лимит).
  final MoneyVisibility visibility;

  bool get isDeleted => deletedAt != null;

  PlanItem copyWith({
    Object? kind = const Object(),
    Object? categoryId = const Object(),
    Object? memberId = const Object(),
    Object? plannedMinor = const Object(),
    Object? actualMinor = const Object(),
    Object? title = const Object(),
    Object? note = const Object(),
    Object? sortOrder = const Object(),
    Object? updatedAt = const Object(),
    Object? deletedAt = const Object(),
    Object? visibility = const Object(),
  }) {
    // Use sentinels not trivial; keep simple overriding optional
    return PlanItem(
      id: id,
      monthKey: monthKey,
      kind: kind is String ? kind : this.kind,
      categoryId: categoryId == const Object()
          ? this.categoryId
          : (categoryId as String?),
      memberId: memberId == const Object()
          ? this.memberId
          : (memberId as String?),
      plannedMinor: plannedMinor is int ? plannedMinor : this.plannedMinor,
      actualMinor: actualMinor == const Object()
          ? this.actualMinor
          : (actualMinor as int?),
      title: title == const Object() ? this.title : (title as String?),
      note: note == const Object() ? this.note : (note as String?),
      sortOrder: sortOrder is int ? sortOrder : this.sortOrder,
      createdAt: createdAt,
      updatedAt: updatedAt is DateTime ? updatedAt : this.updatedAt,
      deletedAt: deletedAt == const Object()
          ? this.deletedAt
          : (deletedAt as DateTime?),
      visibility: visibility == const Object()
          ? this.visibility
          : visibility as MoneyVisibility,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'month_key': monthKey,
    'kind': kind,
    'category_id': categoryId,
    'member_id': memberId,
    'planned_minor': plannedMinor,
    'actual_minor': actualMinor,
    'title': title,
    'note': note,
    'sort_order': sortOrder,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'deleted_at': deletedAt?.millisecondsSinceEpoch,
    'visibility': visibility.name,
  };

  static PlanItem fromMap(Map<String, dynamic> map) => PlanItem(
    id: map['id'] as String,
    monthKey: map['month_key'] as String,
    kind: map['kind'] as String,
    categoryId: map['category_id'] as String?,
    memberId: map['member_id'] as String?,
    plannedMinor: (map['planned_minor'] as num?)?.toInt() ?? 0,
    actualMinor: (map['actual_minor'] as num?)?.toInt(),
    title: map['title'] as String?,
    note: map['note'] as String?,
    sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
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
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),  );

  Map<String, dynamic> toJson() => toMap();
  static PlanItem fromJson(Map<String, dynamic> json) => fromMap(json);
}
