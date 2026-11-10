import '../../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/transaction.dart';
import '../../../state/finance_store.dart';
import '../../../state/settings_controller.dart';
import '../../licensing/limit_checks.dart';
import '../../accounts/accounts_screen.dart';
import '../../budgets/budgets_screen.dart';
import '../../categories/categories_screen.dart';
import '../../finance/overview/free_balance_widget.dart';
import '../../finance/quick_entry/quick_entry_screen.dart';
import '../../goals/goals_screen.dart';
import '../../loans/debts_screen.dart';
import '../../loans/loans_screen.dart';
import '../../meaxis/unified_goals_screen.dart';
import '../../meaxis/unified_search_screen.dart';
import '../../members/members_screen.dart';
import '../../monthly_plan/monthly_plan_screen.dart';
import '../../recurring/recurring_screen.dart';
import '../../reports/reports_screen.dart';
import '../../transactions/transactions_screen.dart';

class FinanceHomeScreen extends StatelessWidget {
  const FinanceHomeScreen({super.key});

  Future<void> _quickEntry(BuildContext context) async {
    await QuickEntrySheet.show(context);
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final finance = context.watch<FinanceStore>();
    final settings = context.watch<SettingsController>();
    final simple = settings.interfaceMode == AppInterfaceMode.simple;
    final recent = [...finance.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final cutoff = Limits.historyCutoff(context);
    final recentVisible = cutoff == null
        ? recent
        : recent.where((t) => !t.date.isBefore(cutoff)).toList();

    final activeAccounts = finance.activeAccounts;
    final openDebts = finance.debts.where((d) => !d.isClosed).length;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.tabFinance),
        backgroundColor: colors.bar,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _push(context,  UnifiedSearchScreen()),
              child:  Icon(CupertinoIcons.search, size: 20),
            ),
             SizedBox(width: AppSpacing.md),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _push(context,  ReportsScreen()),
              child:  Icon(CupertinoIcons.chart_bar, size: 20),
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            if (simple) ...[
              _SimpleModeNotice(),
               SizedBox(height: AppSpacing.md),
            ],
            _BalanceHero(
              totalBalanceMinor: finance.totalBalanceMinor,
              accountsCount: activeAccounts.length,
              monthIncomeMinor: _monthTotal(finance, income: true),
              monthExpenseMinor: _monthTotal(finance, income: false),
              onOpenAccounts: () => _push(context,  AccountsScreen()),
            ),
             SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: AppLocalizations.of(context)!.financeTransaction,
                    icon: CupertinoIcons.add,
                    onPressed: () => _quickEntry(context),
                  ),
                ),
                 SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SecondaryButton(
                    label: AppLocalizations.of(context)!.fhOperations,
                    icon: CupertinoIcons.list_bullet,
                    onPressed: () =>
                        _push(context,  TransactionsScreen()),
                  ),
                ),
              ],
            ),
             SizedBox(height: AppSpacing.md),
             FreeBalanceWidget(),
             SizedBox(height: AppSpacing.xl),
            AppSection(
              title: AppLocalizations.of(context)!.fhMoneySection,
              children: [
                AppListTile(
                  icon: CupertinoIcons.list_bullet,
                  title: AppLocalizations.of(context)!.fhOperations,
                  subtitle: AppLocalizations.of(context)!.fhRecordsCount(
                    finance.transactions.length,
                  ),
                  onTap: () => _push(context,  TransactionsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.creditcard,
                  title: AppLocalizations.of(context)!.fhAccounts,
                  subtitle: AppLocalizations.of(context)!.fhActiveCount(
                    activeAccounts.length,
                  ),
                  onTap: () => _push(context,  AccountsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.arrow_2_circlepath,
                  title: AppLocalizations.of(context)!.recurrPaymentsTitle,
                  subtitle: AppLocalizations.of(context)!.fhActiveCount(
                    finance.recurringPayments
                        .where((p) => p.isActive)
                        .length,
                  ),
                  onTap: () => _push(context,  RecurringScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.tag,
                  title: AppLocalizations.of(context)!.navCategories,
                  subtitle: AppLocalizations.of(context)!.fhCategoriesCount(
                    finance.categories.length,
                  ),
                  onTap: () => _push(context,  CategoriesScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.person_2,
                  title: AppLocalizations.of(context)!.navMembers,
                  subtitle: AppLocalizations.of(context)!.fhMembersCount(
                    finance.members.length,
                  ),
                  onTap: () => _push(context,  MembersScreen()),
                ),
              ],
            ),
            AppSection(
              title: AppLocalizations.of(context)!.fhPlans,
              children: [
                AppListTile(
                  icon: CupertinoIcons.calendar,
                  title: AppLocalizations.of(context)!.fhPlanMonth,
                  subtitle: AppLocalizations.of(context)!.fhPlanSub,
                  onTap: () => _push(context,  MonthlyPlanScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.chart_pie,
                  title: AppLocalizations.of(context)!.fhBudgetsTitle,
                  subtitle: AppLocalizations.of(context)!.fhLimitsCount(
                    finance.budgets.length,
                  ),
                  onTap: () => _push(context,  BudgetsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.compass,
                  title: AppLocalizations.of(context)!.fhFinancialGoals,
                  subtitle: AppLocalizations.of(context)!.fhGoalsCount(
                    finance.goals.length,
                  ),
                  onTap: () => _push(context,  GoalsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.flag,
                  title: AppLocalizations.of(context)!.fhSharedGoals,
                  subtitle: AppLocalizations.of(context)!.fhTogetherSub,
                  onTap: () => _push(context,  UnifiedGoalsScreen()),
                ),
              ],
            ),
            AppSection(
              title: AppLocalizations.of(context)!.fhObligations,
              children: [
                AppListTile(
                  icon: CupertinoIcons.creditcard,
                  title: AppLocalizations.of(context)!.fhLoansTitle,
                  subtitle: AppLocalizations.of(context)!.fhLoansCount(
                    finance.loans.length,
                  ),
                  onTap: () => _push(context,  LoansScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.person_crop_circle_badge_minus,
                  title: AppLocalizations.of(context)!.fhDebtsTitle,
                  subtitle: AppLocalizations.of(context)!.fhOpenCount(
                    openDebts,
                  ),
                  onTap: () => _push(context,  DebtsScreen()),
                ),
              ],
            ),
            if (recentVisible.isNotEmpty)
              AppSection(
                title: AppLocalizations.of(context)!.fhRecentOps,
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize:  Size(0, 32),
                  onPressed: () =>
                      _push(context,  TransactionsScreen()),
                  child: Text(
                    AppLocalizations.of(context)!.commonAllItems,
                    style: TextStyle(
                      fontSize: AppText.caption,
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                ),
                children: [
                  for (final transaction in recentVisible.take(4))
                    _TransactionRow(
                      transaction: transaction,
                      categoryName: _categoryName(
                        context,
                        finance,
                        transaction.categoryId,
                      ),
                    ),
                ],
              ),
            SecondaryButton(
              label: AppLocalizations.of(context)!.fhReports,
              icon: CupertinoIcons.chart_bar,
              onPressed: () => _push(context,  ReportsScreen()),
            ),
          ],
        ),
      ),
    );
  }

  int _monthTotal(FinanceStore finance, {required bool income}) {
    final now = DateTime.now();
    return finance.transactions
        .where(
          (t) =>
              t.date.year == now.year &&
              t.date.month == now.month &&
              (income
                  ? t.type == TransactionType.income
                  : t.type == TransactionType.expense),
        )
        .fold<int>(0, (sum, t) => sum + t.amountMinor);
  }

  String _categoryName(BuildContext context, FinanceStore finance, String? id) {
    if (id == null) return AppLocalizations.of(context)!.withoutCategory;
    for (final category in finance.categories) {
      if (category.id == id) return category.name;
    }
    return AppLocalizations.of(context)!.withoutCategory;
  }
}

class _SimpleModeNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding:  EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: colors.cardElevated,
      child: Row(
        children: [
          Icon(CupertinoIcons.eye, size: 15, color: colors.secondaryLabel),
           SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.fhSimpleMode,
              style: TextStyle(
                fontSize: AppText.footnote,
                color: colors.secondaryLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.totalBalanceMinor,
    required this.accountsCount,
    required this.monthIncomeMinor,
    required this.monthExpenseMinor,
    required this.onOpenAccounts,
  });

  final int totalBalanceMinor;
  final int accountsCount;
  final int monthIncomeMinor;
  final int monthExpenseMinor;
  final VoidCallback onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding:  EdgeInsets.fromLTRB(18, 16, 18, 14),
      onTap: onOpenAccounts,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.dashboardOnAccounts,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w500,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              Text(
                AppLocalizations.of(context)!.fhAccountsCount(
                  accountsCount,
                  pluralRu(accountsCount, [
                    AppLocalizations.of(context)!.fhAccountWord1,
                    AppLocalizations.of(context)!.fhAccountWord2,
                    AppLocalizations.of(context)!.fhAccountWordMany,
                  ]),
                ),
                style: TextStyle(
                  fontSize: AppText.caption,
                  color: colors.tertiaryLabel,
                ),
              ),
               SizedBox(width: 3),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 11,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
           SizedBox(height: 4),
          Text(
            formatMoney(totalBalanceMinor),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
              color: colors.label,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: AppSpacing.md),
           Hairline(),
           SizedBox(height: AppSpacing.md),
          AppStatRow(
            alignment: MainAxisAlignment.start,
            items: [
              AppStat(
                label: AppLocalizations.of(context)!.dashboardIncomeLabel,
                value: '+${formatMoney(monthIncomeMinor)}',
                color: colors.green,
                icon: CupertinoIcons.arrow_down_left,
              ),
              AppStat(
                label: AppLocalizations.of(context)!.dashboardExpenseLabel,
                value: '-${formatMoney(monthExpenseMinor)}',
                color: colors.red,
                icon: CupertinoIcons.arrow_up_right,
              ),
              AppStat(
                label: AppLocalizations.of(context)!.fhTotal,
                value: formatMoney(monthIncomeMinor - monthExpenseMinor),
                color: monthIncomeMinor - monthExpenseMinor < 0
                    ? colors.red
                    : colors.label,
                icon: CupertinoIcons.equal,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.categoryName,
  });

  final FinanceTransaction transaction;
  final String categoryName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isIncome = transaction.type == TransactionType.income;
    final sign = isIncome ? '+' : '-';
    final color = isIncome ? colors.green : colors.red;
    final title = transaction.note?.trim().isNotEmpty == true
        ? transaction.note!
        : categoryName;
    return Padding(
      padding:  EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 9,
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colors.tint(color, 0.1),
              borderRadius: BorderRadius.circular(AppRadius.chip - 1),
            ),
            child: Icon(
              isIncome
                  ? CupertinoIcons.arrow_down_left
                  : CupertinoIcons.arrow_up_right,
              size: 15,
              color: color,
            ),
          ),
           SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:  TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
                 SizedBox(height: 1),
                Text(
                  '$categoryName · '
                  '${DateFormat('d MMM, HH:mm', 'ru').format(transaction.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
           SizedBox(width: AppSpacing.sm),
          Text(
            '$sign${formatMoney(transaction.amountMinor)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
