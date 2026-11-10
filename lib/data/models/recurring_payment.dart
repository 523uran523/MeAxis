// Reuse transaction type enums.
import 'package:flutter/widgets.dart' show BuildContext;

import 'money_visibility.dart';
import 'transaction.dart';
import '../../l10n/app_localizations.dart';

enum PaymentFrequency { daily, weekly, monthly, yearly }

extension PaymentFrequencyLabel on PaymentFrequency {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      PaymentFrequency.daily => l10n.rpFreqDaily,
      PaymentFrequency.weekly => l10n.rpFreqWeekly,
      PaymentFrequency.monthly => l10n.rpFreqMonthly,
      PaymentFrequency.yearly => l10n.rpFreqYearly,
    };
  }

  String get dbValue => name;

  static PaymentFrequency fromDb(String? value) {
    return PaymentFrequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => PaymentFrequency.monthly,
    );
  }
}

/// Тип регулярного платежа: обычный счёт, подписка или доход.
enum RecurringKind { bill, subscription, income }

extension RecurringKindLabel on RecurringKind {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      RecurringKind.bill => l10n.rpKindBill,
      RecurringKind.subscription => l10n.rpKindSubscription,
      RecurringKind.income => l10n.rpKindIncome,
    };
  }

  static RecurringKind fromDb(String? value) => switch (value) {
    'subscription' => RecurringKind.subscription,
    'income' => RecurringKind.income,
    _ => RecurringKind.bill,
  };
}

const Object _unset = Object();

class RecurringPayment {
  const RecurringPayment({
    required this.id,
    required this.title,
    required this.amountMinor,
    required this.accountId,
    this.categoryId,
    this.type = TransactionType.expense,
    this.frequency = PaymentFrequency.monthly,
    required this.nextDueDate,
    this.autoPost = false,
    this.remind = true,
    this.isActive = true,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.ownerMemberId,
    this.visibility = MoneyVisibility.shared,
    this.kind = RecurringKind.bill,
    this.trialEndsAt,
    this.cancelBeforeDays,
    this.vendorUrl,
    this.autoRenew = true,
    this.listId,
  });

  final String id;
  final String title;
  final int amountMinor;
  final String accountId;
  final String? categoryId;
  final TransactionType type;
  final PaymentFrequency frequency;
  final DateTime nextDueDate;
  final bool autoPost;
  final bool remind;
  final bool isActive;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Чей это платёж. `null` = общий.
  final String? ownerMemberId;

  final MoneyVisibility visibility;

  final RecurringKind kind;

  /// Конец пробного периода подписки.
  final DateTime? trialEndsAt;

  /// За сколько дней предупредить об отмене.
  final int? cancelBeforeDays;

  /// Ссылка на страницу отмены/управления подпиской.
  final String? vendorUrl;

  final bool autoRenew;

  /// «Корзина» регулярного платежа: список, который превращается в операцию.
  final String? listId;

  bool get isSubscription => kind == RecurringKind.subscription;

  /// Дата, до которой нужно отменить подписку, чтобы не списали.
  DateTime? get cancelDeadline {
    final days = cancelBeforeDays;
    if (days == null || days <= 0) return null;
    return DateTime(
      nextDueDate.year,
      nextDueDate.month,
      nextDueDate.day,
    ).subtract(Duration(days: days));
  }

