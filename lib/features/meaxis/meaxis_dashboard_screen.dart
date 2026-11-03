import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/dashboard/dashboard_aggregator.dart';
import '../../core/smart_reminder_service.dart';
import '../../core/task_phrase_parser.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/financial_task.dart';
import '../../data/models/task.dart';
import '../../core/sync_service.dart';
import '../../core/auto_backup_service.dart';
import '../../data/models/transaction.dart';
import '../../data/models/unified_goal.dart';
import '../../data/repositories/financial_task_repository.dart';
import '../../data/repositories/unified_goal_repository.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/settings_controller.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import '../focus/tasks/task_detail_screen.dart';
import '../focus/today/missed_reminders_screen.dart';
import '../focus/today/today_screen.dart';
import '../focus/history/history_screen.dart';
import '../licensing/limit_checks.dart';
import 'financial_tasks_screen.dart';

class MeAxisDashboardScreen extends StatefulWidget {
  const MeAxisDashboardScreen({super.key});

  @override
  State<MeAxisDashboardScreen> createState() => _MeAxisDashboardScreenState();
}

class _MeAxisDashboardScreenState extends State<MeAxisDashboardScreen> {
  final _taskController = TextEditingController();
  List<FinancialTask> _financialTasks = const [];
  List<UnifiedGoal> _unifiedGoals = const [];
  List<SmartReminder> _reminders = const [];
  int _missedReminders = 0;
  SyncStatus _syncStatus = SyncStatus.idle;
  DateTime? _lastSyncedAt;
  int _autoBackupCount = 0;
  DateTime? _autoBackupLatest;
  bool _loading = true;
  bool _busy = false;

  Database? _db;
  FinancialTaskRepository? _financialTaskRepo;
  UnifiedGoalRepository? _goalRepo;
  SmartReminderService? _smartReminder;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  void _ensureRepos() {
    if (_db != null) return;
    _db = context.read<Database>();
    _financialTaskRepo = FinancialTaskRepository(_db!);
    _goalRepo = UnifiedGoalRepository(_db!);
    _smartReminder = SmartReminderService(_db!);
  }

  Future<void> _load() async {
    _ensureRepos();
    final finance = context.read<FinanceStore>();
    final focus = context.read<FocusStore>();

    final run = await _smartReminder!.run(finance: finance, focus: focus);
    if (run.hasChanges) {
      await focus.load();
    }
    final tasks = await _financialTaskRepo!.getAll();
    final goals = await _goalRepo!.getAll();
    final missed = await focus.countPotentiallyMissedReminders();
    final syncService = context.read<SyncService>();
    await syncService.initialize();
    final backupStatus = await AutoBackupService.status();
    if (!mounted) return;
    setState(() {
      _financialTasks = tasks;
      _unifiedGoals = goals;
      _reminders = run.reminders;
      _missedReminders = missed;
      _syncStatus = syncService.status;
      _lastSyncedAt = syncService.lastSyncedAt;
      _autoBackupCount = backupStatus.count;
      _autoBackupLatest = backupStatus.latest;
      _loading = false;
    });
  }

  Future<void> _refresh() async {
    final focus = context.read<FocusStore>();
    await focus.load();
    await _load();
  }

  String _syncStatusLabel(SyncStatus status) {
    switch (status) {
      case SyncStatus.idle:
        return 'Готово';
      case SyncStatus.syncing:
        return 'Синхронизация...';
      case SyncStatus.success:
        return 'Успешно';
      case SyncStatus.offline:
        return 'Оффлайн';
      case SyncStatus.error:
        return 'Ошибка';
      case SyncStatus.unauthenticated:
        return 'Локальный режим';
    }
  }

