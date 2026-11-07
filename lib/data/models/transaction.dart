enum TransactionType { income, expense, transfer }

extension TransactionTypeLabel on TransactionType {
  String get label => switch (this) {
    TransactionType.income => 'Доход',
    TransactionType.expense => 'Расход',
    TransactionType.transfer => 'Перевод',
  };

  String get dbValue => name;

  static TransactionType fromDb(String? value) {
    return TransactionType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => TransactionType.expense,
    );
  }
}

const Object _unset = Object();

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    this.memberId,
    required this.date,
    this.note,
    this.tags = const [],
    this.receiptPath,
    this.importBatchId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final TransactionType type;
  final int amountMinor;
  final String accountId; // from account (or main account for income/expense)
  final String? toAccountId; // transfer destination
  final String? categoryId;
  final String? memberId;
  final DateTime date;
  final String? note;
  final List<String> tags;
  final String? importBatchId;
  final String? receiptPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isTransfer => type == TransactionType.transfer;

  FinanceTransaction copyWith({
    Object? type = _unset,
    Object? amountMinor = _unset,
    Object? accountId = _unset,
    Object? toAccountId = _unset,
    Object? categoryId = _unset,
    Object? memberId = _unset,
    Object? date = _unset,
    Object? note = _unset,
    Object? tags = _unset,
    Object? importBatchId = _unset,
    Object? receiptPath = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
  }) {
    return FinanceTransaction(
      id: id,
      type: type == _unset ? this.type : type as TransactionType,
      amountMinor: amountMinor == _unset
          ? this.amountMinor
          : amountMinor as int,
      accountId: accountId == _unset ? this.accountId : accountId as String,
      toAccountId: toAccountId == _unset
          ? this.toAccountId
          : toAccountId as String?,
      categoryId: categoryId == _unset
          ? this.categoryId
          : categoryId as String?,
      memberId: memberId == _unset ? this.memberId : memberId as String?,
      date: date == _unset ? this.date : date as DateTime,
      note: note == _unset ? this.note : note as String?,
      tags: tags == _unset ? this.tags : tags as List<String>,
      importBatchId: importBatchId == _unset ? this.importBatchId : importBatchId as String?,
      receiptPath: receiptPath == _unset
          ? this.receiptPath
          : receiptPath as String?,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.dbValue,
    'amount_minor': amountMinor,
    'account_id': accountId,
    'to_account_id': toAccountId,
    'category_id': categoryId,
    'member_id': memberId,
    'date': date.millisecondsSinceEpoch,
    'note': note,
    'tags': tags.isEmpty ? null : tags.join(','),
    'receipt_path': receiptPath,
    'import_batch_id': importBatchId,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  static FinanceTransaction fromMap(Map<String, dynamic> map) =>
      FinanceTransaction(
        id: map['id'] as String,
        type: TransactionTypeLabel.fromDb(map['type'] as String?),
        amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
        accountId: map['account_id'] as String,
        toAccountId: map['to_account_id'] as String?,
        categoryId: map['category_id'] as String?,
        memberId: map['member_id'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch((map['date'] as num).toInt()),
        note: map['note'] as String?,
        receiptPath: map['receipt_path'] as String?,
        importBatchId: map['import_batch_id'] as String?,
        tags:
            (map['tags'] as String?)
                ?.split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['created_at'] as num).toInt(),
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updated_at'] as num).toInt(),
        ),
      );

  Map<String, dynamic> toJson() => toMap();
  static FinanceTransaction fromJson(Map<String, dynamic> json) =>
      fromMap(json);
}
