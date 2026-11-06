class Habit {
  const Habit({
    required this.id,
    required this.title,
    this.colorHex = '#007AFF',
    required this.createdAt,
    this.archived = false,
    this.targetCount = 1,
    this.period = 'day',
    this.unit = 'times',
    this.fixedWeekdays,
    this.minPerWeek,
    this.memberId,
  });

  final String id;
  final String title;
  final String colorHex;
  final DateTime createdAt;
  final bool archived;

  /// Сколько раз (или минут) нужно набрать за [period].
  final int targetCount;

  /// `day` | `week` | `month`.
  final String period;

  /// `times` | `minutes`.
  final String unit;

  /// `'1,3,5'` — фиксированные дни недели, иначе гибкий график.
  final String? fixedWeekdays;

  /// «Плохая неделя»: минимум, который не рвёт серию.
  final int? minPerWeek;

  final String? memberId;

  bool get isQuantified => targetCount > 1 || unit == 'minutes';

  bool get isWeekly => period == 'week';

  bool get isMonthly => period == 'month';

  String get periodLabel => switch (period) {
    'week' => 'неделю',
    'month' => 'месяц',
    _ => 'день',
  };

  String get unitLabel => unit == 'minutes' ? 'мин' : 'раз';

  List<int> get weekdays {
    final raw = fixedWeekdays;
    if (raw == null || raw.trim().isEmpty) return const <int>[];
    return raw
        .split(',')
        .map((part) => int.tryParse(part.trim()))
        .whereType<int>()
        .where((day) => day >= 1 && day <= 7)
        .toList(growable: false);
  }

  Habit copyWith({
    String? id,
    String? title,
    String? colorHex,
    DateTime? createdAt,
    bool? archived,
    int? targetCount,
    String? period,
    String? unit,
    Object? fixedWeekdays = const Object(),
    Object? minPerWeek = const Object(),
    Object? memberId = const Object(),
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
      archived: archived ?? this.archived,
      targetCount: targetCount ?? this.targetCount,
      period: period ?? this.period,
      unit: unit ?? this.unit,
      fixedWeekdays: fixedWeekdays == const Object()
          ? this.fixedWeekdays
          : fixedWeekdays as String?,
      minPerWeek: minPerWeek == const Object()
          ? this.minPerWeek
          : minPerWeek as int?,
      memberId: memberId == const Object()
          ? this.memberId
          : memberId as String?,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'color_hex': colorHex,
      'created_at': _civil(createdAt),
      'archived': archived ? 1 : 0,
      'target_count': targetCount,
      'period': period,
      'unit': unit,
      'fixed_weekdays': fixedWeekdays,
      'min_per_week': minPerWeek,
      'member_id': memberId,
    };
  }

  factory Habit.fromMap(Map<String, Object?> map) {
    return Habit(
      id: map['id'] as String,
      title: map['title'] as String,
      colorHex:
          (map['color_hex'] as String?) ?? (map['color'] as String?) ?? '#007AFF',
      createdAt: _fromCivil((map['created_at'] as num?)?.toInt() ?? 0),
      archived: (map['archived'] as int? ?? 0) == 1,
      targetCount: (map['target_count'] as num?)?.toInt() ?? 1,
      period: (map['period'] as String?) ?? 'day',
      unit: (map['unit'] as String?) ?? 'times',
      fixedWeekdays: map['fixed_weekdays'] as String?,
      minPerWeek: (map['min_per_week'] as num?)?.toInt(),
      memberId: map['member_id'] as String?,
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
