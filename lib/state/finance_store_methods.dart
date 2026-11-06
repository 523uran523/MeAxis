import 'package:meaxis/core/calculators/free_balance_calculator.dart';
import 'package:meaxis/core/calculators/money_scope.dart';

import '../data/models/money_visibility.dart';
import 'finance_store.dart';

extension FinanceStoreFreeBalance on FinanceStore {
  int getFreeBalanceForToday() => getFreeBalanceFor(MoneyScope.all);

  /// Свободный остаток с учётом области денег.
  ///
  /// `MoneyScope.all` возвращает ровно прежнее значение: старый вызов
  /// `getFreeBalanceForToday()` не меняет поведение.
  int getFreeBalanceFor(MoneyScope scope) {
    final totalBalance = totalBalanceMinorFor(scope);

    final monthKey = _currentMonthKey();

    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: scope == MoneyScope.all
          ? planItems
          : planItems
                .where(
                  (item) => item.visibility == MoneyVisibility.shared,
                )
                .toList(growable: false),
    );

    return FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
  }

  String? getFrequentCategoryId() => null;

  int getTotalBalanceMinor() => totalBalanceMinor;

  String _currentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }
}
