class Project {
  const Project({
    required this.id,
    required this.name,
    required this.colorHex,
    this.archived = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String colorHex;
  final bool archived;
  final DateTime createdAt;

  Project copyWith({
    String? id,
    String? name,
    String? colorHex,
    bool? archived,
    DateTime? createdAt,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'color': colorHex,
        'archived': archived ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Project.fromMap(Map<String, Object?> m) => Project(
        id: m['id'] as String,
        name: m['name'] as String,
        colorHex: m['color'] as String? ?? '#007AFF',
        archived: (m['archived'] as int? ?? 0) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int? ?? 0),
      );
}