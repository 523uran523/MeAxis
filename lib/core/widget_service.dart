import 'package:home_widget/home_widget.dart';

import '../core/budget_calculator.dart';
import '../core/calculators/free_balance_calculator.dart';
import '../state/finance_store.dart';
import '../state/focus_store.dart';

/// Pushes summary data into the Android home screen widget.
///
/// The native provider is [MeAxisWidgetProvider] (see
/// `android/app/src/main/kotlin/.../MeAxisWidgetProvider.kt`).
class WidgetService {
  static Future<void> update(FinanceStore store, {FocusStore? focus}) async {
    await HomeWidget.saveWidgetData<String>('widget_title', 'MeAxis');
    await HomeWidget.saveWidgetData<String>(
      'widget_progress',
      '${formatBalance(store.totalBalanceMinor)} ₽',
    );

    // 1x1 widget: canSpendPerDay
    final now = DateTime.now();
    final monthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final plan = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: store.planItems,
    );
    final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: store.totalBalanceMinor,
      expectedIncomeUntilMonthEndMinor: plan.income,
      mandatoryExpensesUntilMonthEndMinor: plan.mandatory,
    );
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day + 1;
    final canSpendPerDayMinor = BudgetCalculator.canSpendPerDay(
      remainingToSpend: freeBalance,
      upcomingMandatory: 0,
      daysLeft: daysLeft,
    );
    await HomeWidget.saveWidgetData<String>(
      'widget_1x1_amount',
      '${formatBalance(canSpendPerDayMinor)} ₽',
    );

    final parts = <String>[];
    final active = store.activeAccounts.length;
    parts.add('$active ${_plural(active, 'счёт', 'счёта', 'счетов')}');

    if (focus != null) {
      final tasks = focus.todaysTasks().length;
      parts.add(
        '$tasks ${_plural(tasks, 'задача', 'задачи', 'задач')} сегодня',
      );
      final minutes = focus.minutesForDay(DateTime.now());
      if (minutes > 0) parts.add('$minutes мин фокуса');
    }

    await HomeWidget.saveWidgetData<String>(
      'widget_subtitle',
      parts.join(' · '),
    );
    await HomeWidget.updateWidget(
      androidName: 'MeAxisWidgetProvider',
      iOSName: 'MeAxisWidget',
    );
  }

  static String formatBalance(int minor) {
    return (minor / 100.0).toStringAsFixed(2);
  }

  static String _plural(int n, String one, String few, String many) {
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod100 >= 11 && mod100 <= 14) return many;
    if (mod10 == 1) return one;
    if (mod10 >= 2 && mod10 <= 4) return few;
    return many;
  }
}
