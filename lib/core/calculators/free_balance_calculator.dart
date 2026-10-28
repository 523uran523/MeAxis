import 'package:meaxis/data/models/plan_item.dart';

// Free Balance Calculator: "Свободно до конца месяца"
// Formula: Свободно = Баланс на счетах + Доходы по плану до конца месяца - Обязательные расходы до конца месяца

class FreeBalanceCalculator {
  /// Calculate free balance for current month
  static int calculateFreeBalance({
    required int currentBalanceMinor,
    required int expectedIncomeUntilMonthEndMinor,
    required int mandatoryExpensesUntilMonthEndMinor,
  }) {
    return currentBalanceMinor +
        expectedIncomeUntilMonthEndMinor -
        mandatoryExpensesUntilMonthEndMinor;
  }

  /// Get plan month data for calculation
  static PlanMonthSummary getPlanMonthData({
    required String monthKey,
    required List<PlanItem> planItems,
  }) {
    int totalIncome = 0;
    int totalMandatory = 0;

    for (final item in planItems) {
      if (item.monthKey != monthKey) continue;

      final amount = item.actualMinor ?? item.plannedMinor ?? 0;

      if (item.kind == 'income') {
        totalIncome += amount;
      } else if (item.kind == 'mandatory' ||
          item.kind == 'categoryLimit' ||
          item.kind == 'saving' ||
          item.kind == 'reserve') {
        totalMandatory += amount;
      }
    }

    return PlanMonthSummary(
      income: totalIncome,
      mandatory: totalMandatory,
    );
  }
}

class PlanMonthSummary {
  final int income;
  final int mandatory;

  PlanMonthSummary({
    required this.income,
    required this.mandatory,
  });
}

// Use the real Finance PlanItem data model.
import 'package:meaxis/data/models/plan_item.dart';
