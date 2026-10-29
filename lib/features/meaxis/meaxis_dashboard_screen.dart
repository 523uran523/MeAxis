import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../finance/overview/free_balance_widget.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store_today.dart';
import '../../core/utils/app_utils.dart';
import '../../state/focus_store.dart';
import '../meaxis/unified_goals_screen.dart';
import '../meaxis/financial_tasks_screen.dart';

class MeAxisDashboardScreen extends StatelessWidget {
  const MeAxisDashboardScreen({super.key});

  Future<void> _openQuickEntry(BuildContext context) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => const QuickEntrySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();
    final colors = CupertinoTheme.of(context).textTheme;

    final totalBalance = finance.accounts.fold<int>(0, (sum, a) => sum + a.balanceMinor);
    final activeAccounts = finance.accounts.where((a) => !a.isArchived).length;
    final todayTasks = focus.todayTasks;
    final overdueTasks = focus.overdueTasks;

    return CupertinoPageScaffold(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MeAxis Dashboard',
                style: colors.navTitleTextStyle,
              ),
              const SizedBox(height: 12),

              // Finance overview
              const FreeBalanceWidget(),
              const SizedBox(height: 12),

              _InfoCard(
                title: 'Счета',
                value: formatMoney(totalBalance),
                subtitle: 'Активных счетов: $activeAccounts',
                icon: CupertinoIcons.creditcard,
              ),
              const SizedBox(height: 12),

              // Focus overview
              _InfoCard(
                title: 'Дела на сегодня',
                value: '${todayTasks.length}',
                subtitle: overdueTasks.isEmpty
                    ? 'Просроченных: 0'
                    : 'Просроченных: ${overdueTasks.length}',
                icon: CupertinoIcons.checkmark_square,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: () => _openQuickEntry(context),
                      child: const Text('Быстрый ввод'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (context) => const UnifiedGoalsScreen(),
                          ),
                        );
                      },
                      child: const Text('Цели'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (context) => const FinancialTasksScreen(),
                          ),
                        );
                      },
                      child: const Text('Бюджет задач'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: CupertinoColors.activeBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: CupertinoTheme.of(context).textTheme.tabLabelTextStyle),
                Text(value, style: CupertinoTheme.of(context).textTheme.navTitleTextStyle),
                Text(subtitle, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
