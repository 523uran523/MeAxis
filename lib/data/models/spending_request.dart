/// Статус запроса на трату.
enum SpendingRequestStatus { pending, approved, declined, cancelled }

extension SpendingRequestStatusLabel on SpendingRequestStatus {
  String get label => switch (this) {
    SpendingRequestStatus.pending => 'Ждёт решения',
    SpendingRequestStatus.approved => 'Одобрено',
    SpendingRequestStatus.declined => 'Отклонено',
    SpendingRequestStatus.cancelled => 'Отменено',
  };

  String get dbValue => name;

  static SpendingRequestStatus fromDb(String? value) => switch (value) {
    'approved' => SpendingRequestStatus.approved,
    'declined' => SpendingRequestStatus.declined,
    'cancelled' => SpendingRequestStatus.cancelled,
    _ => SpendingRequestStatus.pending,
  };
}

const Object _unset = Object();

/// «Мама, можно купить?» — запрос, который взрослый одобряет или отклоняет.
///
/// Решение доезжает до второго устройства через обычный pull: push-канала нет,
/// поэтому в UI честно написано «решение придёт при синхронизации».
class SpendingRequest {
  const SpendingRequest({
    required this.id,
    required this.requestedByMemberId,
    this.decidedByMemberId,
    required this.amountMinor,
    this.categoryId,
    this.accountId,
    required this.title,
    this.note,
    this.status = SpendingRequestStatus.pending,
    this.transactionId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String requestedByMemberId;
  final String? decidedByMemberId;
  final int amountMinor;
  final String? categoryId;
  final String? accountId;
  final String title;
  final String? note;
  final SpendingRequestStatus status;
  final String? transactionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isPending => status == SpendingRequestStatus.pending;

  SpendingRequest copyWith({
    Object? decidedByMemberId = _unset,
    Object? status = _unset,
    Object? transactionId = _unset,
    Object? accountId = _unset,
    Object? updatedAt = _unset,
    Object? deletedAt = _unset,
  }) {
    return SpendingRequest(
      id: id,
      requestedByMemberId: requestedByMemberId,
      decidedByMemberId: decidedByMemberId == _unset
          ? this.decidedByMemberId
          : decidedByMemberId as String?,
      amountMinor: amountMinor,
      categoryId: categoryId,
      accountId: accountId == _unset ? this.accountId : accountId as String?,
      title: title,
      note: note,
      status: status == _unset ? this.status : status as SpendingRequestStatus,
      transactionId: transactionId == _unset
          ? this.transactionId
          : transactionId as String?,
      createdAt: createdAt,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      deletedAt: deletedAt == _unset ? this.deletedAt : deletedAt as DateTime?,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'requested_by_member_id': requestedByMemberId,
    'decided_by_member_id': decidedByMemberId,
    'amount_minor': amountMinor,
    'category_id': categoryId,
    'account_id': accountId,
    'title': title,
    'note': note,
    'status': status.name,
    'transaction_id': transactionId,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'deleted_at': deletedAt?.millisecondsSinceEpoch,
  };

  static SpendingRequest fromMap(Map<String, Object?> map) => SpendingRequest(
    id: map['id'] as String,
    requestedByMemberId: map['requested_by_member_id'] as String,
    decidedByMemberId: map['decided_by_member_id'] as String?,
    amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
    categoryId: map['category_id'] as String?,
    accountId: map['account_id'] as String?,
    title: map['title'] as String,
    note: map['note'] as String?,
    status: SpendingRequestStatusLabel.fromDb(map['status'] as String?),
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
  );

  Map<String, Object?> toJson() => toMap();
  static SpendingRequest fromJson(Map<String, Object?> json) => fromMap(json);
}
