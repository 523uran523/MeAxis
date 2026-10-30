import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/transaction.dart';
import '../../../state/finance_store.dart';
import '../../../state/settings_controller.dart';
import '../../accounts/accounts_screen.dart';
import '../../budgets/budgets_screen.dart';
import '../../categories/categories_screen.dart';
import '../../finance/quick_entry/quick_entry_screen.dart';
import '../../finance/overview/free_balance_widget.dart';
import '../../goals/goals_screen.dart';
import '../../loans/debts_screen.dart';
import '../../loans/loans_screen.dart';
import '../../members/members_screen.dart';
import '../../monthly_plan/monthly_plan_screen.dart';
import '../../recurring/recurring_screen.dart';
import '../../reports/reports_screen.dart';
import '../../transactions/transactions_screen.dart';
import '../../meaxis/financial_tasks_screen.dart';
import '../../meaxis/finance_calendar_screen.dart';
import '../../meaxis/unified_goals_screen.dart';
import '../../meaxis/unified_search_screen.dart';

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
    final now = DateTime.now();
    var income = 0;
    var expense = 0;
    for (final tx in finance.transactions) {
      if (tx.date.year != now.year || tx.date.month != now.month) continue;
      if (tx.type == TransactionType.income) income += tx.amountMinor;
      if (tx.type == TransactionType.expense) expense += tx.amountMinor;
    }
    final recent = [...finance.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final settings = context.watch<SettingsController>();
    final simple = settings.interfaceMode == AppInterfaceMode.simple;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Финансы'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _push(context, const UnifiedSearchScreen()),
          child: const Icon(CupertinoIcons.search, size: 20),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (simple) ...[
              AppCard(
                child: Text(
                  'Простой режим: показаны основные разделы. '
                  'Переключите в Настройках для расширенного вида.',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Всего на счетах',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatMoney(finance.totalBalanceMinor),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                      color: colors.label,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _MiniStat(
                        label: 'Доходы',
                        value: '+${formatMoney(income)}',
                        color: colors.green,
                      ),
                      const SizedBox(width: 24),
                      _MiniStat(
                        label: 'Расходы',
                        value: '-${formatMoney(expense)}',
                        color: colors.red,
                      ),
                      const SizedBox(width: 24),
                      _MiniStat(
                        label: 'Итог',
                        value: formatMoney(income - expense),
                        color: colors.label,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const FreeBalanceWidget(),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Добавить операцию',
              icon: CupertinoIcons.add,
              onPressed: () => _quickEntry(context),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Деньги'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.list_bullet,
                    title: 'Операции',
                    subtitle: '${finance.transactions.length} записей',
                    onTap: () => _push(context, const TransactionsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.creditcard,
                    title: 'Счета',
                    subtitle: '${finance.activeAccounts.length} активных',
                    onTap: () => _push(context, const AccountsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.arrow_2_circlepath,
                    title: 'Регулярные платежи',
                    subtitle:
                        '${finance.recurringPayments.where((p) => p.isActive).length} активных',
                    onTap: () => _push(context, const RecurringScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.tag,
                    title: 'Категории',
                    subtitle: '${finance.categories.length} категорий',
                    onTap: () => _push(context, const CategoriesScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.person_2,
                    title: 'Участники',
                    subtitle: '${finance.members.length} человек',
                    onTap: () => _push(context, const MembersScreen()),
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Планы'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.calendar,
                    title: 'План месяца',
                    subtitle: 'Доходы, обязательные и лимиты',
                    onTap: () => _push(context, const MonthlyPlanScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.chart_pie,
                    title: 'Бюджеты',
                    subtitle: '${finance.budgets.length} лимитов',
                    onTap: () => _push(context, const BudgetsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.briefcase,
                    title: 'Бюджет задач',
                    subtitle: 'Суммы, привязанные к задачам',
                    onTap: () => _push(context, const FinancialTasksScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.calendar,
                    title: 'Финансовый календарь',
                    subtitle: 'Платежи и дедлайны',
                    onTap: () => _push(context, const FinanceCalendarScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.compass,
                    title: 'Цели',
                    subtitle: '${finance.goals.length} финансовых целей',
                    onTap: () => _push(context, const GoalsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.flag,
                    title: 'Общие цели',
                    subtitle: 'Деньги + задачи',
                    onTap: () => _push(context, const UnifiedGoalsScreen()),
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Обязательства'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.creditcard,
                    title: 'Кредиты',
                    subtitle: '${finance.loans.length} кредитов',
                    onTap: () => _push(context, const LoansScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.person_crop_circle_badge_minus,
                    title: 'Долги',
                    subtitle:
                        '${finance.debts.where((d) => !d.isClosed).length} открытых',
                    onTap: () => _push(context, const DebtsScreen()),
                    last: true,
                  ),
                ],
              ),
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionLabel('Последние операции'),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < recent.take(5).length; i++)
                      _TransactionRow(
                        transaction: recent[i],
                        categoryName: _categoryName(
                          finance,
                          recent[i].categoryId,
                        ),
                        last: i == recent.take(5).length - 1,
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            SecondaryButton(
              label: 'Отчёты',
              icon: CupertinoIcons.chart_bar,
              onPressed: () => _push(context, const ReportsScreen()),
            ),
          ],
        ),
      ),
    );
  }

  String _categoryName(FinanceStore finance, String? id) {
    if (id == null) return 'Без категории';
    for (final category in finance.categories) {
      if (category.id == id) return category.name;
    }
    return 'Без категории';
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Semantics(
          button: true,
          label: title,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            pressedOpacity: 0.65,
            onPressed: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 18, color: colors.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 15,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Container(height: 0.5, color: colors.separator),
          ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.categoryName,
    required this.last,
  });

  final FinanceTransaction transaction;
  final String categoryName;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isIncome = transaction.type == TransactionType.income;
    final sign = isIncome ? '+' : '-';
    final color = isIncome ? colors.green : colors.red;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.note?.trim().isNotEmpty == true
                          ? transaction.note!
                          : categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      '${categoryName} · '
                      '${DateFormat('d MMM, HH:mm', 'ru').format(transaction.date)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$sign${formatMoney(transaction.amountMinor)}',
                style: TextStyle(fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Container(height: 0.5, color: colors.separator),
          ),
      ],
    );
  }
}
