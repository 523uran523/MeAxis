import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/task.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';

class MonthClosingScreen extends StatefulWidget {
  const MonthClosingScreen({super.key});

  @override
  State<MonthClosingScreen> createState() => _MonthClosingScreenState();
}

class _MonthClosingScreenState extends State<MonthClosingScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  String _monthKey(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final focusStore = context.watch<FocusStore>();
    final colors = context.colors;
    final now = _month;

    final periodKey = _monthKey(now);

    // Unpaid recurring payments whose next due date falls into selected month.
    final unpaidRecurring =
        store.recurringPayments
            .where(
              (p) =>
                  p.isActive &&
                  p.nextDueDate.year == now.year &&
                  p.nextDueDate.month == now.month,
            )
            .toList()
          ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

    // Monthly budgets and over-budget categories.
    final cats = store.expenseByCategory(now);
    final totalExpense = cats.values.fold<int>(0, (s, v) => s + v);
    final monthlyBudgets = store.budgets
        .where((b) => b.period == 'month' && b.periodKey == periodKey)
        .toList();
    final budgetOverages = monthlyBudgets.where((budget) {
      final spent = budget.categoryId == null
          ? totalExpense
          : (cats[budget.categoryId] ?? 0);
      final limit = budget.limitAmountMinor;
      return limit > 0 && spent > limit;
    }).toList();

    // Incomplete high-priority tasks due this month.
    final highPriorityTasks =
        focusStore.tasks
            .where(
              (t) =>
                  !t.archived &&
                  t.status != TaskStatus.done &&
                  t.completedAt == null &&
                  t.deadlineAt != null &&
                  t.deadlineAt!.year == now.year &&
                  t.deadlineAt!.month == now.month &&
                  (t.priority == TaskPriority.high ||
                      t.priority == TaskPriority.urgent),
            )
            .toList()
          ..sort((a, b) {
            final pa = a.priority.index;
            final pb = b.priority.index;
            if (pa != pb) return pb.compareTo(pa);
            return a.deadlineAt!.compareTo(b.deadlineAt!);
          });

    final plan = store.planSummary(periodKey);
    final hasPlan =
        plan.plannedIncome > 0 ||
        plan.mandatoryPlanned > 0 ||
        plan.categoryPlanned > 0 ||
        plan.savingsPlanned > 0 ||
        plan.reservePlanned > 0;

    final prevMonth = DateTime(now.year, now.month - 1);
    final incomeDelta =
        store.incomeForMonth(now) - store.incomeForMonth(prevMonth);
    final expenseDelta =
        store.expensesForMonth(now) - store.expensesForMonth(prevMonth);

    final recommendations = <String>[];
    if (unpaidRecurring.isNotEmpty) {
      recommendations.add(
        'Осталось неоплаченных регулярных платежей: ${unpaidRecurring.length} '
        'на ${formatMoney(unpaidRecurring.fold<int>(0, (s, p) => s + p.amountMinor))}.',
      );
    }
    if (budgetOverages.isNotEmpty) {
      final names = budgetOverages
          .map((b) {
            if (b.categoryId == null) return 'общий бюджет';
            return store.categoryById(b.categoryId!)?.name ?? b.categoryId!;
          })
          .join(', ');
      recommendations.add(
        'Превышен бюджет в категориях: $names. Сократите траты до конца месяца.',
      );
    }
    if (highPriorityTasks.isNotEmpty) {
      recommendations.add(
        'Не закрыто приоритетных задач: ${highPriorityTasks.length}. '
        'Сфокусируйтесь на них до окончания месяца.',
      );
    }
    if (store.incomeForMonth(now) - store.expensesForMonth(now) < 0) {
      recommendations.add(
        'Расходы превысили доходы за месяц. Проверьте крупные траты.',
      );
    }
    if (expenseDelta > 0 && store.expensesForMonth(prevMonth) > 0) {
      recommendations.add(
        'Расходы выросли относительно прошлого месяца на '
        '${formatMoney(expenseDelta)}.',
      );
    }
    if (recommendations.isEmpty) {
      recommendations.add(
        'Месяц закрыт без критических отклонений. Можно переносить план на следующий месяц.',
      );
    }

    final children = <Widget>[
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Сводка закрытия',
              style: TextStyle(
                color: colors.label,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Неоплаченные платежи, перерасходы, задачи и бюджет vs факт.',
              style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Доходы',
        value: formatMoney(store.incomeForMonth(now)),
        icon: CupertinoIcons.plus_circle,
        tint: colors.green,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Расходы',
        value: formatMoney(store.expensesForMonth(now)),
        icon: CupertinoIcons.minus_circle,
        tint: colors.red,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Баланс',
        value: formatMoney(
          store.incomeForMonth(now) - store.expensesForMonth(now),
        ),
        icon: CupertinoIcons.chart_pie,
        tint: colors.accent,
      ),
      if (incomeDelta != 0 || store.incomeForMonth(prevMonth) > 0) ...[
        const SizedBox(height: 8),
        StatTile(
          label: 'Доходы к прошлому месяцу',
          value: (incomeDelta >= 0 ? '+' : '') + formatMoney(incomeDelta),
          icon: incomeDelta >= 0
              ? CupertinoIcons.arrow_up_right
              : CupertinoIcons.arrow_down_right,
          tint: incomeDelta >= 0 ? colors.green : colors.red,
        ),
      ],
      if (expenseDelta != 0 || store.expensesForMonth(prevMonth) > 0) ...[
        const SizedBox(height: 8),
        StatTile(
          label: 'Расходы к прошлому месяцу',
          value: (expenseDelta >= 0 ? '+' : '') + formatMoney(expenseDelta),
          icon: expenseDelta >= 0
              ? CupertinoIcons.arrow_up_right
              : CupertinoIcons.arrow_down_right,
          tint: expenseDelta >= 0 ? colors.red : colors.green,
        ),
      ],
      if (hasPlan) ...[
        const SizedBox(height: 16),
        SectionLabel('Бюджет vs факт'),
        AppCard(
          child: Column(
            children: [
              StatTile(
                label: 'План доходов',
                value: formatMoney(plan.plannedIncome),
                icon: CupertinoIcons.plus_circle,
                tint: colors.green,
              ),
              const SizedBox(height: 8),
              StatTile(
                label: 'План расходов',
                value: formatMoney(plan.plannedOutflow),
                icon: CupertinoIcons.minus_circle,
                tint: colors.red,
              ),
              const SizedBox(height: 8),
              StatTile(
                label: 'Свободно к тратам',
                value: formatMoney(plan.freeToSpend),
                icon: CupertinoIcons.checkmark_seal,
                tint: plan.freeToSpend >= 0 ? colors.accent : colors.red,
              ),
              const SizedBox(height: 8),
              StatTile(
                label: 'Факт расходов',
                value: formatMoney(plan.factOutflow),
                icon: CupertinoIcons.minus_circle,
                tint: colors.red,
              ),
              if (plan.overspent > 0) ...[
                const SizedBox(height: 8),
                StatTile(
                  label: 'Перерасход',
                  value: formatMoney(plan.overspent),
                  icon: CupertinoIcons.exclamationmark_triangle,
                  tint: colors.red,
                ),
              ],
            ],
          ),
        ),
      ],
      if (unpaidRecurring.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('Неоплаченные регулярные платежи'),
        ...unpaidRecurring.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Row(
                children: [
                  Icon(CupertinoIcons.calendar, size: 16, color: colors.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(p.title)),
                  Text(
                    formatMoney(p.amountMinor),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      if (budgetOverages.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('Перерасход бюджета'),
        ...budgetOverages.map((budget) {
          final spent = budget.categoryId == null
              ? totalExpense
              : (cats[budget.categoryId] ?? 0);
          final limit = budget.limitAmountMinor;
          final cat = budget.categoryId == null
              ? null
              : store.categoryById(budget.categoryId!);
          final name = budget.categoryId == null
              ? 'Общий бюджет'
              : (cat?.name ?? budget.categoryId!);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(name)),
                      Text(
                        '${formatMoney(spent)} / ${formatMoney(limit)}',
                        style: TextStyle(
                          color: colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(value: 1.0, color: colors.red),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Превышение: ${formatMoney(spent - limit)}',
                      style: TextStyle(color: colors.red, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
      if (highPriorityTasks.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('Незакрытые приоритетные задачи'),
        ...highPriorityTasks.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.checkmark_square,
                    size: 16,
                    color: colors.secondaryLabel,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t.title)),
                  Text(
                    DateFormat('d MMM', 'ru').format(t.deadlineAt!),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      const SizedBox(height: 16),
      SectionLabel('Рекомендации'),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: recommendations
              .map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: colors.accent)),
                      Expanded(
                        child: Text(
                          r,
                          style: TextStyle(color: colors.label, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Итоги месяца · ${now.month}.${now.year}'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_left),
          onPressed: () => _shift(-1),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_right),
          onPressed: () => _shift(1),
        ),
      ),
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: children),
      ),
    );
  }
}

// Convenience aliases for possible naming used by other parts of the app.
class MonthlyClosingScreen extends MonthClosingScreen {
  const MonthlyClosingScreen({super.key});
}

class MonthSummaryScreen extends MonthClosingScreen {
  const MonthSummaryScreen({super.key});
}

class MonthlySummaryScreen extends MonthClosingScreen {
  const MonthlySummaryScreen({super.key});
}

class MonthCloseScreen extends MonthClosingScreen {
  const MonthCloseScreen({super.key});
}

class MonthlyCloseScreen extends MonthClosingScreen {
  const MonthlyCloseScreen({super.key});
}

class MonthClosingSummaryScreen extends MonthClosingScreen {
  const MonthClosingSummaryScreen({super.key});
}

class MonthResultsScreen extends MonthClosingScreen {
  const MonthResultsScreen({super.key});
}

class MonthlyResultsScreen extends MonthClosingScreen {
  const MonthlyResultsScreen({super.key});
}

class MonthlyOverviewScreen extends MonthClosingScreen {
  const MonthlyOverviewScreen({super.key});
}

class MonthOverviewScreen extends MonthClosingScreen {
  const MonthOverviewScreen({super.key});
}
