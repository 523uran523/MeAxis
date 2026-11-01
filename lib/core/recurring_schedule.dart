import '../data/models/recurring_payment.dart';

DateTime shiftRecurringDate(DateTime d, PaymentFrequency frequency) {
  switch (frequency) {
    case PaymentFrequency.daily:
      return d.add(const Duration(days: 1));
    case PaymentFrequency.weekly:
      return d.add(const Duration(days: 7));
    case PaymentFrequency.monthly:
      var year = d.year;
      var month = d.month + 1;
      while (month > 12) {
        month -= 12;
        year += 1;
      }
      final lastDay = DateTime(
        year,
        month + 1,
        1,
      ).subtract(const Duration(days: 1)).day;
      final day = d.day > lastDay ? lastDay : d.day;
      return DateTime(year, month, day, d.hour, d.minute, d.second);
    case PaymentFrequency.yearly:
      if (d.month == DateTime.february && d.day == 29) {
        final nextYear = d.year + 1;
        final isLeap =
            (nextYear % 4 == 0 && nextYear % 100 != 0) || nextYear % 400 == 0;
        if (!isLeap) return DateTime(nextYear, 3, 1);
      }
      return DateTime(d.year + 1, d.month, d.day, d.hour, d.minute, d.second);
  }
}
