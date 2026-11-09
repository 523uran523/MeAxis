import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../l10n/app_localizations.dart';

class MonthClosingScreen extends StatefulWidget {
  const MonthClosingScreen({super.key});

  @override
  State<MonthClosingScreen> createState() => _MonthClosingScreenState();
}

class _MonthClosingScreenState extends State<MonthClosingScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _busy = false;

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  String get _periodKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<void> _rollover(FinanceStore store, int count) async {
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mcRolloverQ,
      message:
          'В следующий месяц уйдёт $count '
          '${pluralRu(count, ['бюджет', 'бюджета', 'бюджетов'])} '
          'с увеличенным лимитом.',
      confirmLabel: AppLocalizations.of(context)!.mcRollover,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final moved = await store.rolloverBudgetsFrom(_periodKey);
    await store.load();
    if (!mounted) return;
    setState(() => _busy = false);
    await showAppAlert(
      context,
      title: AppLocalizations.of(context)!.mcRolloverDone,
      message: moved > 0
          ? AppLocalizations.of(context)!.mcRolloverAdded(formatMoney(moved))
          : AppLocalizations.of(context)!.mcRolloverNone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final focusStore = context.watch<FocusStore>();
    final colors = context.colors;
    final now = _month;
    final rolloverCandidates = store.rolloverCandidates(_periodKey);
    final rolloverTotal = rolloverCandidates.fold<int>(
      0,
      (sum, entry) => sum + entry.remainingMinor,
    );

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

    final cats = store.expenseByCategory(now);
    final totalExpense = cats.values.fold<int>(0, (sum, value) => sum + value);
    final monthlyBudgets = store.budgets
        .where((b) => b.period == 'month' && b.periodKey == _periodKey)
        .toList();

    int spentFor(String? categoryId) =>
        categoryId == null ? totalExpense : (cats[categoryId] ?? 0);

    final budgetOverages = monthlyBudgets
        .where(
          (budget) =>
              budget.limitAmountMinor > 0 &&
              spentFor(budget.categoryId) > budget.limitAmountMinor,
        )
        .toList();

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
            final byPriority = b.priority.index.compareTo(a.priority.index);
            if (byPriority != 0) return byPriority;
            return a.deadlineAt!.compareTo(b.deadlineAt!);
          });

    final plan = store.planSummary(_periodKey);
    final hasPlan =
        plan.plannedIncome > 0 ||
        plan.mandatoryPlanned > 0 ||
        plan.categoryPlanned > 0 ||
        plan.savingsPlanned > 0 ||
        plan.reservePlanned > 0;

    final prevMonth = DateTime(now.year, now.month - 1);
    final income = store.incomeForMonth(now);
    final expense = store.expensesForMonth(now);
    final prevIncome = store.incomeForMonth(prevMonth);
    final prevExpense = store.expensesForMonth(prevMonth);
    final incomeDelta = income - prevIncome;
    final expenseDelta = expense - prevExpense;

    final recommendations = <String>[];
    if (unpaidRecurring.isNotEmpty) {
      final sum = unpaidRecurring.fold<int>(0, (s, p) => s + p.amountMinor);
      recommendations.add(
        'Осталось неоплаченных регулярных платежей: '
        '${unpaidRecurring.length} на ${formatMoney(sum)}.',
      );
    }
    if (budgetOverages.isNotEmpty) {
      final names = budgetOverages
          .map((b) {
            if (b.categoryId == null) return AppLocalizations.of(context)!.mcTotalBudget;
            return store.categoryById(b.categoryId!)?.name ?? b.categoryId!;
          })
          .join(', ');
      recommendations.add(
        'Превышен бюджет в категориях: $names. '
        'Сократите траты до конца месяца.',
      );
    }
    if (highPriorityTasks.isNotEmpty) {
      recommendations.add(
        'Не закрыто приоритетных задач: ${highPriorityTasks.length}. '
        'Сфокусируйтесь на них до окончания месяца.',
      );
    }
    if (income - expense < 0) {
      recommendations.add(
        AppLocalizations.of(context)!.mcIncomeBelowExpenses,
      );
    }
    if (expenseDelta > 0 && prevExpense > 0) {
      recommendations.add(
        'Расходы выросли относительно прошлого месяца на '
        '${formatMoney(expenseDelta)}.',
      );
    }
    if (recommendations.isEmpty) {
      recommendations.add(
        'Месяц закрыт без критических отклонений. '
        'Можно переносить план на следующий месяц.',
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.mcTitle),
        backgroundColor: colors.bar,
        border: null,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.mcClosingSummary,
                        style: TextStyle(
                          fontSize: AppText.headline,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: colors.label,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Неоплаченные платежи, перерасходы, задачи '
                        'и бюджет vs факт.',
                        style: TextStyle(
                          fontSize: AppText.caption,
                          height: 1.3,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.mcMoney,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.mcIncome,
                      icon: CupertinoIcons.plus_circle,
                      iconColor: colors.green,
                      info: formatMoney(income),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.mcExpenses,
                      icon: CupertinoIcons.minus_circle,
                      iconColor: colors.red,
                      info: formatMoney(expense),
                      showChevron: false,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.mcBalance,
                      icon: CupertinoIcons.chart_pie,
                      iconColor: income - expense >= 0
                          ? colors.accent
                          : colors.red,
                      info: formatMoney(income - expense),
                      showChevron: false,
                    ),
                    if (incomeDelta != 0 || prevIncome > 0)
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcIncomeVsLast,
                        icon: incomeDelta >= 0
                            ? CupertinoIcons.arrow_up_right
                            : CupertinoIcons.arrow_down_right,
                        iconColor: incomeDelta >= 0 ? colors.green : colors.red,
                        info:
                            '${incomeDelta >= 0 ? '+' : ''}'
                            '${formatMoney(incomeDelta)}',
                        showChevron: false,
                      ),
                    if (expenseDelta != 0 || prevExpense > 0)
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcExpensesVsLast,
                        icon: expenseDelta >= 0
                            ? CupertinoIcons.arrow_up_right
                            : CupertinoIcons.arrow_down_right,
                        iconColor: expenseDelta >= 0
                            ? colors.red
                            : colors.green,
                        info:
                            '${expenseDelta >= 0 ? '+' : ''}'
                            '${formatMoney(expenseDelta)}',
                        showChevron: false,
                      ),
                  ],
                ),
                if (hasPlan)
                  AppSection(
                    title: AppLocalizations.of(context)!.mcBudgetVsActual,
                    children: [
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcPlanIncome,
                        icon: CupertinoIcons.plus_circle,
                        iconColor: colors.green,
                        info: formatMoney(plan.plannedIncome),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcPlanExpenses,
                        icon: CupertinoIcons.minus_circle,
                        iconColor: colors.red,
                        info: formatMoney(plan.plannedOutflow),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcActualExpenses,
                        icon: CupertinoIcons.arrow_down_circle,
                        iconColor: colors.secondaryLabel,
                        info: formatMoney(plan.factOutflow),
                        showChevron: false,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.mcFreeToSpend,
                        icon: CupertinoIcons.checkmark_seal,
                        iconColor: plan.freeToSpend >= 0
                            ? colors.accent
                            : colors.red,
                        info: formatMoney(plan.freeToSpend),
                        showChevron: false,
                      ),
                      if (plan.overspent > 0)
                        AppListTile(
                          title: AppLocalizations.of(context)!.mcOverspend,
                          icon: CupertinoIcons.exclamationmark_triangle,
                          iconColor: colors.red,
                          info: formatMoney(plan.overspent),
                          showChevron: false,
                        ),
                    ],
                  ),
                if (unpaidRecurring.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.mcUnpaidPayments,
                    children: [
                      for (final payment in unpaidRecurring)
                        AppListTile(
                          title: payment.title,
                          subtitle: DateFormat(
                            'd MMM',
                            'ru',
                          ).format(payment.nextDueDate),
                          icon: CupertinoIcons.calendar,
                          iconColor: payment.type == TransactionType.expense
                              ? colors.red
                              : colors.green,
                          info: formatMoney(payment.amountMinor),
                          showChevron: false,
                        ),
                    ],
                  ),
                if (budgetOverages.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.mcBudgetOverspend,
                    children: [
                      for (final budget in budgetOverages)
                        _OverageRow(
                          name: budget.categoryId == null
                              ? AppLocalizations.of(context)!.mcTotalBudget2
                              : (store.categoryById(budget.categoryId!)?.name ??
                                    budget.categoryId!),
                          spent: spentFor(budget.categoryId),
                          limit: budget.limitAmountMinor,
                        ),
                    ],
                  ),
                if (highPriorityTasks.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.mcUnclosedTasks(highPriorityTasks.length),
                    children: [
                      for (final task in highPriorityTasks)
                        AppListTile(
                          title: task.title,
                          subtitle: task.priority == TaskPriority.urgent
                              ? AppLocalizations.of(context)!.mcUrgent
                              : AppLocalizations.of(context)!.mcHighPriority,
                          icon: CupertinoIcons.checkmark_square,
                          iconColor: colors.orange,
                          info: DateFormat(
                            'd MMM',
                            'ru',
                          ).format(task.deadlineAt!),
                          showChevron: false,
                        ),
                    ],
                  ),
                AppSection(
                  title: AppLocalizations.of(context)!.mcRecommendations,
                  children: [
                    for (final recommendation in recommendations)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              CupertinoIcons.sparkles,
                              size: 14,
                              color: colors.accent,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                recommendation,
                                style: TextStyle(
                                  fontSize: AppText.subhead,
                                  height: 1.35,
                                  color: colors.label,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.mcRolloverTitle,
                  footer:
                      'Бюджеты с включённым переносом получают новый лимит в '
                      'следующем месяце: обычный плюс неиспользованный остаток. '
                      'Повторный перенос за тот же месяц ничего не задублирует.',
                  children: [
                    if (rolloverCandidates.isEmpty)
                       AppListTile(
                        title: AppLocalizations.of(context)!.mcNothingToRollover,
                        subtitle: AppLocalizations.of(context)!.mcNothingToRolloverDesc,
                        icon: CupertinoIcons.arrow_right_arrow_left,
                        iconColor: CupertinoColors.systemGrey,
                        showChevron: false,
                      )
                    else ...[
                      for (final entry in rolloverCandidates)
                        AppListTile(
                          title: entry.budget.categoryId == null
                              ? AppLocalizations.of(context)!.mcTotalBudget2
                              : (store.categoryById(
                                        entry.budget.categoryId!,
                                      )?.name ??
                                      'Категория'),
                          subtitle:
                              AppLocalizations.of(context)!.mcRolloverLimit(
                                formatMoney(entry.budget.limitAmountMinor),
                              ),
                          icon: CupertinoIcons.arrow_right_arrow_left,
                          iconColor: colors.green,
                          info: '+${formatMoney(entry.remainingMinor)}',
                          showChevron: false,
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: PrimaryButton(
                          label: AppLocalizations.of(context)!.mcRolloverAction(
                          formatMoney(rolloverTotal),
                        ),
                          icon: CupertinoIcons.arrow_right_arrow_left,
                          onPressed: _busy
                              ? null
                              : () => _rollover(store, rolloverCandidates.length),
                        ),
                      ),
                    ],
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

class _OverageRow extends StatelessWidget {
  const _OverageRow({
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
                  color: colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ProgressBar(value: 1, height: 4, color: colors.red),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Превышение: ${formatMoney(spent - limit)}',
            style: TextStyle(fontSize: AppText.caption, color: colors.red),
          ),
        ],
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
