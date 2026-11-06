import 'money_visibility.dart';

const Object _unset = Object();

class Account {
  const Account({
    required this.id,
    required this.name,
    this.type = AccountType.cash,
    this.currency = 'RUB',
    this.balanceMinor = 0,
    this.color = 0xFF007AFF,
    this.icon = 0xf30c, // cupertino wallet (placeholder)
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
    this.ownerMemberId,
    this.visibility = MoneyVisibility.shared,
    this.reconciledAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currency;
  final int balanceMinor;
  final int color;
  final int icon;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Последняя сверка баланса (дата, когда баланс подтверждён).
  final DateTime? reconciledAt;

  /// Чей это кошелёк. `null` = общий счёт.
  final String? ownerMemberId;

  final MoneyVisibility visibility;

  Account copyWith({
    Object? name = _unset,
    Object? type = _unset,
    Object? currency = _unset,
    Object? balanceMinor = _unset,
    Object? color = _unset,
    Object? icon = _unset,
    Object? isArchived = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
    Object? ownerMemberId = _unset,
    Object? visibility = _unset,
    Object? reconciledAt = _unset,
  }) {
    return Account(
      id: id,
      name: name == _unset ? this.name : name as String,
      type: type == _unset ? this.type : type as AccountType,
      currency: currency == _unset ? this.currency : currency as String,
      balanceMinor: balanceMinor == _unset
          ? this.balanceMinor
          : balanceMinor as int,
      color: color == _unset ? this.color : color as int,
      icon: icon == _unset ? this.icon : icon as int,
      isArchived: isArchived == _unset ? this.isArchived : isArchived as bool,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      ownerMemberId: ownerMemberId == _unset
          ? this.ownerMemberId
          : ownerMemberId as String?,
      visibility: visibility == _unset
          ? this.visibility
          : visibility as MoneyVisibility,
      reconciledAt: reconciledAt == _unset
          ? this.reconciledAt
          : reconciledAt as DateTime?,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'type': type.dbValue,
    'currency': currency,
    'balance_minor': balanceMinor,
    'color': color,
    'icon': icon,
    'is_archived': isArchived ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'owner_member_id': ownerMemberId,
    'visibility': visibility.name,
    'reconciled_at': reconciledAt?.millisecondsSinceEpoch,
  };

  static Account fromMap(Map<String, dynamic> map) => Account(
    id: map['id'] as String,
    name: map['name'] as String,
    type: AccountTypeLabel.fromDb(map['type'] as String?),
    currency: (map['currency'] as String?) ?? 'RUB',
    balanceMinor: (map['balance_minor'] as num?)?.toInt() ?? 0,
    color: (map['color'] as num?)?.toInt() ?? 0xFF007AFF,
    icon: (map['icon'] as num?)?.toInt() ?? 0,
    isArchived: (map['is_archived'] as num?)?.toInt() == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    ownerMemberId: map['owner_member_id'] as String?,
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),
    reconciledAt: (map['reconciled_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['reconciled_at'] as num).toInt(),
          ),
  );

  Map<String, dynamic> toJson() => toMap();
  static Account fromJson(Map<String, dynamic> json) => fromMap(json);
}

enum AccountType { cash, card, deposit, savings }

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.cash => 'Наличные',
    AccountType.card => 'Карта',
    AccountType.deposit => 'Вклад',
    AccountType.savings => 'Накопления',
  };

  String get dbValue => name;

  static AccountType fromDb(String? value) {
    return AccountType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => AccountType.cash,
    );
  }
}
