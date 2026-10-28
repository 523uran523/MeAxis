import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/plan_item.dart';
import 'package:meaxis/core/calculators/free_balance_calculator.dart';
import 'finance_store.dart';

extension FinanceStoreFreeBalance on FinanceStore {
  int getFreeBalanceForToday() {
    int totalBalance = 0;
    for (final account in accounts) {
      totalBalance += account.balanceMinor;
    }

    final monthKey = _currentMonthKey();

    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: planItems,
    );

    return FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
  }

  String? getFrequentCategoryId() => null;

  int getTotalBalanceMinor() {
    int total = 0;
    for (final account in accounts) {
      total += account.balanceMinor;
    }
    return total;
  }

  String _currentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }
}
