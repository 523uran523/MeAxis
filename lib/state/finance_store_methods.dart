import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/plan_item.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/data/models/category.dart';
import 'package:meaxis/core/calculators/free_balance_calculator.dart';

/// Extension methods for FinanceStore to support free balance calculation
/// This will be integrated into the main FinanceStore.dart after migration from Finance app
extension FinanceStoreFreeBalance on FinanceStore {
  int getFreeBalanceForToday() {
    // 1. Calculate total balance across all accounts
    int totalBalance = 0;
    for (final account in accounts) {
      totalBalance += account.balanceMinor;
    }

    // 2. Get current month key
    final monthKey = _getCurrentMonthKey();

    // 3. Get plan month data
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: planItems,
    );

    // 4. Calculate free balance
    return FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
  }

  String _getCurrentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  int getTotalBalanceMinor() {
    int total = 0;
    for (final account in accounts) {
      total += account.balanceMinor;
    }
    return total;
  }

  String? getFrequentCategoryId() {
    if (categoryFrequency.isEmpty) return null;

    final sorted = categoryFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.first.key;
  }
}

// Stubs (these will be in FinanceStore after copy)
class FinanceStore {
  final List<Account> accounts = [];
  final List<PlanItem> planItems = [];
  final Map<String, int> categoryFrequency = {};

  Future<void> addTransaction(Transaction transaction) async {}

  String formatMoney(int minor) => '${(minor / 100).toStringAsFixed(2)} ₽';
}
