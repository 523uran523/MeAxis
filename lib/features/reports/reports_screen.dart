import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/backup_service.dart';
import '../../core/calculators/anomaly_detector.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/member.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../transactions/transactions_screen.dart';
import 'month_closing_screen.dart';
import 'yearly_overview_screen.dart';
import '../../l10n/app_localizations.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  String get _periodKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<void> _exportCsv(FinanceStore store) async {
    final filtered = store.transactions
        .where(
          (t) => t.date.year == _month.year && t.date.month == _month.month,
        )
        .toList();
    try {
      final ok = await BackupService.saveTransactionsCsv(
        filtered,
        accounts: store.accounts,
        categories: store.categories,
      );
      if (ok && mounted) {
        await showAppAlert(
          context,
          title: AppLocalizations.of(context)!.rpSaved,
          message: AppLocalizations.of(context)!.rpCsvCreated,
        );
      }
    } catch (error) {
      if (mounted) {
        await showAppAlert(context, title: AppLocalizations.of(context)!.rpError, message: error.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final focusStore = context.watch<FocusStore>();
    final colors = context.colors;
    final now = _month;
    final prevMonth = DateTime(now.year, now.month - 1);

    final monthly = store.monthlyTotals(6, endMonth: _month);
    var maxVal = 1.0;
    for (final entry in monthly) {
      if (entry.value.income > maxVal) maxVal = entry.value.income.toDouble();
      if (entry.value.expense > maxVal) maxVal = entry.value.expense.toDouble();
    }

    final cats = store.expenseByCategory(now);
    final totalExpense = cats.values.fold<int>(0, (sum, value) => sum + value);
    final previousCats = store.expenseByCategory(prevMonth);
    String? growingCategory;
    var topGrowth = 0;
    for (final entry in cats.entries) {
      final delta = entry.value - (previousCats[entry.key] ?? 0);
      if (delta > topGrowth) {
        topGrowth = delta;
        growingCategory = store.categoryById(entry.key)?.name ?? AppLocalizations.of(context)!.rpCategory;
      }
    }

    final anomalies = AnomalyCalculator.detectForMonth(
      transactions: store.transactions,
      month: now,
      categoryName: (id) => store.categoryById(id)?.name ?? AppLocalizations.of(context)!.rpNoCategory,
    );

    final plan = store.planSummary(_periodKey);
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

    final horizon = DateTime.now().add(const Duration(days: 30));
    var expectedIncome30 = 0;
    var expectedExpense30 = 0;
    for (final payment in store.recurringPayments) {
      if (!payment.isActive || payment.nextDueDate.isAfter(horizon)) continue;
      if (payment.type == TransactionType.income) {
        expectedIncome30 += payment.amountMinor;
      } else {
        expectedExpense30 += payment.amountMinor;
      }
    }
    final net30 = expectedIncome30 - expectedExpense30;
    final plannedExpense = plannedPayments
        .where((p) => p.type == TransactionType.expense)
        .fold<int>(0, (sum, p) => sum + p.amountMinor);
    final plannedIncome = plannedPayments
        .where((p) => p.type == TransactionType.income)
        .fold<int>(0, (sum, p) => sum + p.amountMinor);

    final monthlyBudgets = store.budgets
        .where((b) => b.period == 'month' && b.periodKey == _periodKey)
        .toList();
    final planSummary30 = store.planSummary(_periodKey);
    final showRemaining30 =
        monthlyBudgets.isNotEmpty || planSummary30.plannedIncome > 0;

    final topCats = cats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    int spentFor(String? categoryId) =>
        categoryId == null ? totalExpense : (cats[categoryId] ?? 0);

    final budgetOverages = monthlyBudgets
        .where(
          (budget) =>
              budget.limitAmountMinor > 0 &&
              spentFor(budget.categoryId) > budget.limitAmountMinor,
        )
        .toList();
    final totalOverage = budgetOverages.fold<int>(
      0,
      (sum, budget) =>
          sum + spentFor(budget.categoryId) - budget.limitAmountMinor,
    );
    final hasNegativeNet30 = net30 < 0;
    final hasBudgetRisk = budgetOverages.isNotEmpty || hasNegativeNet30;
    final safeReserve7 = (net30 * 7 / 30).round();

    final income = store.incomeForMonth(now);
    final expense = store.expensesForMonth(now);
    final incomeDelta = income - store.incomeForMonth(prevMonth);
    final expenseDelta = expense - store.expensesForMonth(prevMonth);

    final obligations = <Widget>[
      for (final payment in plannedPayments)
        AppListTile(
          title: payment.title,
          subtitle: DateFormat('d MMM', 'ru').format(payment.nextDueDate),
          icon: CupertinoIcons.calendar,
          iconColor: payment.type == TransactionType.income
              ? colors.green
              : colors.red,
          info: formatMoney(payment.amountMinor),
          showChevron: false,
        ),
      for (final task in focusStore.tasks.where(
        (t) =>
            !t.archived &&
            t.deadlineAt != null &&
            t.deadlineAt!.year == now.year &&
            t.deadlineAt!.month == now.month,
      ))
        AppListTile(
          title: task.title,
          subtitle: AppLocalizations.of(context)!.rpTask,
          icon: CupertinoIcons.checkmark_square,
          iconColor: colors.secondaryLabel,
          info: DateFormat('d MMM', 'ru').format(task.deadlineAt!),
          showChevron: false,
        ),
    ];

    final weekMinutes = List.generate(
      7,
      (i) =>
          focusStore.minutesForDay(DateTime.now().subtract(Duration(days: i))),
    ).fold<int>(0, (sum, value) => sum + value);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.rpTitle),
        backgroundColor: colors.bar,
        border: null,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _exportCsv(store),
          child: const Icon(CupertinoIcons.square_arrow_up, size: 20),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                _MonthSwitcher(
                  month: now,
                  onPrevious: () => _shift(-1),
                  onNext: () => _shift(1),
                ),
                AppCard(
                  child: AppStatRow(
                    items: [
                      AppStat(
                        label: AppLocalizations.of(context)!.rpIncome,
                        value: formatMoney(income),
                        color: colors.green,
                      ),
                      AppStat(
                        label: AppLocalizations.of(context)!.rpExpenses,
                        value: formatMoney(expense),
                        color: colors.red,
                      ),
                      AppStat(
                        label: AppLocalizations.of(context)!.rpBalance,
                        value: formatMoney(income - expense),
                        color: income - expense >= 0
                            ? colors.label
                            : colors.red,
                      ),
                    ],
                  ),
                ),
                if (hasBudgetRisk) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    color: colors.tint(colors.red, 0.08),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          size: 18,
                          color: colors.red,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.rpBudgetRisks,
                                style: TextStyle(
                                  fontSize: AppText.subhead,
                                  fontWeight: FontWeight.w600,
                                  color: colors.red,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                hasNegativeNet30
                                    ? AppLocalizations.of(context)!.rpForecast30(formatMoney(net30))
                                    : AppLocalizations.of(context)!.rpBudgetOverspend(formatMoney(totalOverage)),
                                style: TextStyle(
                                  fontSize: AppText.caption,
                                  color: colors.secondaryLabel,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                AppSection(
                  title: AppLocalizations.of(context)!.rpIndicators,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpSafeReserve,
                      subtitle: AppLocalizations.of(context)!.rpSafeReserveDesc,
                      icon: CupertinoIcons.shield_fill,
                      iconColor: safeReserve7 > 0
                          ? colors.green
                          : (safeReserve7 == 0 ? colors.orange : colors.red),
                      info: formatMoney(safeReserve7),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpIncomeVsLast,
                      icon: incomeDelta >= 0
                          ? CupertinoIcons.arrow_up_right
                          : CupertinoIcons.arrow_down_right,
                      iconColor: incomeDelta >= 0 ? colors.green : colors.red,
                      info:
                          '${incomeDelta >= 0 ? '+' : ''}'
                          '${formatMoney(incomeDelta)}',
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpExpensesVsLast,
                      icon: expenseDelta >= 0
                          ? CupertinoIcons.arrow_up_right
                          : CupertinoIcons.arrow_down_right,
                      iconColor: expenseDelta >= 0 ? colors.red : colors.green,
                      info:
                          '${expenseDelta >= 0 ? '+' : ''}'
                          '${formatMoney(expenseDelta)}',
                      showChevron: false,
                    ),
                    if (growingCategory != null)
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpExpenseGrowth,
                        subtitle: growingCategory,
                        icon: CupertinoIcons.graph_square,
                        iconColor: colors.red,
                        info: '+${formatMoney(topGrowth)}',
                        showChevron: false,
                      ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.rpIncomeExpByMonth,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: SizedBox(
                        height: 168,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final entry in monthly)
                              Expanded(
                                child: _MonthBar(
                                  label: formatMonthShort(entry.key.month),
                                  income: entry.value.income / maxVal,
                                  expense: entry.value.expense / maxVal,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (hasPlan)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpPlanVsActual,
                    trailing: Pill(
                      plan.freeToSpend >= 0 ? AppLocalizations.of(context)!.rpPlanStatus : AppLocalizations.of(context)!.rpOverspend,
                      color: plan.freeToSpend >= 0 ? colors.green : colors.red,
                    ),
                    children: [
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpPlannedIncome,
                        icon: CupertinoIcons.plus_circle,
                        iconColor: colors.green,
                        info: formatMoney(plan.plannedIncome),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpPlannedExpenses,
                        icon: CupertinoIcons.minus_circle,
                        iconColor: colors.red,
                        info: formatMoney(
                          plan.mandatoryPlanned +
                              plan.categoryPlanned +
                              plan.savingsPlanned +
                              plan.reservePlanned,
                        ),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpActualExpenses,
                        icon: CupertinoIcons.arrow_down_circle,
                        iconColor: colors.secondaryLabel,
                        info: formatMoney(plan.factOutflow),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpFreeToSpend,
                        icon: CupertinoIcons.checkmark_seal,
                        iconColor: plan.freeToSpend >= 0
                            ? colors.accent
                            : colors.red,
                        info: formatMoney(plan.freeToSpend),
                        showChevron: false,
                      ),
                      if (plan.overspent > 0)
                        AppListTile(
                          title: AppLocalizations.of(context)!.rpOverspendTitle,
                          icon: CupertinoIcons.exclamationmark_triangle,
                          iconColor: colors.red,
                          info: formatMoney(plan.overspent),
                          showChevron: false,
                        ),
                    ],
                  ),
                if (totalExpense > 0)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpExpensesByCat,
                    trailing: Pill(
                      formatMoney(totalExpense),
                      color: colors.red,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: SizedBox(
                          height: 152,
                          child: LayoutBuilder(
                            builder: (context, constraints) => CustomPaint(
                              size: Size(constraints.maxWidth, 152),
                              painter: _PiePainter(
                                slices: [
                                  for (final entry in topCats)
                                    _Slice(
                                      value: entry.value.toDouble(),
                                      color: Color(
                                        store.categoryById(entry.key)?.color ??
                                            0xFF8E8E93,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final entry in topCats)
                        _CategoryRow(
                          name:
                              store.categoryById(entry.key)?.name ??
                              AppLocalizations.of(context)!.rpNoCategory,
                          color: Color(
                            store.categoryById(entry.key)?.color ?? 0xFF8E8E93,
                          ),
                          amount: entry.value,
                          ratio: totalExpense == 0
                              ? 0
                              : entry.value / totalExpense,
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute<void>(
                              builder: (_) => TransactionsScreen(
                                initialCategoryFilter: entry.key,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                if (monthlyBudgets.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpBudgets,
                    children: [
                      for (final budget in monthlyBudgets)
                        _BudgetRow(
                          name: budget.categoryId == null
                              ? AppLocalizations.of(context)!.rpTotalBudget
                              : (store.categoryById(budget.categoryId!)?.name ??
                                    budget.categoryId!),
                          spent: spentFor(budget.categoryId),
                          limit: budget.limitAmountMinor,
                        ),
                    ],
                  ),
                if (obligations.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpCommitmentsCal,
                    children: obligations,
                  ),
                if (plannedPayments.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpExpectedPayments,
                    footer: AppLocalizations.of(context)!.rpExpectedPaymentsDesc,
                    children: [
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpExpectedExpenses,
                        icon: CupertinoIcons.minus_circle,
                        iconColor: colors.red,
                        info: formatMoney(plannedExpense),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpExpectedIncome,
                        icon: CupertinoIcons.plus_circle,
                        iconColor: colors.green,
                        info: formatMoney(plannedIncome),
                        showChevron: false,
                      ),
                    ],
                  ),
                AppSection(
                  title: AppLocalizations.of(context)!.rpNext30Days,
                  footer: AppLocalizations.of(context)!.rpNext30DaysDesc,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpExpectedIncome,
                      icon: CupertinoIcons.plus_circle,
                      iconColor: colors.green,
                      info: formatMoney(expectedIncome30),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpExpectedExpenses,
                      icon: CupertinoIcons.minus_circle,
                      iconColor: colors.red,
                      info: formatMoney(expectedExpense30),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpTotal,
                      icon: CupertinoIcons.chart_bar_alt_fill,
                      iconColor: net30 >= 0 ? colors.green : colors.red,
                      info: formatMoney(net30),
                      showChevron: false,
                    ),
                    if (showRemaining30)
                      AppListTile(
                        title: AppLocalizations.of(context)!.rpPlanRemainder,
                        icon: CupertinoIcons.scope,
                        iconColor: colors.accent,
                        info: formatMoney(planSummary30.remainingToSpend),
                        showChevron: false,
                      ),
                  ],
                ),
                if (store.members.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpByMembers,
                    footer: store.isFamilyMode
                        ? AppLocalizations.of(context)!.rpMonthAndWeek
                        : null,
                    children: [
                      for (final member in store.members)
                        _MemberReportTile(
                          member: member,
                          store: store,
                          month: now,
                        ),
                    ],
                  ),
                if (anomalies.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.rpAnomalies,
                    footer:
                        AppLocalizations.of(context)!.rpAnomaliesDesc,
                    children: [
                      for (final anomaly in anomalies)
                        AppListTile(
                          title: anomaly.categoryName,
                          subtitle: AppLocalizations.of(context)!.rpUsuallyMonthly(
                            formatMoney(anomaly.averageMinor),
                          ),
                          icon: CupertinoIcons.exclamationmark_triangle,
                          iconColor: colors.orange,
                          info:
                              '${formatMoney(anomaly.spentMinor)} '
                              '(×${anomaly.ratio.toStringAsFixed(1)})',
                          showChevron: false,
                        ),
                    ],
                  ),
                AppSection(
                  title: AppLocalizations.of(context)!.rpFocus,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpToday,
                      icon: CupertinoIcons.timer,
                      info: AppLocalizations.of(context)!.rpMinutes(
                        focusStore.minutesForDay(DateTime.now()),
                      ),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpThisWeek,
                      icon: CupertinoIcons.calendar,
                      info: AppLocalizations.of(context)!.rpMinutes(
                        weekMinutes,
                      ),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpStreak,
                      icon: CupertinoIcons.flame,
                      iconColor: colors.orange,
                      info: AppLocalizations.of(context)!.rpDays(
                        focusStore.streakDays(),
                      ),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpSessionsToday,
                      icon: CupertinoIcons.play_circle,
                      iconColor: colors.green,
                      info: '${focusStore.sessionsForDay(DateTime.now())}',
                      showChevron: false,
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.rpMonthlySummary,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpMonthClosing,
                      subtitle: AppLocalizations.of(context)!.rpMonthClosingDesc,
                      icon: CupertinoIcons.calendar_badge_minus,
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const MonthClosingScreen(),
                        ),
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpYearlyOverview,
                      subtitle: AppLocalizations.of(context)!.rpYearlyOverviewDesc(now.year),
                      icon: CupertinoIcons.calendar,
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const YearlyOverviewScreen(),
                        ),
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.rpExportCsv,
                      subtitle: AppLocalizations.of(context)!.rpExportCsvDesc(formatMonthShort(now.month)),
                      icon: CupertinoIcons.square_arrow_up,
                      onTap: () => _exportCsv(store),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

class _MemberReportTile extends StatelessWidget {
  const _MemberReportTile({
    required this.member,
    required this.store,
    required this.month,
  });

  final Member member;
  final FinanceStore store;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1);
    final weekStart = now.subtract(const Duration(days: 7));

    // За месяц
    final monthTx = store.transactions.where((t) {
      if (t.memberId != member.id) return false;
      return !t.date.isBefore(monthStart) && t.date.isBefore(monthEnd);
    });
    final spent = monthTx.where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amountMinor);
    final earned = monthTx.where((t) => t.type == TransactionType.income)
        .fold<int>(0, (s, t) => s + t.amountMinor);

    // За неделю
    final weekTx = store.transactions.where((t) {
      if (t.memberId != member.id) return false;
      return !t.date.isBefore(weekStart) && t.date.isBefore(now);
    });
    final weekSpent = weekTx.where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amountMinor);

    return AppListTile(
      title: member.name,
      leading: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Color(member.color),
          shape: BoxShape.circle,
        ),
      ),
      subtitle: store.isFamilyMode
          ? AppLocalizations.of(context)!.rpWeekSpent(formatMoney(weekSpent), formatMoney(spent))
          : '−${formatMoney(spent)} · +${formatMoney(earned)}',
      showChevron: false,
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = DateFormat('LLLL yyyy', 'ru').format(month);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onPrevious,
            child: Icon(
              CupertinoIcons.chevron_left,
              size: 18,
              color: colors.accent,
            ),
          ),
          Expanded(
            child: Text(
              '${label[0].toUpperCase()}${label.substring(1)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppText.headline,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: colors.label,
              ),
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onNext,
            child: Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final double income;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  height: (132 * income).clamp(2, 132),
                  decoration: BoxDecoration(
                    color: income <= 0 ? colors.cardElevated : colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Container(
                  height: (132 * expense).clamp(2, 132),
                  decoration: BoxDecoration(
                    color: expense <= 0 ? colors.cardElevated : colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: colors.secondaryLabel),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.color,
    required this.amount,
    required this.ratio,
    required this.onTap,
  });

  final String name;
  final Color color;
  final int amount;
  final double ratio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$name, ${formatMoney(amount)}',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.subhead,
                        color: colors.label,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${formatMoney(amount)} · '
                    '${(ratio * 100).round()}%',
                    style: TextStyle(
                      fontSize: AppText.caption,
                      fontWeight: FontWeight.w600,
                      color: colors.secondaryLabel,
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 12,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ProgressBar(value: ratio, height: 4, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.name,
    required this.spent,
    required this.limit,
  });

  final String name;
  final int spent;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final over = limit > 0 && spent > limit;
    final ratio = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${formatMoney(spent)} / ${formatMoney(limit)}',
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: over ? colors.red : colors.secondaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ProgressBar(
            value: ratio,
            height: 4,
            color: over ? colors.red : colors.accent,
          ),
          if (over) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppLocalizations.of(context)!.rpOverspendAmount(formatMoney(spent - limit)),
              style: TextStyle(fontSize: AppText.caption, color: colors.red),
            ),
          ],
        ],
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
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);
    if (total == 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 6;
    var start = -90 * (3.14159265 / 180);
    for (final slice in slices) {
      final sweep = (slice.value / total) * 2 * 3.14159265;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        Paint()..color = slice.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) => true;
}
