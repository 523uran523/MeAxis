class FocusGoal {
  const FocusGoal({
    required this.period,
    required this.targetMinutes,
  });

  final String period; // 'day' or 'week'
  final int targetMinutes;

  FocusGoal copyWith({String? period, int? targetMinutes}) {
    return FocusGoal(
      period: period ?? this.period,
      targetMinutes: targetMinutes ?? this.targetMinutes,
    );
  }

  Map<String, Object?> toMap() => {
        'period': period,
        'target_minutes': targetMinutes,
      };

  factory FocusGoal.fromMap(Map<String, Object?> map) => FocusGoal(
        period: map['period'] as String,
        targetMinutes: map['target_minutes'] as int? ?? 0,
      );
}