import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/focus_store_today.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/unified_goal.dart';
import '../../data/models/financial_task.dart';
import '../../data/repositories/unified_goal_repository.dart';
import '../../data/repositories/financial_task_repository.dart';
import '../finance/overview/free_balance_widget.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import 'unified_goals_screen.dart';
import 'financial_tasks_screen.dart';

class MeAxisDashboardScreen extends StatefulWidget {
  const MeAxisDashboardScreen({super.key});

  @override
  State<MeAxisDashboardScreen> createState() => _MeAxisDashboardScreenState();
}

class _MeAxisDashboardScreenState extends State<MeAxisDashboardScreen> {
  UnifiedGoalRepository? _goalRepo;
  FinancialTaskRepository? _financialTaskRepo;
  List<UnifiedGoal> _goals = const [];
  List<FinancialTask> _financialTasks = const [];
  bool _loading = true;

  Future<void> _ensureRepos() async {
    _goalRepo ??= UnifiedGoalRepository(context.read<Database>());
    _financialTaskRepo ??= FinancialTaskRepository(context.read<Database>());
  }

  Future<void> _load() async {
    await _ensureRepos();
    final rows = await _goalRepo!.getAll();
    final tasks = await _financialTaskRepo!.getAll();
    if (!mounted) return;
    setState(() {
      _goals = rows;
      _financialTasks = tasks;
      _loading = false;
    });
  }

  Future<void> _openQuickEntry() async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => const QuickEntrySheet(),
    );
  }

  Future<void> _openGoals() async {
    await Navigator.of(context).push(
      CupertinoPageRoute(builder: (context) => const UnifiedGoalsScreen()),
    );
    await _load();
  }

  Future<void> _openFinancialTasks() async {
    await Navigator.of(context).push(
      CupertinoPageRoute(builder: (context) => const FinancialTasksScreen()),
    );
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();

    final totalBalance = finance.accounts
        .fold<int>(0, (sum, a) => sum + a.balanceMinor);
    final activeAccounts = finance.accounts.where((a) => !a.isArchived).length;
    final availableFundsText = formatMoney(totalBalance);
    final unpaid = _financialTasks.where((t) => !t.isPaid).length;
    final completedGoals = _goals.where((g) =>
        (g.targetAmountMinor != null &&
            g.targetAmountMinor! > 0 &&
            g.currentAmountMinor >= g.targetAmountMinor!)).length;
    final likelyGoal = _goals.isEmpty ? 0 : (_goals.length);

    if (_loading) {
      return const CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }

    return CupertinoPageScaffold(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MeAxis Dashboard',
                style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
              ),
              const SizedBox(height: 12),
              const FreeBalanceWidget(),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Счета',
                value: availableFundsText,
                subtitle: 'Активных счетов: $activeAccounts',
                icon: CupertinoIcons.creditcard,
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Дела на сегодня',
                value: '${focus.todayTasks.length}',
                subtitle: focus.overdueTasks.isEmpty
                    ? 'Просроченных: 0'
                    : 'Просроченных: ${focus.overdueTasks.length}',
                icon: CupertinoIcons.checkmark_square,
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Цели',
                value: '$likelyGoal',
                subtitle: 'Выполнено: $completedGoals/$likelyGoal',
                icon: CupertinoIcons.compass,
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Бюджет задач',
                value: '${_financialTasks.length}',
                subtitle: 'Неоплаченных: $unpaid',
                icon: CupertinoIcons.briefcase,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: _openQuickEntry,
                      child: const Text('Быстрый ввод'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: _openGoals,
                      child: const Text('Цели'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CupertinoButton.filled(
                      onPressed: _openFinancialTasks,
                      child: const Text('Бюджет'),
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
                Text(title),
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
