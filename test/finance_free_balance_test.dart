import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/core/calculators/free_balance_calculator.dart';
import 'package:meaxis/data/models/plan_item.dart';

void main() {
  group('Free Balance Calculator', () {
    test('Свободно = баланс + доходы - расходы', () {
      final result = FreeBalanceCalculator.calculateFreeBalance(
        currentBalanceMinor: 5000000, // 50 000 ₽
        expectedIncomeUntilMonthEndMinor: 2000000, // 20 000 ₽
        mandatoryExpensesUntilMonthEndMinor: 1500000, // 15 000 ₽
      );

      expect(result, equals(5500000)); // 55 000 ₽
    });

    test('Свободно при нулевом балансе', () {
      final result = FreeBalanceCalculator.calculateFreeBalance(
        currentBalanceMinor: 0,
        expectedIncomeUntilMonthEndMinor: 1000000,
        mandatoryExpensesUntilMonthEndMinor: 500000,
      );

      expect(result, equals(500000));
    });

    test('Свободно становится отрицательным при больших расходах', () {
      final result = FreeBalanceCalculator.calculateFreeBalance(
        currentBalanceMinor: 1000000,
        expectedIncomeUntilMonthEndMinor: 0,
        mandatoryExpensesUntilMonthEndMinor: 2000000,
      );

      expect(result, equals(-1000000));
    });

    test('getPlanMonthData собирает корректные суммы', () {
      final planItems = [
        PlanItem(
          id: '1',
          monthKey: '2026-10',
          kind: 'income',
          plannedMinor: 1000000,
          actualMinor: 1000000,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
        PlanItem(
          id: '2',
          monthKey: '2026-10',
          kind: 'mandatory',
          plannedMinor: 500000,
          actualMinor: 500000,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
        PlanItem(
          id: '3',
          monthKey: '2026-10',
          kind: 'categoryLimit',
          plannedMinor: 300000,
          actualMinor: 300000,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
        PlanItem(
          id: '4',
          monthKey: '2026-11',
          kind: 'income',
          plannedMinor: 999,
          actualMinor: 999,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ), // другой месяц
      ];

      final result = FreeBalanceCalculator.getPlanMonthData(
        monthKey: '2026-10',
        planItems: planItems,
      );

      expect(result.income, equals(1000000));
      expect(result.mandatory, equals(800000));
    });
  });
}
