
enum CategoryType { income, expense }

extension CategoryTypeLabel on CategoryType {
  String get label => switch (this) {
        CategoryType.income => 'Доход',
        CategoryType.expense => 'Расход',
      };

  String get dbValue => name;

  static CategoryType fromDb(String? value) {
    return CategoryType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => CategoryType.expense,
    );
  }
}

const Object _unset = Object();

class Category {
  const Category({
    required this.id,
    required this.name,
    this.type = CategoryType.expense,
    this.color = 0xFFFF3B30,
    this.icon = 0,
    this.isDefault = false,
    this.isArchived = false,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final CategoryType type;
  final int color;
  final int icon;
  final bool isDefault;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Category copyWith({
    Object? name = _unset,
    Object? type = _unset,
    Object? color = _unset,
    Object? icon = _unset,
    Object? isDefault = _unset,
    Object? isArchived = _unset,
  }) {
    return Category(
      id: id,
      name: name == _unset ? this.name : name as String,
      type: type == _unset ? this.type : type as CategoryType,
      color: color == _unset ? this.color : color as int,
      icon: icon == _unset ? this.icon : icon as int,
      isDefault: isDefault == _unset ? this.isDefault : isDefault as bool,
      isArchived: isArchived == _unset ? this.isArchived : isArchived as bool,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type.dbValue,
        'color': color,
        'icon': icon,
        'is_default': isDefault ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt?.millisecondsSinceEpoch,
      };

  static Category fromMap(Map<String, dynamic> map) => Category(
        id: map['id'] as String,
        name: map['name'] as String,
        type: CategoryTypeLabel.fromDb(map['type'] as String?),
        color: (map['color'] as num?)?.toInt() ?? 0xFFFF3B30,
        icon: (map['icon'] as num?)?.toInt() ?? 0,
        isDefault: (map['is_default'] as num?)?.toInt() == 1,
        isArchived: (map['is_archived'] as num?)?.toInt() == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        updatedAt: (map['updated_at'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (map['updated_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static Category fromJson(Map<String, dynamic> json) => fromMap(json);
}
