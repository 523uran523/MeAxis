class FinancialTask {
  FinancialTask({
    required this.id,
    this.taskId,
    required this.amountMinor,
    this.categoryId,
    this.accountId,
    this.isPaid = false,
    this.transactionId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.deviceId,
  });

  final String id;
  final String? taskId;
  final int amountMinor;
  final String? categoryId;
  final String? accountId;
  final bool isPaid;
  final String? transactionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? deviceId;

  FinancialTask copyWith({
    String? taskId,
    int? amountMinor,
    String? categoryId,
    String? accountId,
    bool? isPaid,
    String? transactionId,
    DateTime? updatedAt,
    DateTime? deletedAt,
    String? deviceId,
  }) {
    return FinancialTask(
      id: id,
      taskId: taskId ?? this.taskId,
      amountMinor: amountMinor ?? this.amountMinor,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      isPaid: isPaid ?? this.isPaid,
      transactionId: transactionId ?? this.transactionId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'task_id': taskId,
        'amount_minor': amountMinor,
        'category_id': categoryId,
        'account_id': accountId,
        'is_paid': isPaid ? 1 : 0,
        'transaction_id': transactionId,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': deletedAt?.millisecondsSinceEpoch,
        'device_id': deviceId,
      };

  static FinancialTask fromMap(Map<String, dynamic> map) {
    return FinancialTask(
      id: map['id'] as String,
      taskId: map['task_id'] as String?,
      amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
      categoryId: map['category_id'] as String?,
      accountId: map['account_id'] as String?,
      isPaid: (map['is_paid'] as num?)?.toInt() == 1,
      transactionId: map['transaction_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch((map['created_at'] as num).toInt()),
      updatedAt: DateTime.fromMillisecondsSinceEpoch((map['updated_at'] as num).toInt()),
      deletedAt: (map['deleted_at'] as num?) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch((map['deleted_at'] as num).toInt()),
      deviceId: map['device_id'] as String?,
    );
  }
}
