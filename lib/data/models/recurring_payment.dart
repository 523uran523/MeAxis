
// Reuse transaction type enums.
import 'transaction.dart';

enum PaymentFrequency { daily, weekly, monthly, yearly }

extension PaymentFrequencyLabel on PaymentFrequency {
  String get label => switch (this) {
        PaymentFrequency.daily => 'Ежедневно',
        PaymentFrequency.weekly => 'Еженедельно',
        PaymentFrequency.monthly => 'Ежемесячно',
        PaymentFrequency.yearly => 'Ежегодно',
      };

  String get dbValue => name;

  static PaymentFrequency fromDb(String? value) {
    return PaymentFrequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => PaymentFrequency.monthly,
    );
  }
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
  }) {
    return RecurringPayment(
      id: id,
      title: title == _unset ? this.title : title as String,
      amountMinor: amountMinor == _unset ? this.amountMinor : amountMinor as int,
      accountId: accountId == _unset ? this.accountId : accountId as String,
      categoryId: categoryId == _unset ? this.categoryId : categoryId as String?,
      type: type == _unset ? this.type : type as TransactionType,
      frequency: frequency == _unset ? this.frequency : frequency as PaymentFrequency,
      nextDueDate: nextDueDate == _unset
          ? this.nextDueDate
          : nextDueDate as DateTime,
      autoPost: autoPost == _unset ? this.autoPost : autoPost as bool,
      remind: remind == _unset ? this.remind : remind as bool,
      isActive: isActive == _unset ? this.isActive : isActive as bool,
      note: note == _unset ? this.note : note as String?,
      createdAt: createdAt == _unset ? this.createdAt : createdAt as DateTime,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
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
      };

  static RecurringPayment fromMap(Map<String, dynamic> map) =>
      RecurringPayment(
        id: map['id'] as String,
        title: map['title'] as String,
        amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
        accountId: map['account_id'] as String,
        categoryId: map['category_id'] as String?,
        type: TransactionTypeLabel.fromDb(map['type'] as String?),
        frequency: PaymentFrequencyLabel.fromDb(map['frequency'] as String?),
        nextDueDate: DateTime.fromMillisecondsSinceEpoch(
            (map['next_due_date'] as num).toInt()),
        autoPost: (map['auto_post'] as num?)?.toInt() == 1,
        remind: (map['remind'] as num?)?.toInt() != 0,
        isActive: (map['is_active'] as num?)?.toInt() != 0,
        note: map['note'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            (map['updated_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static RecurringPayment fromJson(Map<String, dynamic> json) =>
      fromMap(json);
}
