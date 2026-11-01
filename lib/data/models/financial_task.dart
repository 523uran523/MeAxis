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

  static const Object _unset = Object();

  FinancialTask copyWith({
    Object? taskId = _unset,
    Object? amountMinor = _unset,
    Object? categoryId = _unset,
    Object? accountId = _unset,
    Object? isPaid = _unset,
    Object? transactionId = _unset,
    Object? updatedAt = _unset,
    Object? deletedAt = _unset,
    Object? deviceId = _unset,
  }) {
    return FinancialTask(
      id: id,
      taskId: taskId == _unset ? this.taskId : taskId as String?,
      amountMinor: amountMinor == _unset
          ? this.amountMinor
          : amountMinor as int,
      categoryId: categoryId == _unset
          ? this.categoryId
          : categoryId as String?,
      accountId: accountId == _unset ? this.accountId : accountId as String?,
      isPaid: isPaid == _unset ? this.isPaid : isPaid as bool,
      transactionId: transactionId == _unset
          ? this.transactionId
          : transactionId as String?,
      createdAt: createdAt,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      deletedAt: deletedAt == _unset ? this.deletedAt : deletedAt as DateTime?,
      deviceId: deviceId == _unset ? this.deviceId : deviceId as String?,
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
      deviceId: map['device_id'] as String?,
    );
  }
}
