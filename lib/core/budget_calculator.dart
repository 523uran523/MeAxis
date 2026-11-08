import '../data/models/plan_item.dart';

class MonthlyPlanSummary {
  const MonthlyPlanSummary({
    required this.plannedIncome,
    required this.factIncome,
    required this.mandatoryPlanned,
    required this.mandatoryFact,
    required this.categoryPlanned,
    required this.categoryFact,
    required this.savingsPlanned,
    required this.savingsFact,
    required this.reservePlanned,
    required this.freeToSpend,
    required this.remainingToSpend,
    required this.overspent,
  });

  final int plannedIncome;
  final int factIncome;
  final int mandatoryPlanned;
  final int mandatoryFact;
  final int categoryPlanned;
  final int categoryFact;
  final int savingsPlanned;
  final int savingsFact;
  final int reservePlanned;
  final int freeToSpend;
  final int remainingToSpend;
  final int overspent;

  int get plannedOutflow =>
      mandatoryPlanned + categoryPlanned + savingsPlanned + reservePlanned;

  int get factOutflow => mandatoryFact + categoryFact + savingsFact;
}

class BudgetCalculator {
  const BudgetCalculator._();

  static MonthlyPlanSummary calculate({
    required List<PlanItem> planItems,
    required int factIncome,
    required int mandatoryFact,
    required int categoryFact,
    required int savingsFact,
  }) {
    int sumKind(String kind) => planItems
        .where((i) => i.kind == kind)
        .fold<int>(0, (s, i) => s + i.plannedMinor);

    final plannedIncome = sumKind('income');
    final mandatoryPlanned = sumKind('mandatory');
    final categoryPlanned = sumKind('categoryLimit');
    final savingsPlanned = sumKind('saving');
    final reservePlanned = sumKind('reserve');

    final freeToSpend =
        plannedIncome -
        (mandatoryPlanned + categoryPlanned + savingsPlanned + reservePlanned);

    final remainingToSpend =
        plannedIncome - (mandatoryFact + categoryFact + savingsFact);
    final overspent = remainingToSpend < 0 ? -remainingToSpend : 0;

    return MonthlyPlanSummary(
      plannedIncome: plannedIncome,
      factIncome: factIncome,
      mandatoryPlanned: mandatoryPlanned,
      mandatoryFact: mandatoryFact,
      categoryPlanned: categoryPlanned,
      categoryFact: categoryFact,
      savingsPlanned: savingsPlanned,
      savingsFact: savingsFact,
      reservePlanned: reservePlanned,
      freeToSpend: freeToSpend,
      remainingToSpend: remainingToSpend,
      overspent: overspent,
    );
  }

  static int canSpendPerDay({
    required int remainingToSpend,
    required int upcomingMandatory,
    required int daysLeft,
  }) {
    if (daysLeft <= 0) return 0;
    final adjusted = remainingToSpend - upcomingMandatory;
    return (adjusted / daysLeft).round();
  }

  /// Returns true if free balance is less than mandatory expenses until month end.
  /// This indicates the user cannot cover essential expenses and should enter
  /// survival mode (hide non-essential categories, pause goals, show warning banner).
  static bool isSurvivalMode({
    required int freeBalanceMinor,
    required int mandatoryExpensesUntilMonthEndMinor,
  }) {
    return freeBalanceMinor < mandatoryExpensesUntilMonthEndMinor;
  }
}
