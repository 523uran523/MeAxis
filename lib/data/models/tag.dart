class Tag {
  const Tag({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String colorHex;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'color': colorHex,
      };

  factory Tag.fromMap(Map<String, Object?> m) => Tag(
        id: m['id'] as String,
        name: m['name'] as String,
        colorHex: m['color'] as String? ?? '#007AFF',
      );
}