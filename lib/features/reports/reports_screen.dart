import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/backup_service.dart';
import '../../data/models/transaction.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../transactions/transactions_screen.dart';
import 'month_closing_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final focusStore = context.watch<FocusStore>();
    final colors = context.colors;
    final now = _month;
    final prevMonth = DateTime(now.year, now.month - 1);

    final monthly = store.monthlyTotals(6, endMonth: _month);
    double maxVal = 1;
    for (final e in monthly) {
      if (e.value.income > maxVal) maxVal = e.value.income.toDouble();
      if (e.value.expense > maxVal) maxVal = e.value.expense.toDouble();
    }

    final cats = store.expenseByCategory(now);
    final totalExpense = cats.values.fold<int>(0, (s, v) => s + v);
    final previousExpenseByCategory = store.expenseByCategory(prevMonth);
    String? topGrowingCategoryName;
    int topGrowthAmount = 0;
    for (final entry in cats.entries) {
      final previous = previousExpenseByCategory[entry.key] ?? 0;
      final delta = entry.value - previous;
      if (delta > topGrowthAmount) {
        topGrowthAmount = delta;
        topGrowingCategoryName =
            store.categoryById(entry.key)?.name ??
            '\u041a\u0430\u0442\u0435\u0433\u043e\u0440\u0438\u044f';
      }
    }
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final plan = store.planSummary(monthKey);
    final hasPlan =
        plan.plannedIncome > 0 ||
        plan.mandatoryPlanned > 0 ||
        plan.categoryPlanned > 0 ||
        plan.savingsPlanned > 0 ||
        plan.reservePlanned > 0;
    final plannedPayments = store.recurringPayments
        .where(
          (p) =>
              p.isActive &&
              p.nextDueDate.year == now.year &&
              p.nextDueDate.month == now.month,
        )
        .toList();

    // 30-day cashflow from active recurring payments (rolling window).
    final nowReal = DateTime.now();
    final horizon30 = nowReal.add(const Duration(days: 30));
    var expectedIncome30 = 0;
    var expectedExpense30 = 0;
    for (final p in store.recurringPayments) {
      if (!p.isActive) continue;
      if (p.nextDueDate.isAfter(horizon30)) continue;
      if (p.type == TransactionType.income) {
        expectedIncome30 += p.amountMinor;
      } else {
        expectedExpense30 += p.amountMinor;
      }
    }
    final net30 = expectedIncome30 - expectedExpense30;
    final plannedExpense = plannedPayments
        .where((p) => p.type == TransactionType.expense)
        .fold<int>(0, (s, p) => s + p.amountMinor);
    final plannedIncome = plannedPayments
        .where((p) => p.type == TransactionType.income)
        .fold<int>(0, (s, p) => s + p.amountMinor);
    final periodKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final monthlyBudgets = store.budgets
        .where((b) => b.period == 'month' && b.periodKey == periodKey)
        .toList();
    final planSummary30 = store.planSummary(periodKey);
    final showRemaining30 =
        monthlyBudgets.isNotEmpty || planSummary30.plannedIncome > 0;
    final topCats = cats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final budgetOverages = monthlyBudgets.where((budget) {
      final spent = budget.categoryId == null
          ? totalExpense
          : (cats[budget.categoryId] ?? 0);
      final limit = budget.limitAmountMinor;
      return limit > 0 && spent > limit;
    }).toList();
    final hasBudgetOverage = budgetOverages.isNotEmpty;
    final hasNegativeNet30 = net30 < 0;
    final hasBudgetRisk = hasBudgetOverage || hasNegativeNet30;
    final safeReserve7 = (net30 * 7 / 30).round();
    final totalBudgetOverage = budgetOverages.fold<int>(0, (sum, budget) {
      final spent = budget.categoryId == null
          ? totalExpense
          : (cats[budget.categoryId] ?? 0);
      return sum + (spent - budget.limitAmountMinor);
    });

    final incomeDelta =
        store.incomeForMonth(now) - store.incomeForMonth(prevMonth);
    final expenseDelta =
        store.expensesForMonth(now) - store.expensesForMonth(prevMonth);
    final children = <Widget>[
      AppCard(
        onTap: () => Navigator.of(
          context,
        ).push(CupertinoPageRoute(builder: (_) => const MonthClosingScreen())),
        child: Row(
          children: [
            Icon(CupertinoIcons.calendar_badge_minus, color: colors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Итоги месяца',
                    style: TextStyle(
                      color: colors.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Закрытие месяца и рекомендации',
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: colors.tertiaryLabel,
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (hasBudgetRisk)
        AppCard(
          color: colors.tint(colors.red, 0.08),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                color: colors.red,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Риски бюджета',
                      style: TextStyle(
                        color: colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      hasNegativeNet30
                          ? 'Прогноз на 30 дней: ${formatMoney(net30)}'
                          : 'Превышение бюджета: ${formatMoney(totalBudgetOverage)}',
                      style: TextStyle(
                        color: colors.secondaryLabel,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      if (hasBudgetRisk) const SizedBox(height: 8),
      StatTile(
        label: 'Безопасный запас на 7 дней',
        value: formatMoney(safeReserve7),
        icon: CupertinoIcons.shield_fill,
        tint: hasBudgetRisk
            ? colors.red
            : (safeReserve7 < 0
                  ? colors.red
                  : (safeReserve7 == 0 ? colors.orange : colors.green)),
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Баланс за месяц',
        value: formatMoney(
          store.incomeForMonth(now) - store.expensesForMonth(now),
        ),
        icon: CupertinoIcons.chart_pie,
        tint: colors.accent,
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
        label: '\u0414\u043e\u0445\u043e\u0434\u044b \u043a \u043f\u0440\u043e\u0448\u043b\u043e\u043c\u0443 \u043c\u0435\u0441\u044f\u0446\u0443',
        value: '${incomeDelta >= 0 ? '+' : ''}${formatMoney(incomeDelta)}',
        icon: incomeDelta >= 0
            ? CupertinoIcons.arrow_up_right
            : CupertinoIcons.arrow_down_right,
        tint: incomeDelta >= 0 ? colors.green : colors.red,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: '\u0420\u0430\u0441\u0445\u043e\u0434\u044b \u043a \u043f\u0440\u043e\u0448\u043b\u043e\u043c\u0443 \u043c\u0435\u0441\u044f\u0446\u0443',
        value: '${expenseDelta >= 0 ? '+' : ''}${formatMoney(expenseDelta)}',
        icon: expenseDelta >= 0
            ? CupertinoIcons.arrow_up_right
            : CupertinoIcons.arrow_down_right,
        tint: expenseDelta >= 0 ? colors.red : colors.green,
      ),
      const SizedBox(height: 16),
      const SizedBox(height: 16),
      SectionLabel('Доходы и расходы по месяцам'),
      AppCard(
        child: SizedBox(
          height: 180,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: monthly.map((e) {
              final incH = maxVal == 0 ? 0.0 : e.value.income / maxVal;
              final expH = maxVal == 0 ? 0.0 : e.value.expense / maxVal;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Container(
                                height: 150 * incH,
                                decoration: BoxDecoration(
                                  color: colors.green,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Container(
                                height: 150 * expH,
                                decoration: BoxDecoration(
                                  color: colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatMonthShort(e.key.month),
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
      if (hasPlan) ...[
        const SizedBox(height: 16),
        SectionLabel('\u041f\u043b\u0430\u043d vs \u0444\u0430\u043a\u0442'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatTile(
                label: '\u041f\u043b\u0430\u043d\u043e\u0432\u044b\u0439 \u0434\u043e\u0445\u043e\u0434',
                value: formatMoney(plan.plannedIncome),
                icon: CupertinoIcons.plus_circle,
                tint: colors.green,
              ),
              const SizedBox(height: 8),
              StatTile(
                label: '\u041f\u043b\u0430\u043d\u043e\u0432\u044b\u0435 \u0440\u0430\u0441\u0445\u043e\u0434\u044b',
                value: formatMoney(
                  plan.mandatoryPlanned +
                      plan.categoryPlanned +
                      plan.savingsPlanned +
                      plan.reservePlanned,
                ),
                icon: CupertinoIcons.minus_circle,
                tint: colors.red,
              ),
              const SizedBox(height: 8),
              StatTile(
                label: '\u0421\u0432\u043e\u0431\u043e\u0434\u043d\u043e \u043a \u0442\u0440\u0430\u0442\u0430\u043c',
                value: formatMoney(plan.freeToSpend),
                icon: CupertinoIcons.checkmark_seal,
                tint: plan.freeToSpend >= 0 ? colors.accent : colors.red,
              ),
              if (plan.overspent > 0) ...[
                const SizedBox(height: 8),
                StatTile(
                  label: '\u041f\u0435\u0440\u0435\u0440\u0430\u0441\u0445\u043e\u0434',
                  value: formatMoney(plan.overspent),
                  icon: CupertinoIcons.exclamationmark_triangle,
                  tint: colors.red,
                ),
              ],
            ],
          ),
        ),
      ],
      if (topGrowingCategoryName != null) ...[
        const SizedBox(height: 8),
        StatTile(
          label:
              '\u0420\u043e\u0441\u0442 \u0440\u0430\u0441\u0445\u043e\u0434\u043e\u0432: $topGrowingCategoryName',
          value: '+${formatMoney(topGrowthAmount)}',
          icon: CupertinoIcons.graph_square,
          tint: colors.red,
        ),
      ],
      if (totalExpense > 0) ...[
        const SizedBox(height: 16),
        SectionLabel('Расходы по категориям'),
        AppCard(
          child: SizedBox(
            height: 160,
            child: LayoutBuilder(
              builder: (context, constraints) => CustomPaint(
                size: Size(constraints.maxWidth, 160),
                painter: _PiePainter(
                  slices: topCats.map((e) {
                    final cat = store.categoryById(e.key);
                    return _Slice(
                      value: e.value.toDouble(),
                      color: Color(cat?.color ?? 0xFF8E8E93),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...topCats.map((e) {
          final cat = store.categoryById(e.key);
          final pct = totalExpense == 0 ? 0.0 : e.value / totalExpense;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) =>
                      TransactionsScreen(initialCategoryFilter: e.key),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cat?.name ?? 'Без категории',
                        style: TextStyle(color: colors.label),
                      ),
                      Text(
                        '${formatMoney(e.value)} · ${(pct * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(
                    value: pct,
                    color: Color(cat?.color ?? 0xFF8E8E93),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
      if (monthlyBudgets.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('\u0411\u044e\u0434\u0436\u0435\u0442\u044b'),
        ...monthlyBudgets.map((budget) {
          final spent = budget.categoryId == null
              ? totalExpense
              : (cats[budget.categoryId] ?? 0);
          final limit = budget.limitAmountMinor;
          final ratio = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
          final cat = budget.categoryId == null
              ? null
              : store.categoryById(budget.categoryId!);
          final name = budget.categoryId == null
              ? '\u041e\u0431\u0449\u0438\u0439 \u0431\u044e\u0434\u0436\u0435\u0442'
              : (cat?.name ?? budget.categoryId!);
          final over = limit > 0 && spent > limit;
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
                          color: over ? colors.red : colors.secondaryLabel,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(
                    value: ratio,
                    color: over ? colors.red : colors.accent,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
      if (budgetOverages.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('Риски бюджета'),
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
          final over = spent - limit;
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
                      'Превышение: ${formatMoney(over)}',
                      style: TextStyle(color: colors.red, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],

      if (true) ...[
        const SizedBox(height: 16),
        SectionLabel(
          '\u041a\u0430\u043b\u0435\u043d\u0434\u0430\u0440\u044c \u043e\u0431\u044f\u0437\u0430\u0442\u0435\u043b\u044c\u0441\u0442\u0432',
        ),
        AppCard(
          child: Column(
            children: [
              ...store.recurringPayments
                  .where(
                    (p) =>
                        p.isActive &&
                        p.nextDueDate.year == now.year &&
                        p.nextDueDate.month == now.month,
                  )
                  .map(
                    (p) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.calendar,
                            size: 16,
                            color: colors.accent,
                          ),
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
              if (focusStore.tasks.any(
                (t) =>
                    !t.archived &&
                    t.deadlineAt != null &&
                    t.deadlineAt!.year == now.year &&
                    t.deadlineAt!.month == now.month,
              ))
                const SizedBox(height: 6),
              ...focusStore.tasks
                  .where(
                    (t) =>
                        !t.archived &&
                        t.deadlineAt != null &&
                        t.deadlineAt!.year == now.year &&
                        t.deadlineAt!.month == now.month,
                  )
                  .map(
                    (t) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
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
            ],
          ),
        ),
      ],
      if (plannedPayments.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel(
          '\u041e\u0436\u0438\u0434\u0430\u0435\u043c\u044b\u0435 \u043f\u043b\u0430\u0442\u0435\u0436\u0438',
        ),
        StatTile(
          label: '\u041e\u0436\u0438\u0434\u0430\u0435\u043c\u044b\u0435 \u0440\u0430\u0441\u0445\u043e\u0434\u044b',
          value: formatMoney(plannedExpense),
          icon: CupertinoIcons.minus_circle,
          tint: colors.red,
        ),
        const SizedBox(height: 8),
        StatTile(
          label: '\u041e\u0436\u0438\u0434\u0430\u0435\u043c\u044b\u0435 \u0434\u043e\u0445\u043e\u0434\u044b',
          value: formatMoney(plannedIncome),
          icon: CupertinoIcons.plus_circle,
          tint: colors.green,
        ),
      ],
      const SizedBox(height: 16),
      SectionLabel('Ближайшие 30 дней'),
      StatTile(
        label: 'Ожидаемые доходы',
        value: formatMoney(expectedIncome30),
        icon: CupertinoIcons.plus_circle,
        tint: colors.green,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Ожидаемые расходы',
        value: formatMoney(expectedExpense30),
        icon: CupertinoIcons.minus_circle,
        tint: colors.red,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Итог',
        value: formatMoney(net30),
        icon: CupertinoIcons.chart_bar_alt_fill,
        tint: net30 >= 0 ? colors.green : colors.red,
      ),
      if (showRemaining30) ...[
        const SizedBox(height: 8),
        StatTile(
          label: 'Остаток vs план',
          value: formatMoney(planSummary30.remainingToSpend),
          icon: CupertinoIcons.scope,
          tint: colors.accent,
        ),
      ],
      if (store.members.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('По участникам'),
        ...store.members.map((m) {
          final memExp = store.transactions
              .where(
                (t) =>
                    t.type == TransactionType.expense &&
                    t.date.year == now.year &&
                    t.date.month == now.month &&
                    t.memberId == m.id,
              )
              .fold<int>(0, (s, t) => s + t.amountMinor);
          final memInc = store.transactions
              .where(
                (t) =>
                    t.type == TransactionType.income &&
                    t.date.year == now.year &&
                    t.date.month == now.month &&
                    t.memberId == m.id,
              )
              .fold<int>(0, (s, t) => s + t.amountMinor);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Color(m.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(m.name)),
                  Text(
                    '-${formatMoney(memExp)}  +${formatMoney(memInc)}',
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
      const SizedBox(height: 16),
      SectionLabel('Фокус'),
      StatTile(
        label: 'Сегодня',
        value: '${focusStore.minutesForDay(DateTime.now())} мин',
        icon: CupertinoIcons.timer,
        tint: colors.accent,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Неделя',
        value:
            '${List.generate(7, (i) => focusStore.minutesForDay(DateTime.now().subtract(Duration(days: i)))).fold<int>(0, (s, v) => s + v)} мин',
        icon: CupertinoIcons.calendar,
        tint: colors.accent,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Серия',
        value: '${focusStore.streakDays()} дн.',
        icon: CupertinoIcons.flame,
        tint: colors.red,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Сессий сегодня',
        value: '${focusStore.sessionsForDay(DateTime.now())}',
        icon: CupertinoIcons.play_circle,
        tint: colors.green,
      ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Отчёты · ${_month.month}.${_month.year}'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_left),
          onPressed: () => _shift(-1),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.chevron_right),
              onPressed: () => _shift(1),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Text('Экспорт CSV'),
              onPressed: () async {
                final filtered = store.transactions
                    .where(
                      (t) =>
                          t.date.year == _month.year &&
                          t.date.month == _month.month,
                    )
                    .toList();
                try {
                  final ok = await BackupService.saveTransactionsCsv(
                    filtered,
                    accounts: store.accounts,
                    categories: store.categories,
                  );
                  if (ok && context.mounted) {
                    await showAppAlert(
                      context,
                      title: 'Сохранено',
                      message: 'CSV файл создан',
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    await showAppAlert(
                      context,
                      title: 'Ошибка',
                      message: e.toString(),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: children),
      ),
    );
  }
}

class _Slice {
  _Slice({required this.value, required this.color});
  final double value;
  final Color color;
}

class _PiePainter extends CustomPainter {
  _PiePainter({required this.slices});
  final List<_Slice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    if (total == 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 6;
    double start = -90 * (3.14159265 / 180);
    for (final s in slices) {
      final sweep = (s.value / total) * 2 * 3.14159265;
      final paint = Paint()..color = s.color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) => true;
}
