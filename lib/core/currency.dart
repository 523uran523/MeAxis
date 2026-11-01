/// Fixed exchange-rate helpers for multi-currency balances.
///
/// Rates are stored as units of the base currency (RUB) per one unit of the
/// source currency. Example: USD -> 90 means 1 USD = 90 RUB.
int convertMinorToBase({
  required int amountMinor,
  required String fromCurrency,
  required Map<String, double> ratesToBase,
}) {
  final rate = ratesToBase[fromCurrency] ?? 1.0;
  return (amountMinor * rate).round();
}

int convertMinorBetween({
  required int amountMinor,
  required String fromCurrency,
  required String toCurrency,
  required Map<String, double> ratesToBase,
}) {
  final fromRate = ratesToBase[fromCurrency] ?? 1.0;
  final toRate = ratesToBase[toCurrency] ?? 1.0;
  if (toRate == 0) return amountMinor;
  return ((amountMinor / 100.0) * (fromRate / toRate) * 100).round();
}
