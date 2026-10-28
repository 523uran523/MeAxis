import 'package:meaxis/data/models/plan_item.dart';

class FreeBalanceCalculator {
  static int calculateFreeBalance({
    required int currentBalanceMinor,
    required int expectedIncomeUntilMonthEndMinor,
    required int mandatoryExpensesUntilMonthEndMinor,
  }) {
    return currentBalanceMinor +
        expectedIncomeUntilMonthEndMinor -
        mandatoryExpensesUntilMonthEndMinor;
  }

  static PlanMonthSummary getPlanMonthData({
    required String monthKey,
    required List<PlanItem> planItems,
  }) {
    int totalIncome = 0;
    int totalMandatory = 0;

    for (final item in planItems) {
      if (item.monthKey != monthKey) continue;
      final amount = item.actualMinor ?? item.plannedMinor;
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
