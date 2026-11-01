class Habit {
  const Habit({
    required this.id,
    required this.title,
    this.colorHex = '#007AFF',
    required this.createdAt,
    this.archived = false,
  });

  final String id;
  final String title;
  final String colorHex;
  final DateTime createdAt;
  final bool archived;

  Habit copyWith({
    String? id,
    String? title,
    String? colorHex,
    DateTime? createdAt,
    bool? archived,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
      archived: archived ?? this.archived,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'color': colorHex,
      'created_at': _civil(createdAt),
      'archived': archived ? 1 : 0,
    };
  }

  factory Habit.fromMap(Map<String, Object?> map) {
    return Habit(
      id: map['id'] as String,
      title: map['title'] as String,
      colorHex: (map['color'] as String?) ?? '#007AFF',
      createdAt: _fromCivil(map['created_at'] as int),
      archived: (map['archived'] as int? ?? 0) == 1,
    );
  }

  static int _civil(DateTime value) => DateTime.utc(
    value.year,
    value.month,
    value.day,
    value.hour,
    value.minute,
    value.second,
    value.millisecond,
  ).millisecondsSinceEpoch;
  static DateTime _fromCivil(int value) =>
      DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
}
