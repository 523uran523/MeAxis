import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../transactions/transaction_form_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final now = DateTime.now();

    final monthBudgets = store.budgets
        .where(
          (b) =>
              b.periodKey ==
              '${now.year}-${now.month.toString().padLeft(2, '0')}',
        )
        .toList();
    final overallBudget = monthBudgets
        .where((b) => b.categoryId == null)
        .fold<int>(0, (s, b) => s + b.limitAmountMinor);
    final overallSpent = store.expensesForMonth(now);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Сегодня'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const TransactionFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            StatTile(
              label: 'Общий баланс',
              value: formatMoney(store.totalBalanceMinor),
              icon: CupertinoIcons.money_dollar_circle,
              tint: colors.accent,
            ),
            const SizedBox(height: 12),
            if (overallBudget > 0) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Бюджет месяца',
                          style: TextStyle(
                            color: colors.label,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${formatMoney(overallSpent)} / ${formatMoney(overallBudget)}',
                          style: TextStyle(
                            color: colors.secondaryLabel,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(
                      value: overallBudget == 0
                          ? 0
                          : overallSpent / overallBudget,
                      color: overallSpent > overallBudget
                          ? colors.red
                          : colors.accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Счета',
                    style: TextStyle(
                      color: colors.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (store.activeAccounts.isEmpty)
                    Text(
                      'Нет счетов',
                      style: TextStyle(color: colors.secondaryLabel),
                    )
                  else
                    ...store.activeAccounts.map(
                      (a) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(child: Text(a.name)),
                            Text(
                              formatMoney(a.balanceMinor, currency: a.currency),
                              style: TextStyle(
                                color: colors.label,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionLabel('Подлежат оплате'),
            if (store.dueRecurringPayments.isEmpty)
              const SizedBox.shrink()
            else
              ...store.dueRecurringPayments.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title,
                                style: TextStyle(
                                  color: colors.label,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${formatMoney(p.amountMinor)} · ${formatFullDate(p.nextDueDate)}',
                                style: TextStyle(
                                  color: colors.secondaryLabel,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          child: const Text('Оплатить'),
                          onPressed: () => store.payRecurring(p.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            SectionLabel('Последние операции'),
            if (store.transactions.isEmpty)
              EmptyState(
                title: 'Нет операций',
                message: 'Добавьте первую транзакцию',
                actions: [
                  PrimaryButton(
                    label: 'Добавить операцию',
                    onPressed: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const TransactionFormScreen(),
                        fullscreenDialog: true,
                      ),
                    ),
                  ),
                ],
              )
            else
              ...store.transactions.take(8).map((t) {
                final cat = store.categoryById(t.categoryId ?? '');
                final acc = store.accountById(t.accountId);
                final isExpense = t.type == TransactionType.expense;
                final isIncome = t.type == TransactionType.income;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat?.name ?? t.type.label),
                              Text(
                                '${acc?.name ?? ''} · ${formatDay(t.date)}',
                                style: TextStyle(
                                  color: colors.secondaryLabel,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${isExpense ? '-' : (isIncome ? '+' : '')}${formatMoney(t.amountMinor)}',
                          style: TextStyle(
                            color: isExpense
                                ? colors.red
                                : (isIncome ? colors.green : colors.accent),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
