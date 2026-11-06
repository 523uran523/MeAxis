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
        middle: const Text('Финансы'),
        backgroundColor: colors.bar,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _push(context, const UnifiedSearchScreen()),
              child: const Icon(CupertinoIcons.search, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _push(context, const ReportsScreen()),
              child: const Icon(CupertinoIcons.chart_bar, size: 20),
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
              const SizedBox(height: AppSpacing.md),
            ],
            _BalanceHero(
              totalBalanceMinor: finance.totalBalanceMinor,
              accountsCount: activeAccounts.length,
              monthIncomeMinor: _monthTotal(finance, income: true),
              monthExpenseMinor: _monthTotal(finance, income: false),
              onOpenAccounts: () => _push(context, const AccountsScreen()),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Операция',
                    icon: CupertinoIcons.add,
                    onPressed: () => _quickEntry(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SecondaryButton(
                    label: 'Операции',
                    icon: CupertinoIcons.list_bullet,
                    onPressed: () =>
                        _push(context, const TransactionsScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const FreeBalanceWidget(),
            const SizedBox(height: AppSpacing.xl),
            AppSection(
              title: 'Деньги',
              children: [
                AppListTile(
                  icon: CupertinoIcons.list_bullet,
                  title: 'Операции',
                  subtitle: '${finance.transactions.length} записей',
                  onTap: () => _push(context, const TransactionsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.creditcard,
                  title: 'Счета',
                  subtitle: '${activeAccounts.length} активных',
                  onTap: () => _push(context, const AccountsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.arrow_2_circlepath,
                  title: 'Регулярные платежи',
                  subtitle:
                      '${finance.recurringPayments.where((p) => p.isActive).length} активных',
                  onTap: () => _push(context, const RecurringScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.tag,
                  title: 'Категории',
                  subtitle: '${finance.categories.length} категорий',
                  onTap: () => _push(context, const CategoriesScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.person_2,
                  title: 'Участники',
                  subtitle: '${finance.members.length} человек',
                  onTap: () => _push(context, const MembersScreen()),
                ),
              ],
            ),
            AppSection(
              title: 'Планы',
              children: [
                AppListTile(
                  icon: CupertinoIcons.calendar,
                  title: 'План месяца',
                  subtitle: 'Доходы, обязательные и лимиты',
                  onTap: () => _push(context, const MonthlyPlanScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.chart_pie,
                  title: 'Бюджеты',
                  subtitle: '${finance.budgets.length} лимитов',
                  onTap: () => _push(context, const BudgetsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.compass,
                  title: 'Финансовые цели',
                  subtitle: '${finance.goals.length} целей',
                  onTap: () => _push(context, const GoalsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.flag,
                  title: 'Общие цели',
                  subtitle: 'Деньги и задачи вместе',
                  onTap: () => _push(context, const UnifiedGoalsScreen()),
                ),
              ],
            ),
            AppSection(
              title: 'Обязательства',
              children: [
                AppListTile(
                  icon: CupertinoIcons.creditcard,
                  title: 'Кредиты',
                  subtitle: '${finance.loans.length} кредитов',
                  onTap: () => _push(context, const LoansScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.person_crop_circle_badge_minus,
                  title: 'Долги',
                  subtitle: '$openDebts открытых',
                  onTap: () => _push(context, const DebtsScreen()),
                ),
              ],
            ),
            if (recentVisible.isNotEmpty)
              AppSection(
                title: 'Последние операции',
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  onPressed: () =>
                      _push(context, const TransactionsScreen()),
                  child: Text(
                    'Все',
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
                        finance,
                        transaction.categoryId,
                      ),
                    ),
                ],
              ),
            SecondaryButton(
              label: 'Отчёты и статистика',
              icon: CupertinoIcons.chart_bar,
              onPressed: () => _push(context, const ReportsScreen()),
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

  String _categoryName(FinanceStore finance, String? id) {
    if (id == null) return 'Без категории';
    for (final category in finance.categories) {
      if (category.id == id) return category.name;
    }
    return 'Без категории';
  }
}

class _SimpleModeNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: colors.cardElevated,
      child: Row(
        children: [
          Icon(CupertinoIcons.eye, size: 15, color: colors.secondaryLabel),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Простой режим. Расширенный вид — в Настройках.',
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
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      onTap: onOpenAccounts,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'На счетах',
                  style: TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w500,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              Text(
                '$accountsCount ${_accountsWord(accountsCount)}',
                style: TextStyle(
                  fontSize: AppText.caption,
                  color: colors.tertiaryLabel,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 11,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatMoney(totalBalanceMinor),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
              color: colors.label,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Hairline(),
          const SizedBox(height: AppSpacing.md),
          AppStatRow(
            alignment: MainAxisAlignment.start,
            items: [
              AppStat(
                label: 'Доходы',
                value: '+${formatMoney(monthIncomeMinor)}',
                color: colors.green,
                icon: CupertinoIcons.arrow_down_left,
              ),
              AppStat(
                label: 'Расходы',
                value: '-${formatMoney(monthExpenseMinor)}',
                color: colors.red,
                icon: CupertinoIcons.arrow_up_right,
              ),
              AppStat(
                label: 'Итог',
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

  static String _accountsWord(int count) {
    final mod10 = count % 10;
    final mod100 = count % 100;
    if (mod10 == 1 && mod100 != 11) return 'счёт';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'счёта';
    }
    return 'счетов';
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
      padding: const EdgeInsets.symmetric(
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
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 1),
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
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$sign${formatMoney(transaction.amountMinor)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
