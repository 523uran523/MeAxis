
class LoanPayment {
  const LoanPayment({
    required this.id,
    required this.loanId,
    required this.date,
    required this.amountMinor,
    required this.principalMinor,
    required this.interestMinor,
    required this.remainingMinor,
    this.note,
    required this.createdAt,
  });

  final String id;
  final String loanId;
  final DateTime date;
  final int amountMinor;
  final int principalMinor;
  final int interestMinor;
  final int remainingMinor;
  final String? note;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'loan_id': loanId,
        'payment_date': date.millisecondsSinceEpoch,
        'amount_minor': amountMinor,
        'principal_minor': principalMinor,
        'interest_minor': interestMinor,
        'remaining_minor': remainingMinor,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static LoanPayment fromMap(Map<String, dynamic> map) => LoanPayment(
        id: map['id'] as String,
        loanId: map['loan_id'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(
            (map['payment_date'] as num).toInt()),
        amountMinor: (map['amount_minor'] as num?)?.toInt() ?? 0,
        principalMinor: (map['principal_minor'] as num?)?.toInt() ?? 0,
        interestMinor: (map['interest_minor'] as num?)?.toInt() ?? 0,
        remainingMinor: (map['remaining_minor'] as num?)?.toInt() ?? 0,
        note: map['note'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static LoanPayment fromJson(Map<String, dynamic> json) => fromMap(json);
}