  Future<void> _syncNow() async {
    setState(() => _busy = true);
    try {
      final sync = context.read<SyncService>();
      await sync.syncNow();
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openQuickEntry() async {
    await QuickEntrySheet.show(context);
    await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context)
        .push(CupertinoPageRoute(builder: (_) => const HistoryScreen()));
  }

  Future<void> _openBudget() async {
    await Navigator.of(context)
        .push(CupertinoPageRoute(builder: (_) => const FinancialTasksScreen()));
    await _load();
  }

  Future<void> _openTask(DashboardTaskItem item) async {
    await Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => TaskDetailScreen(taskId: item.task.id),
      ),
    );
    await _refresh();
  }

  Future<void> _completeTask(DashboardTaskItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final focus = context.read<FocusStore>();
      await focus.moveTaskStatus(item.task.id, TaskStatus.done);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startFocusTaskTimer() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final focus = context.read<FocusStore>();
      Task? task;
      final focusId = focus.focusTaskId;
      if (focusId != null) task = focus.taskById(focusId);
      task ??= focus.tasks
          .where((t) => !t.archived && t.status == TaskStatus.inProgress)
          .firstOrNull;
      task ??= focus
          .todaysTasks()
          .where((t) => t.status != TaskStatus.done)
          .firstOrNull;
      task ??= focus
          .tasksByStatus(TaskStatus.queue)
          .where((t) => !t.archived)
          .firstOrNull;
      if (task == null) return;
      await focus.updateTask(task.copyWith(status: TaskStatus.inProgress));
      focus.setFocusTaskId(task.id);
      await _load();
      if (mounted) {
        await Navigator.of(context)
            .push(CupertinoPageRoute(builder: (_) => const TodayScreen()));
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _payRecurring(DashboardPaymentItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final finance = context.read<FinanceStore>();
      final focus = context.read<FocusStore>();
      await finance.payRecurring(item.id);
      await _smartReminder!.markPaymentTaskDone(finance, focus, item.id);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickAddTask() async {
    _taskController.clear();
    final title = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Новая задача'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: _taskController,
            autofocus: true,
            placeholder: 'Что нужно сделать?',
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext).pop(_taskController.text),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    final value = title?.trim() ?? '';
    if (value.isEmpty) return;
    if (!mounted) return;
    if (!await Limits.task(context)) return;
    if (!mounted) return;
    final focus = context.read<FocusStore>();
    final now = DateTime.now();
    final parsed = const TaskPhraseParser().parse(value);
    await focus.createTask(
      title: parsed.title,
      priority: parsed.priority,
      deadlineAt:
          parsed.deadlineAt ??
          DateTime(now.year, now.month, now.day, 23, 59),
      durationMinutes: parsed.durationMinutes,
      repeat: parsed.repeat,
      tagNames: parsed.tags,
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();
    final settings = context.watch<SettingsController>();
    final simple = settings.interfaceMode == AppInterfaceMode.simple;

    if (_loading) {
      return const CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }

    final snapshot = DashboardAggregator.build(
      finance: finance,
      focus: focus,
      financialTasks: _financialTasks,
      unifiedGoals: _unifiedGoals,
      reminders: _reminders,
    );

    final weekStart = DateTime.now().subtract(const Duration(days: 7));
    final weekIncomeMinor = finance.transactions
        .where((tx) => !tx.date.isBefore(weekStart) && tx.type.name == 'income')
        .fold<int>(0, (sum, tx) => sum + tx.amountMinor);
    final weekExpenseMinor = finance.transactions
        .where(
          (tx) => !tx.date.isBefore(weekStart) && tx.type.name == 'expense',
        )
        .fold<int>(0, (sum, tx) => sum + tx.amountMinor);
    final activeTasksCount = focus.tasks
        .where((t) => !t.archived && t.status != TaskStatus.done)
        .length;
    final now = DateTime.now();
    final cutoff = now.add(const Duration(days: 30));
    final upcomingRecurring = finance.recurringPayments
        .where((p) => p.isActive && !p.nextDueDate.isAfter(cutoff))
        .toList();
    final upcomingRecurringIncome = upcomingRecurring
        .where((p) => p.type == TransactionType.income)
        .fold<int>(0, (s, p) => s + p.amountMinor);
    final upcomingRecurringExpense = upcomingRecurring
        .where((p) => p.type == TransactionType.expense)
        .fold<int>(0, (s, p) => s + p.amountMinor);
    final avgDailyExpense = snapshot.monthExpenseMinor <= 0
        ? 1
        : (snapshot.monthExpenseMinor / now.day).round().clamp(
            1,
            snapshot.monthExpenseMinor,
          );
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Header(onAddTask: _quickAddTask, onQuickEntry: _openQuickEntry),
            const SizedBox(height: 16),
            if (simple) ...[
              AppCard(
                child: Text(
                  'Простой режим: показаны основные данные. '
                  'Расширенный вид доступен в Настройках.',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_missedReminders > 0 ||
                snapshot.overduePayments.isNotEmpty ||
                snapshot.overdueTasks.isNotEmpty) ...[
              _UrgentActionsHub(
                missedReminders: _missedReminders,
                overduePayments: snapshot.overduePayments,
                overdueTasks: snapshot.overdueTasks,
                onPay: _payRecurring,
                onCompleteTask: _completeTask,
                onOpenTask: _openTask,
                onOpenMissedReminders: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => const MissedRemindersScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            _FreeBalanceCard(snapshot: snapshot),
            const SizedBox(height: 12),
            _SafeReserveCard(
              freeBalanceMinor: snapshot.freeBalanceMinor,
              plannedIncomeMinor: upcomingRecurringIncome,
              plannedExpenseMinor: upcomingRecurringExpense,
              avgDailyExpenseMinor: avgDailyExpense,
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                children: [
                  Icon(
                    _syncStatus == SyncStatus.success ||
                            _syncStatus == SyncStatus.idle
                        ? CupertinoIcons.checkmark_circle
                        : (_syncStatus == SyncStatus.syncing
                              ? CupertinoIcons.arrow_2_circlepath
                              : CupertinoIcons.exclamationmark_triangle),
                    color: _syncStatus == SyncStatus.error
                        ? colors.red
                        : colors.accent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Синхронизация: ${_syncStatusLabel(_syncStatus)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          _lastSyncedAt == null
                              ? 'Последняя синхронизация: нет данных'
                              : 'Последняя: ${DateFormat('dd.MM.yyyy HH:mm').format(_lastSyncedAt!)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _busy ? null : _syncNow,
                    child: const Text('Синхронизировать'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                children: [
                  Icon(CupertinoIcons.doc_on_doc, color: colors.secondaryLabel),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Авто-копии: $_autoBackupCount',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          _autoBackupLatest == null
                              ? 'Последняя копия: нет данных'
                              : 'Последняя: ${DateFormat('dd.MM.yyyy HH:mm').format(_autoBackupLatest!)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () async {
                      final status = await AutoBackupService.status();
                      if (!mounted) return;
                      setState(() {
                        _autoBackupCount = status.count;
                        _autoBackupLatest = status.latest;
                      });
                    },
                    child: const Icon(CupertinoIcons.refresh),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _WeeklyReviewCard(
              weekIncomeMinor: weekIncomeMinor,
              weekExpenseMinor: weekExpenseMinor,
              activeTasksCount: activeTasksCount,
            ),
            if (snapshot.reminders.isNotEmpty) ...[
              const SizedBox(height: 16),
              _RemindersBlock(
                reminders: snapshot.reminders.take(3).toList(),
                onPaymentTap: (paymentId) {
                  final payment = snapshot.upcomingPayments
                      .where((p) => p.id == paymentId)
                      .firstOrNull;
                  if (payment != null) _payRecurring(payment);
                },
              ),
            ],
            const SizedBox(height: 20),
            SectionLabel('Дела на сегодня'),
            _TodayTasksCard(
              items: snapshot.todayTasks.take(6).toList(),
              overdueCount: snapshot.overdueCount,
              onTap: _openTask,
              onComplete: _completeTask,
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _FocusCard(
                    minutes: snapshot.focusMinutesToday,
                    goalMinutes: snapshot.focusGoalMinutes,
                    sessions: snapshot.focusSessionsToday,
                    streak: snapshot.focusStreakDays,
                    progress: snapshot.focusProgress,
                    onPlay: _busy ? null : () => _startFocusTaskTimer(),
                    onTap: () {
                      _openHistory();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BudgetCard(
                    unpaidCount: snapshot.unpaidBudgetCount,
                    unpaidMinor: snapshot.unpaidBudgetMinor,
                    onTap: _openBudget,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (snapshot.upcomingPayments.isNotEmpty) ...[
              SectionLabel('Платежи'),
              _PaymentsCard(
                payments: snapshot.upcomingPayments.take(4).toList(),
                onPay: _payRecurring,
              ),
              const SizedBox(height: 20),
            ],
            SectionLabel('Цели'),
            _GoalsCard(goals: snapshot.goals.take(3).toList()),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onAddTask, required this.onQuickEntry});

  final VoidCallback onAddTask;
  final VoidCallback onQuickEntry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = DateTime.now();
    final date = DateFormat('EEEE, d MMMM', 'ru').format(now);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MeAxis',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                date,
                style: TextStyle(fontSize: 13, color: colors.secondaryLabel),
              ),
            ],
          ),
        ),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onQuickEntry,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              CupertinoIcons.money_rubl_circle,
              size: 20,
              color: colors.green,
            ),
          ),
        ),
        const SizedBox(width: 8),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onAddTask,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.accent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              CupertinoIcons.add,
              size: 22,
              color: Color(0xFFFFFFFF),
            ),
          ),
        ),
      ],
    );
  }
}

class _UrgentActionsHub extends StatelessWidget {
  const _UrgentActionsHub({
    required this.missedReminders,
    required this.overduePayments,
    required this.overdueTasks,
    required this.onPay,
    required this.onCompleteTask,
    required this.onOpenTask,
    required this.onOpenMissedReminders,
  });

  final int missedReminders;
  final List<DashboardPaymentItem> overduePayments;
  final List<DashboardTaskItem> overdueTasks;
  final void Function(DashboardPaymentItem) onPay;
  final void Function(DashboardTaskItem) onCompleteTask;
  final void Function(DashboardTaskItem) onOpenTask;
  final VoidCallback onOpenMissedReminders;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final payment = overduePayments.firstOrNull;
    final task = overdueTasks.firstOrNull;
    final chips = <Widget>[];
    if (payment != null) {
      chips.add(
        _chip(
          context,
          label: overduePayments.length > 1
              ? 'Оплатить просроченный (${overduePayments.length})'
              : 'Оплатить: ${payment.title}',
          icon: CupertinoIcons.creditcard,
          color: colors.red,
          onPressed: () => onPay(payment),
        ),
      );
    }
    if (task != null) {
      chips.add(
        _chip(
          context,
          label: overdueTasks.length > 1
              ? 'Выполнить просроченную (${overdueTasks.length})'
              : 'Выполнить: ${task.task.title}',
          icon: CupertinoIcons.checkmark_circle,
          color: colors.orange,
          onPressed: () => onCompleteTask(task),
        ),
      );
    }
    if (missedReminders > 0) {
      chips.add(
        _chip(
          context,
          label: 'Пропущенные: $missedReminders',
          icon: CupertinoIcons.bell,
          color: colors.purple,
          onPressed: onOpenMissedReminders,
        ),
      );
    }

    final total =
        overduePayments.length +
        overdueTasks.length +
        (missedReminders > 0 ? 1 : 0);
    return AppCard(
      padding: const EdgeInsets.all(12),
      color: colors.red.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                size: 17,
                color: colors.red,
              ),
              const SizedBox(width: 8),
              Text(
                'Срочные действия',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.red.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$total',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: colors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
  }

  static Widget _chip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color == colors.red ? color : colors.label,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreeBalanceCard extends StatelessWidget {
  const _FreeBalanceCard({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F6BFF), Color(0xFF1E3FBF)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Свободно до конца месяца',
            style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Text(
            formatMoney(snapshot.freeBalanceMinor),
            style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _HeroStat(
                label: 'На счетах',
                value: formatMoney(snapshot.totalBalanceMinor),
              ),
              const SizedBox(width: 24),
              _HeroStat(
                label: 'Доходы',
                value: '+${formatMoney(snapshot.monthIncomeMinor)}',
                tint: const Color(0xFF9EF0B5),
              ),
              const SizedBox(width: 24),
              _HeroStat(
                label: 'Расходы',
                value: '-${formatMoney(snapshot.monthExpenseMinor)}',
                tint: const Color(0xFFFFC2C2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value, this.tint});

  final String label;
  final String value;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 11.5),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: tint ?? const Color(0xFFFFFFFF),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RemindersBlock extends StatelessWidget {
  const _RemindersBlock({required this.reminders, required this.onPaymentTap});

  final List<SmartReminder> reminders;
  final void Function(String paymentId) onPaymentTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        for (final reminder in reminders) ...[
          AppCard(
            padding: const EdgeInsets.all(14),
            color: _tint(colors, reminder.severity),
            onTap: reminder.paymentId == null
                ? null
                : () => onPaymentTap(reminder.paymentId!),
            child: Row(
              children: [
                Icon(
                  _icon(reminder.kind),
                  color: _color(colors, reminder.severity),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reminder.message,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                if (reminder.paymentId != null)
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 15,
                    color: colors.tertiaryLabel,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  static IconData _icon(SmartReminderKind kind) => switch (kind) {
    SmartReminderKind.recurringPayment => CupertinoIcons.calendar_badge_minus,
    SmartReminderKind.budgetOverload => CupertinoIcons.exclamationmark_circle,
    SmartReminderKind.goalAtRisk => CupertinoIcons.compass,
    SmartReminderKind.overdueTasks => CupertinoIcons.clock,
  };

  static Color _color(AppColors colors, SmartReminderSeverity severity) =>
      switch (severity) {
        SmartReminderSeverity.critical => colors.red,
        SmartReminderSeverity.warning => colors.orange,
        SmartReminderSeverity.info => colors.accent,
      };

  static Color _tint(AppColors colors, SmartReminderSeverity severity) =>
      switch (severity) {
        SmartReminderSeverity.critical => colors.red.withValues(alpha: 0.09),
        SmartReminderSeverity.warning => colors.orange.withValues(alpha: 0.1),
        SmartReminderSeverity.info => colors.accent.withValues(alpha: 0.08),
      };
}

class _TodayTasksCard extends StatelessWidget {
  const _TodayTasksCard({
    required this.items,
    required this.overdueCount,
    required this.onTap,
    required this.onComplete,
  });

  final List<DashboardTaskItem> items;
  final int overdueCount;
  final void Function(DashboardTaskItem) onTap;
  final void Function(DashboardTaskItem) onComplete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (items.isEmpty) {
      return AppCard(
        child: Row(
          children: [
            Icon(CupertinoIcons.checkmark_seal, color: colors.green, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'На сегодня задач нет — можно выдохнуть.',
                style: TextStyle(color: colors.secondaryLabel, fontSize: 13.5),
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          if (overdueCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: Row(
                children: [
                  Icon(CupertinoIcons.clock, size: 14, color: colors.red),
                  const SizedBox(width: 6),
                  Text(
                    'Просрочено: $overdueCount',
                    style: TextStyle(fontSize: 12, color: colors.red),
                  ),
                ],
              ),
            ),
          for (final item in items)
            _TaskRow(
              item: item,
              onTap: () => onTap(item),
              onComplete: () => onComplete(item),
            ),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.item,
    required this.onTap,
    required this.onComplete,
  });

  final DashboardTaskItem item;
  final VoidCallback onTap;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = item.task;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      pressedOpacity: 0.7,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(30, 30),
              onPressed: onComplete,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: item.isOverdue ? colors.red : colors.separator,
                    width: 1.6,
                  ),
                ),
                child: task.status == TaskStatus.inProgress
                    ? Icon(
                        CupertinoIcons.play_arrow_solid,
                        size: 12,
                        color: colors.accent,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colors.label,
                      decoration: task.status == TaskStatus.done
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (task.deadlineAt != null)
                    Text(
                      item.isOverdue
                          ? 'Просрочено'
                          : DateFormat('HH:mm', 'ru').format(task.deadlineAt!),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: item.isOverdue
                            ? colors.red
                            : colors.secondaryLabel,
                      ),
                    ),
                ],
              ),
            ),
            if (item.hasBudget) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: item.budget!.isPaid
                      ? colors.green.withValues(alpha: 0.12)
                      : colors.orange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  formatMoney(item.budget!.amountMinor),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: item.budget!.isPaid ? colors.green : colors.orange,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.minutes,
    required this.goalMinutes,
    required this.sessions,
    required this.streak,
    required this.progress,
    this.onPlay,
    this.onTap,
  });

  final int minutes;
  final int goalMinutes;
  final int sessions;
  final int streak;
  final double progress;
  final VoidCallback? onPlay;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.timer, size: 18, color: colors.purple),
              const SizedBox(width: 8),
              Text(
                'Фокус',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ),
              const Spacer(),
              if (onPlay != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(28, 28),
                  onPressed: onPlay,
                  child: Icon(
                    CupertinoIcons.play_fill,
                    size: 18,
                    color: colors.purple,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$minutes мин',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colors.label,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'цель $goalMinutes мин · $sessions сессий',
            style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 6,
              color: colors.cardElevated,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress == 0 ? 0.02 : progress,
                child: Container(color: colors.purple),
              ),
            ),
          ),
          if (streak > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Серия: $streak дн.',
              style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
            ),
          ],
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.unpaidCount,
    required this.unpaidMinor,
    required this.onTap,
  });

  final int unpaidCount;
  final int unpaidMinor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.money_dollar_circle,
                size: 18,
                color: colors.orange,
              ),
              const SizedBox(width: 8),
              Text(
                'Бюджет',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            formatMoney(unpaidMinor),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colors.label,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unpaidCount == 0
                ? 'всё оплачено'
                : 'не оплачено задач: $unpaidCount',
            style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Открыть',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 12,
                color: colors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _paymentDueLabel(DashboardPaymentItem payment) {
  final days = payment.daysUntilDue;
  if (payment.isOverdue || days < 0) {
    final overdueDays = days < 0 ? -days : 1;
    return 'Просрочено на $overdueDays дн.';
  }
  if (days == 0) return 'Сегодня';
  if (days == 1) return 'Завтра';
  return 'через $days дн.';
}

Color _paymentStatusColor(DashboardPaymentItem payment, AppColors colors) {
  final days = payment.daysUntilDue;
  if (payment.isOverdue || days < 0) return colors.red;
  if (days <= 7) return colors.orange;
  return colors.accent;
}

class _PaymentsCard extends StatelessWidget {
  const _PaymentsCard({required this.payments, required this.onPay});

  final List<DashboardPaymentItem> payments;
  final void Function(DashboardPaymentItem) onPay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final payment in payments)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    (payment.isOverdue || payment.daysUntilDue < 0)
                        ? CupertinoIcons.exclamationmark_circle
                        : CupertinoIcons.calendar,
                    size: 19,
                    color: _paymentStatusColor(payment, colors),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payment.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${formatMoney(payment.amountMinor)} · '
                          '${DateFormat('d MMM', 'ru').format(payment.dueDate)} · '
                          '${_paymentDueLabel(payment)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _paymentStatusColor(payment, colors),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                    onPressed: () => onPay(payment),
                    child: Text(
                      'Оплатить',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard({required this.goals}) : onTap = null;

  final List<DashboardGoalItem> goals;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (goals.isEmpty) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            Icon(CupertinoIcons.compass, color: colors.accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Поставьте первую цель — финансовую или по задачам.',
                style: TextStyle(color: colors.secondaryLabel, fontSize: 13.5),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 15,
              color: colors.tertiaryLabel,
            ),
          ],
        ),
      );
    }

    return AppCard(
      onTap: onTap,
      child: Column(
        children: [
          for (var i = 0; i < goals.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Container(height: 0.5, color: colors.separator),
              ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              goals[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (goals[i].atRisk) ...[
                            const SizedBox(width: 6),
                            Icon(
                              CupertinoIcons.exclamationmark_triangle,
                              size: 13,
                              color: colors.orange,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        goals[i].subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          height: 5,
                          color: colors.cardElevated,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: goals[i].progress == 0
                                ? 0.02
                                : goals[i].progress,
                            child: Container(
                              color: goals[i].atRisk
                                  ? colors.orange
                                  : colors.green,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${(goals[i].progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeeklyReviewCard extends StatelessWidget {
  const _WeeklyReviewCard({
    required this.weekIncomeMinor,
    required this.weekExpenseMinor,
    required this.activeTasksCount,
  });

  final int weekIncomeMinor;
  final int weekExpenseMinor;
  final int activeTasksCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Обзор недели',
            style: TextStyle(fontWeight: FontWeight.w600, color: colors.label),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Доходы',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '+${formatMoney(weekIncomeMinor)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Расходы',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '-${formatMoney(weekExpenseMinor)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Активные',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeTasksCount задач',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.label,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SafeReserveCard extends StatelessWidget {
  const _SafeReserveCard({
    required this.freeBalanceMinor,
    required this.plannedIncomeMinor,
    required this.plannedExpenseMinor,
    required this.avgDailyExpenseMinor,
  });

  final int freeBalanceMinor;
  final int plannedIncomeMinor;
  final int plannedExpenseMinor;
  final int avgDailyExpenseMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final safeBalance =
        freeBalanceMinor + plannedIncomeMinor - plannedExpenseMinor;
    final rawDays = avgDailyExpenseMinor <= 0
        ? 999
        : (safeBalance / avgDailyExpenseMinor).floor();
    final days = rawDays < 0 ? 0 : rawDays;
    final tint = days >= 30
        ? colors.green
        : (days >= 7 ? colors.accent : colors.red);
    return AppCard(
      child: Row(
        children: [
          Icon(CupertinoIcons.shield, color: tint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Безопасный запас',
                  style: TextStyle(
                    color: colors.secondaryLabel,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  days >= 999 ? 'более года' : '$days дней',
                  style: TextStyle(
                    color: colors.label,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatMoney(safeBalance),
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
