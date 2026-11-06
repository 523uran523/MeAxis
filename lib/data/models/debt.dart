import 'money_visibility.dart';

const Object _unset = Object();

class Debt {
  const Debt({
    required this.id,
    required this.title,
    required this.counterparty,
    required this.type, // iOwe / owedToMe
    required this.amountMinor,
    required this.remainingMinor,
    this.dueDate,
    this.accountId,
    this.isClosed = false,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.ownerMemberId,
    this.counterpartyMemberId,
    this.visibility = MoneyVisibility.shared,
  });

  final String id;
  final String title;
  final String counterparty;
  final String type;
  final int amountMinor;
  final int remainingMinor;
  final DateTime? dueDate;
  final String? accountId;
  final bool isClosed;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Чей долг: «я должен» / «мне должны» с точки зрения этого участника.
  final String? ownerMemberId;

  /// Контрагент внутри семьи — нужен для settle-up между участниками.
  final String? counterpartyMemberId;

  final MoneyVisibility visibility;

  Debt copyWith({
    Object? title = _unset,
    Object? counterparty = _unset,
    Object? type = _unset,
    Object? amountMinor = _unset,
    Object? remainingMinor = _unset,
    Object? dueDate = _unset,
    Object? accountId = _unset,
    Object? isClosed = _unset,
    Object? note = _unset,
    Object? updatedAt = _unset,
    Object? ownerMemberId = _unset,
    Object? counterpartyMemberId = _unset,
    Object? visibility = _unset,
  }) {
    return Debt(
      id: id,
      title: title == _unset ? this.title : title as String,
      counterparty: counterparty == _unset
          ? this.counterparty
          : counterparty as String,
      type: type == _unset ? this.type : type as String,
      amountMinor: amountMinor == _unset
          ? this.amountMinor
          : amountMinor as int,
      remainingMinor: remainingMinor == _unset
          ? this.remainingMinor
          : remainingMinor as int,
      dueDate: dueDate == _unset ? this.dueDate : dueDate as DateTime?,
      accountId: accountId == _unset ? this.accountId : accountId as String?,
      isClosed: isClosed == _unset ? this.isClosed : isClosed as bool,
      note: note == _unset ? this.note : note as String?,
      createdAt: createdAt,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      ownerMemberId: ownerMemberId == _unset
          ? this.ownerMemberId
          : ownerMemberId as String?,
      counterpartyMemberId: counterpartyMemberId == _unset
          ? this.counterpartyMemberId
          : counterpartyMemberId as String?,
      visibility: visibility == _unset
          ? this.visibility
          : visibility as MoneyVisibility,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'counterparty': counterparty,
    'type': type,
    'amount_minor': amountMinor,
    'remaining_minor': remainingMinor,
    'due_date': dueDate?.millisecondsSinceEpoch,
    'account_id': accountId,
    'is_closed': isClosed ? 1 : 0,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'owner_member_id': ownerMemberId,
    'counterparty_member_id': counterpartyMemberId,
    'visibility': visibility.name,
  };

  static Debt fromMap(Map<String, dynamic> map) => Debt(
    id: map['id'] as String,
    title: map['title'] as String,
    counterparty: map['counterparty'] as String,
    type: (map['type'] as String?) ?? 'iOwe',
    amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
    remainingMinor: (map['remaining_minor'] as num?)?.toInt() ?? 0,
    dueDate: (map['due_date'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((map['due_date'] as num).toInt()),
    accountId: map['account_id'] as String?,
    isClosed: (map['is_closed'] as num?)?.toInt() == 1,
    note: map['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    ownerMemberId: map['owner_member_id'] as String?,
    counterpartyMemberId: map['counterparty_member_id'] as String?,
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),
  );

  Map<String, dynamic> toJson() => toMap();
  static Debt fromJson(Map<String, dynamic> json) => fromMap(json);
}
