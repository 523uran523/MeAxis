import '../../l10n/app_localizations.dart';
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
        middle:  Text(AppLocalizations.of(context)!.todayScreenAll),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) =>  TransactionFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding:  EdgeInsets.all(16),
          children: [
            StatTile(
              label: AppLocalizations.of(context)!.fhTotalBalance,
              value: formatMoney(store.totalBalanceMinor),
              icon: CupertinoIcons.money_dollar_circle,
              tint: colors.accent,
            ),
             SizedBox(height: 12),
            if (overallBudget > 0) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.todayBudgetMonth,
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
                     SizedBox(height: 8),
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
               SizedBox(height: 12),
            ],
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.fhAccounts,
                    style: TextStyle(
                      color: colors.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                   SizedBox(height: 8),
                  if (store.activeAccounts.isEmpty)
                    Text(
                      AppLocalizations.of(context)!.accountsEmpty,
                      style: TextStyle(color: colors.secondaryLabel),
                    )
                  else
                    ...store.activeAccounts.map(
                      (a) => Padding(
                        padding:  EdgeInsets.symmetric(vertical: 6),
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
             SizedBox(height: 12),
            SectionLabel(AppLocalizations.of(context)!.paymentsDue),
            if (store.dueRecurringPayments.isEmpty)
               SizedBox.shrink()
            else
              ...store.dueRecurringPayments.map(
                (p) => Padding(
                  padding:  EdgeInsets.only(bottom: 8),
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
                          child:  Text(AppLocalizations.of(context)!.dashboardPayButton),
                          onPressed: () => store.payRecurring(p.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
             SizedBox(height: 12),
            SectionLabel(AppLocalizations.of(context)!.fhRecentOps),
            if (store.transactions.isEmpty)
              EmptyState(
                title: AppLocalizations.of(context)!.transactionsEmpty,
                message: AppLocalizations.of(context)!.addFirstTransaction,
                actions: [
                  PrimaryButton(
                    label: AppLocalizations.of(context)!.addTransactionButton,
                    onPressed: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) =>  TransactionFormScreen(),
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
                  padding:  EdgeInsets.only(bottom: 8),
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
