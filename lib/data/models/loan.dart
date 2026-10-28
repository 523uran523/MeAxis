
class Loan {
  const Loan({
    required this.id,
    required this.title,
    required this.principalMinor,
    this.annualRatePercent = 0,
    required this.termMonths,
    this.loanType = 'annuity',
    required this.startDate,
    this.accountId,
    required this.remainingMinor,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final int principalMinor;
  final double annualRatePercent;
  final int termMonths;
  final String loanType; // annuity / differentiated
  final DateTime startDate;
  final String? accountId;
  final int remainingMinor;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isClosed => remainingMinor <= 0;

  Loan copyWith({
    Object? title = const Object(),
    Object? principalMinor = const Object(),
    Object? annualRatePercent = const Object(),
    Object? termMonths = const Object(),
    Object? loanType = const Object(),
    Object? startDate = const Object(),
    Object? accountId = const Object(),
    Object? remainingMinor = const Object(),
    Object? updatedAt = const Object(),
    Object? deletedAt = const Object(),
  }) {
    return Loan(
      id: id,
      title: title is String ? title : this.title,
      principalMinor:
          principalMinor is int ? principalMinor : this.principalMinor,
      annualRatePercent: annualRatePercent is double
          ? annualRatePercent
          : this.annualRatePercent,
      termMonths: termMonths is int ? termMonths : this.termMonths,
      loanType: loanType is String ? loanType : this.loanType,
      startDate: startDate is DateTime ? startDate : this.startDate,
      accountId: accountId == const Object()
          ? this.accountId
          : (accountId as String?),
      remainingMinor:
          remainingMinor is int ? remainingMinor : this.remainingMinor,
      createdAt: createdAt,
      updatedAt: updatedAt is DateTime ? updatedAt : this.updatedAt,
      deletedAt: deletedAt == const Object()
          ? this.deletedAt
          : (deletedAt as DateTime?),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'principal_minor': principalMinor,
        'annual_rate': annualRatePercent,
        'term_months': termMonths,
        'loan_type': loanType,
        'start_date': startDate.millisecondsSinceEpoch,
        'account_id': accountId,
        'remaining_minor': remainingMinor,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': deletedAt?.millisecondsSinceEpoch,
      };

  static Loan fromMap(Map<String, dynamic> map) => Loan(
        id: map['id'] as String,
        title: map['title'] as String,
        principalMinor: (map['principal_minor'] as num?)?.toInt() ?? 0,
        annualRatePercent: (map['annual_rate'] as num?)?.toDouble() ?? 0,
        termMonths: (map['term_months'] as num?)?.toInt() ?? 0,
        loanType: (map['loan_type'] as String?) ?? 'annuity',
        startDate: DateTime.fromMillisecondsSinceEpoch(
            (map['start_date'] as num).toInt()),
        accountId: map['account_id'] as String?,
        remainingMinor: (map['remaining_minor'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            (map['updated_at'] as num).toInt()),
        deletedAt: (map['deleted_at'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (map['deleted_at'] as num).toInt()),
      );

  Map<String, dynamic> toJson() => toMap();
  static Loan fromJson(Map<String, dynamic> json) => fromMap(json);
}
