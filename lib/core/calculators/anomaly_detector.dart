import '../../data/models/transaction.dart';

/// Трата, заметно превышающая обычный уровень категории.
class CategoryAnomaly {
  const CategoryAnomaly({
    required this.categoryId,
    required this.categoryName,
    required this.spentMinor,
    required this.averageMinor,
  });

  final String categoryId;
  final String categoryName;

  /// Сумма трат по категории в проверяемом месяце.
  final int spentMinor;

  /// Среднемесячная сумма по категории за предыдущие месяцы.
  final int averageMinor;

  /// Насколько трата больше среднего, в разах.
  double get ratio => averageMinor <= 0 ? 0 : spentMinor / averageMinor;

  /// Превышение обычного уровня в деньгах.
  int get excessMinor => spentMinor - averageMinor;
}

/// Аномалии расходов: категория потрачена сильнее обычного уровня.
///
/// Порог — среднее за три предыдущих месяца, умноженное на
/// [thresholdMultiplier]. Берутся только категории с историей хотя бы в
/// одном предыдущем месяце, иначе сравнивать не с чем.
class AnomalyCalculator {
  const AnomalyCalculator._();

  static const double thresholdMultiplier = 1.4;

  /// Расходы по категориям за месяц.
  static Map<String, int> _spentByCategory(
    Iterable<FinanceTransaction> transactions,
    DateTime month, {
    String? memberId,
  }) {
    final result = <String, int>{};
    for (final tx in transactions) {
      if (tx.type != TransactionType.expense) continue;
      if (memberId != null && tx.memberId != memberId) continue;
      if (tx.date.year != month.year || tx.date.month != month.month) continue;
      final category = tx.categoryId;
      if (category == null || category.isEmpty) continue;
      result[category] = (result[category] ?? 0) + tx.amountMinor;
    }
    return result;
  }

  /// Средний расход по категориям за [months] месяцев до [month].
  ///
  /// Месяц без трат не участвует в делении, чтобы новый участник или новая
  /// категория не получали заниженную норму.
  static Map<String, int> averageByCategory({
    required Iterable<FinanceTransaction> transactions,
    required DateTime month,
    String? memberId,
    int months = 3,
  }) {
    final totals = <String, int>{};
    final used = <String>{};
    for (var i = 1; i <= months; i++) {
      final previous = DateTime(month.year, month.month - i);
      final byCategory = _spentByCategory(
        transactions,
        previous,
        memberId: memberId,
      );
      if (byCategory.isEmpty) continue;
      used.add('${previous.year}-${previous.month}');
      for (final entry in byCategory.entries) {
        totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
      }
    }
    if (used.isEmpty) return const <String, int>{};
    final divisor = used.length;
    return totals.map((key, value) => MapEntry(key, value ~/ divisor));
  }

  /// Аномальные категории месяца [month] по сравнению с тремя предыдущими.
  static List<CategoryAnomaly> detectForMonth({
    required Iterable<FinanceTransaction> transactions,
    required DateTime month,
    required String Function(String categoryId) categoryName,
    String? memberId,
  }) {
    final spent = _spentByCategory(transactions, month, memberId: memberId);
    if (spent.isEmpty) return const <CategoryAnomaly>[];
    final averages = averageByCategory(
      transactions: transactions,
      month: month,
      memberId: memberId,
    );
    if (averages.isEmpty) return const <CategoryAnomaly>[];

    final anomalies = <CategoryAnomaly>[];
    for (final entry in spent.entries) {
      final average = averages[entry.key] ?? 0;
      if (average <= 0) continue;
      if (entry.value <= average * thresholdMultiplier) continue;
      anomalies.add(
        CategoryAnomaly(
          categoryId: entry.key,
          categoryName: categoryName(entry.key),
          spentMinor: entry.value,
          averageMinor: average,
        ),
      );
    }

    anomalies.sort((a, b) => b.excessMinor.compareTo(a.excessMinor));
    return List<CategoryAnomaly>.unmodifiable(anomalies);
  }
}
