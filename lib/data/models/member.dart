
class Member {
  const Member({
    required this.id,
    required this.name,
    this.role = 'adult',
    this.color = 0xFF007AFF,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String name; // husband/wife/child
  final String role; // adult/child
  final int color;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isChild => role == 'child';

  Member copyWith({
    Object? name = const Object(),
    Object? role = const Object(),
    Object? color = const Object(),
    Object? updatedAt = const Object(),
    Object? deletedAt = const Object(),
  }) {
    return Member(
      id: id,
      name: name is String ? name : this.name,
      role: role is String ? role : this.role,
      color: color is int ? color : this.color,
      createdAt: createdAt,
      updatedAt: updatedAt is DateTime ? updatedAt : this.updatedAt,
      deletedAt: deletedAt == const Object()
          ? this.deletedAt
          : (deletedAt as DateTime?),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'role': role,
        'color': color,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': deletedAt?.millisecondsSinceEpoch,
      };

  static Member fromMap(Map<String, dynamic> map) => Member(
        id: map['id'] as String,
        name: map['name'] as String,
        role: (map['role'] as String?) ?? 'adult',
        color: (map['color'] as num?)?.toInt() ?? 0xFF007AFF,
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
  static Member fromJson(Map<String, dynamic> json) => fromMap(json);
}