  RecurringPayment copyWith({
    Object? title = _unset,
    Object? amountMinor = _unset,
    Object? accountId = _unset,
    Object? categoryId = _unset,
    Object? type = _unset,
    Object? frequency = _unset,
    Object? nextDueDate = _unset,
    Object? autoPost = _unset,
    Object? remind = _unset,
    Object? isActive = _unset,
    Object? note = _unset,
    Object? createdAt = _unset,
    Object? updatedAt = _unset,
    Object? ownerMemberId = _unset,
    Object? visibility = _unset,
    Object? kind = _unset,
    Object? trialEndsAt = _unset,
    Object? cancelBeforeDays = _unset,
    Object? vendorUrl = _unset,
    Object? autoRenew = _unset,
    Object? listId = _unset,
  }) {
    return RecurringPayment(
      id: id,
      title: title == _unset ? this.title : title as String,
      amountMinor: amountMinor == _unset
          ? this.amountMinor
          : amountMinor as int,
      accountId: accountId == _unset ? this.accountId : accountId as String,
      categoryId: categoryId == _unset
          ? this.categoryId
          : categoryId as String?,
      type: type == _unset ? this.type : type as TransactionType,
      frequency: frequency == _unset
          ? this.frequency
          : frequency as PaymentFrequency,
      nextDueDate: nextDueDate == _unset
          ? this.nextDueDate
          : nextDueDate as DateTime,
      autoPost: autoPost == _unset ? this.autoPost : autoPost as bool,
      remind: remind == _unset ? this.remind : remind as bool,
      isActive: isActive == _unset ? this.isActive : isActive as bool,
      note: note == _unset ? this.note : note as String?,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      ownerMemberId: ownerMemberId == _unset
          ? this.ownerMemberId
          : ownerMemberId as String?,
      visibility: visibility == _unset
          ? this.visibility
          : visibility as MoneyVisibility,
      kind: kind == _unset ? this.kind : kind as RecurringKind,
      trialEndsAt: trialEndsAt == _unset
          ? this.trialEndsAt
          : trialEndsAt as DateTime?,
      cancelBeforeDays: cancelBeforeDays == _unset
          ? this.cancelBeforeDays
          : cancelBeforeDays as int?,
      vendorUrl: vendorUrl == _unset ? this.vendorUrl : vendorUrl as String?,
      autoRenew: autoRenew == _unset ? this.autoRenew : autoRenew as bool,
      listId: listId == _unset ? this.listId : listId as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount_minor': amountMinor,
    'account_id': accountId,
    'category_id': categoryId,
    'type': type.name,
    'frequency': frequency.dbValue,
    'next_due_date': nextDueDate.millisecondsSinceEpoch,
    'auto_post': autoPost ? 1 : 0,
    'remind': remind ? 1 : 0,
    'is_active': isActive ? 1 : 0,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'owner_member_id': ownerMemberId,
    'visibility': visibility.name,
    'kind': kind.name,
    'trial_ends_at': trialEndsAt?.millisecondsSinceEpoch,
    'cancel_before_days': cancelBeforeDays,
    'vendor_url': vendorUrl,
    'auto_renew': autoRenew ? 1 : 0,
    'list_id': listId,
  };

  static RecurringPayment fromMap(Map<String, dynamic> map) => RecurringPayment(
    id: map['id'] as String,
    title: map['title'] as String,
    amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
    accountId: map['account_id'] as String,
    categoryId: map['category_id'] as String?,
    type: TransactionTypeLabel.fromDb(map['type'] as String?),
    frequency: PaymentFrequencyLabel.fromDb(map['frequency'] as String?),
    nextDueDate: DateTime.fromMillisecondsSinceEpoch(
      (map['next_due_date'] as num).toInt(),
    ),
    autoPost: (map['auto_post'] as num?)?.toInt() == 1,
    remind: (map['remind'] as num?)?.toInt() != 0,
    isActive: (map['is_active'] as num?)?.toInt() != 0,
    note: map['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    ownerMemberId: map['owner_member_id'] as String?,
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),
    kind: RecurringKindLabel.fromDb(map['kind'] as String?),
    trialEndsAt: (map['trial_ends_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['trial_ends_at'] as num).toInt(),
          ),
    cancelBeforeDays: (map['cancel_before_days'] as num?)?.toInt(),
    vendorUrl: map['vendor_url'] as String?,
    autoRenew: (map['auto_renew'] as num?)?.toInt() != 0,
    listId: map['list_id'] as String?,
  );

  Map<String, dynamic> toJson() => toMap();
  static RecurringPayment fromJson(Map<String, dynamic> json) => fromMap(json);
}
