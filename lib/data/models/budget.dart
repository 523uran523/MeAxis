
const Object _unset = Object();

class Budget {
  const Budget({
    required this.id,
    this.categoryId,
    this.period = 'month',
    required this.periodKey, // e.g. 2026-10
    this.limitAmountMinor = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? categoryId; // null => overall
  final String period; // month/week/year
  final String periodKey;
  final int limitAmountMinor;
  final DateTime createdAt;
  final DateTime updatedAt;

  Budget copyWith({
    Object? categoryId = _unset,
    Object? period = _unset,
    Object? periodKey = _unset,
    Object? limitAmountMinor = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
  }) {
    return Budget(
      id: id,
      categoryId: categoryId == _unset ? this.categoryId : categoryId as String?,
      period: period == _unset ? this.period : period as String,
      periodKey: periodKey == _unset ? this.periodKey : periodKey as String,
      limitAmountMinor: limitAmountMinor == _unset
          ? this.limitAmountMinor
          : limitAmountMinor as int,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'period': period,
        'period_key': periodKey,
        'limit_minor': limitAmountMinor,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  static Budget fromMap(Map<String, dynamic> map) => Budget(
        id: map['id'] as String,
        categoryId: map['category_id'] as String?,
        period: (map['period'] as String?) ?? 'month',
        periodKey: (map['period_key'] as String?) ?? '',
        limitAmountMinor: (map['limit_minor'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            (map['updated_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static Budget fromJson(Map<String, dynamic> json) => fromMap(json);
}
