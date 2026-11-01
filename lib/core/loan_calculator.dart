class LoanScheduleEntry {
  const LoanScheduleEntry({
    required this.index,
    required this.date,
    required this.paymentMinor,
    required this.principalMinor,
    required this.interestMinor,
    required this.remainingMinor,
  });

  final int index;
  final DateTime date;
  final int paymentMinor;
  final int principalMinor;
  final int interestMinor;
  final int remainingMinor;
}

class LoanCalculator {
  const LoanCalculator._();

  static int annuityPayment({
    required int principalMinor,
    required double annualRatePercent,
    required int termMonths,
  }) {
    if (termMonths <= 0) return 0;
    final r = annualRatePercent / 100 / 12;
    if (r == 0) return (principalMinor / termMonths).round();
    // Use iterative for accuracy? standard formula
    double p = principalMinor.toDouble();
    final payment = p * r / (1 - 1 / _pow(1 + r, termMonths));
    return payment.round();
  }

  static List<LoanScheduleEntry> schedule({
    required int principalMinor,
    required double annualRatePercent,
    required int termMonths,
    required DateTime startDate,
    required String type, // annuity / differentiated
  }) {
    final entries = <LoanScheduleEntry>[];
    final r = annualRatePercent / 100 / 12;
    final basePayment = type == 'annuity'
        ? annuityPayment(
            principalMinor: principalMinor,
            annualRatePercent: annualRatePercent,
            termMonths: termMonths,
          )
        : 0;
    int remaining = principalMinor;
    for (var i = 0; i < termMonths && remaining > 0; i++) {
      final interest = (remaining * r).round();
      int principalPart;
      int payment;
      if (type == 'annuity') {
        payment = (i == termMonths - 1) ? remaining + interest : basePayment;
        principalPart = payment - interest;
        if (principalPart > remaining) {
          principalPart = remaining;
          payment = principalPart + interest;
        }
      } else {
        principalPart = (principalMinor / termMonths).round();
        if (principalPart > remaining) principalPart = remaining;
        payment = principalPart + interest;
      }
      remaining -= principalPart;
      if (remaining < 0) remaining = 0;
      entries.add(
        LoanScheduleEntry(
          index: i + 1,
          date: DateTime(startDate.year, startDate.month + i, startDate.day),
          paymentMinor: payment,
          principalMinor: principalPart,
          interestMinor: interest,
          remainingMinor: remaining,
        ),
      );
    }
    return entries;
  }

  static double _pow(double base, int exp) {
    double res = 1;
    for (var i = 0; i < exp; i++) {
      res *= base;
    }
    return res;
  }

  static int totalOverpayment(List<LoanScheduleEntry> schedule, int principal) {
    final total = schedule.fold<int>(0, (s, e) => s + e.paymentMinor);
    return total - principal;
  }
}
