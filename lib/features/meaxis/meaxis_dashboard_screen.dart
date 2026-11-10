import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/calculators/free_balance_calculator.dart';
import '../../core/calculators/money_scope.dart';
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
import 'unified_goals_screen.dart';

class MeAxisDashboardScreen extends StatefulWidget {
  const MeAxisDashboardScreen({super.key});

  @override
  State<MeAxisDashboardScreen> createState() => _MeAxisDashboardScreenState();
}

class _MeAxisDashboardScreenState extends State<MeAxisDashboardScreen> {
  final _taskController = TextEditingController();
  List<FinancialTask> _financialTasks =  [];
  List<UnifiedGoal> _unifiedGoals =  [];
  List<SmartReminder> _reminders =  [];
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
        return AppLocalizations.of(context)!.commonFinish;
      case SyncStatus.syncing:
        return AppLocalizations.of(context)!.dashboardSyncing;
      case SyncStatus.success:
        return AppLocalizations.of(context)!.commonSuccess;
      case SyncStatus.offline:
        return AppLocalizations.of(context)!.dashboardOffline;
      case SyncStatus.error:
        return AppLocalizations.of(context)!.commonError;
      case SyncStatus.unauthenticated:
        return AppLocalizations.of(context)!.dashboardLocalMode;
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
        .push(CupertinoPageRoute(builder: (_) =>  HistoryScreen()));
  }

  Future<void> _openBudget() async {
    await Navigator.of(context)
        .push(CupertinoPageRoute(builder: (_) =>  FinancialTasksScreen()));
    await _load();
  }

  Future<void> _openGoals() async {
    await Navigator.of(context)
        .push(CupertinoPageRoute(builder: (_) =>  UnifiedGoalsScreen()));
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
            .push(CupertinoPageRoute(builder: (_) =>  TodayScreen()));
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
        title:  Text(AppLocalizations.of(context)!.dashboardNewTask),
        content: Padding(
          padding:  EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: _taskController,
            autofocus: true,
            placeholder: AppLocalizations.of(context)!.dashboardWhatToDo,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child:  Text(AppLocalizations.of(context)!.commonCancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext).pop(_taskController.text),
            child:  Text(AppLocalizations.of(context)!.commonAdd),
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
    final parsed =  TaskPhraseParser().parse(value);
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
      return  CupertinoPageScaffold(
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

    final now = DateTime.now();
    final cutoff = now.add( Duration(days: 30));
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

    final hasUrgent =
        _missedReminders > 0 ||
        snapshot.overduePayments.isNotEmpty ||
        snapshot.overdueTasks.isNotEmpty;

    // Calculate mandatory expenses for survival mode banner
    final monthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: finance.planItems,
    );
    final mandatoryExpensesMinor = planData.mandatory;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            _Header(onAddTask: _quickAddTask, onQuickEntry: _openQuickEntry),
             SizedBox(height: AppSpacing.lg),
            if (simple) ...[
              _SimpleModeNotice(),
               SizedBox(height: AppSpacing.md),
            ],
            if (hasUrgent) ...[
              _UrgentActionsHub(
                missedReminders: _missedReminders,
                overduePayments: snapshot.overduePayments,
                overdueTasks: snapshot.overdueTasks,
                onPay: _payRecurring,
                onCompleteTask: _completeTask,
                onOpenTask: _openTask,
                onOpenMissedReminders: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) =>  MissedRemindersScreen(),
                  ),
                ),
              ),
               SizedBox(height: AppSpacing.md),
            ],
            if (snapshot.isSurvivalMode) ...[
              _SurvivalModeBanner(
                freeBalanceMinor: snapshot.freeBalanceMinor,
                mandatoryExpensesMinor: mandatoryExpensesMinor,
              ),
               SizedBox(height: AppSpacing.md),
            ],
            _FreeBalanceCard(
              snapshot: snapshot,
              reserveDays: _reserveDays(
                freeBalanceMinor: snapshot.freeBalanceMinor,
                plannedIncomeMinor: upcomingRecurringIncome,
                plannedExpenseMinor: upcomingRecurringExpense,
                avgDailyExpenseMinor: avgDailyExpense,
              ),
              reserveBalanceMinor:
                  snapshot.freeBalanceMinor +
                  upcomingRecurringIncome -
                  upcomingRecurringExpense,
              canSpendPerDayMinor: snapshot.canSpendPerDayMinor,
              onOpenBudget: _openBudget,
            ),
            if (context.watch<FinanceStore>().isFamilyMode) ...[
               SizedBox(height: AppSpacing.md),
               _PotPersonalCard(),
               SizedBox(height: AppSpacing.sm),
               _MembersSpendCard(),
            ],
            if (snapshot.reminders.isNotEmpty) ...[
               SizedBox(height: AppSpacing.md),
              _RemindersBlock(
                reminders: snapshot.reminders.take(2).toList(),
                onPaymentTap: (paymentId) {
                  final payment = snapshot.upcomingPayments
                      .where((p) => p.id == paymentId)
                      .firstOrNull;
                  if (payment != null) _payRecurring(payment);
                },
              ),
            ],
             SizedBox(height: AppSpacing.xl),
            SectionLabel(
              AppLocalizations.of(context)!.today,
              padding:  EdgeInsets.fromLTRB(
                AppSpacing.xs,
                0,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
            ),
            _TodayTasksCard(
              items: snapshot.todayTasks.take(5).toList(),
              overdueCount: snapshot.overdueCount,
              onTap: _openTask,
              onComplete: _completeTask,
            ),
             SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FocusCard(
                    minutes: snapshot.focusMinutesToday,
                    goalMinutes: snapshot.focusGoalMinutes,
                    sessions: snapshot.focusSessionsToday,
                    streak: snapshot.focusStreakDays,
                    progress: snapshot.focusProgress,
                    onPlay: _busy ? null : () => _startFocusTaskTimer(),
                    onTap: _openHistory,
                  ),
                ),
                 SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _BudgetCard(
                    unpaidCount: snapshot.unpaidBudgetCount,
                    unpaidMinor: snapshot.unpaidBudgetMinor,
                    onTap: _openBudget,
                  ),
                ),
              ],
            ),
            if (snapshot.upcomingPayments.isNotEmpty) ...[
               SizedBox(height: AppSpacing.xl),
              SectionLabel(
                AppLocalizations.of(context)!.dashboardPayments,
                padding:  EdgeInsets.fromLTRB(
                  AppSpacing.xs,
                  0,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
              ),
              _PaymentsCard(
                payments: snapshot.upcomingPayments.take(3).toList(),
                onPay: _payRecurring,
              ),
            ],
             SizedBox(height: AppSpacing.xl),
            SectionLabel(
              AppLocalizations.of(context)!.dashboardGoals,
              padding:  EdgeInsets.fromLTRB(
                AppSpacing.xs,
                0,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
            ),
            _GoalsCard(
              goals: snapshot.goals.take(3).toList(),
              onTap: _openGoals,
              onTogglePause: (goalId, isPaused) async {
                final finance = context.read<FinanceStore>();
                final goal = finance.goals.firstWhere((g) => g.id == goalId);
                await finance.updateGoal(goal.copyWith(isPaused: isPaused));
                await _load();
              },
            ),
             SizedBox(height: AppSpacing.xl),
            _ServiceStrip(
              syncLabel: _syncStatusLabel(_syncStatus),
              lastSyncedAt: _lastSyncedAt,
              backupCount: _autoBackupCount,
              backupLatest: _autoBackupLatest,
              busy: _busy,
              onSync: _syncNow,
              onBackupRefresh: () async {
                final status = await AutoBackupService.status();
                if (!mounted) return;
                setState(() {
                  _autoBackupCount = status.count;
                  _autoBackupLatest = status.latest;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  int _reserveDays({
    required int freeBalanceMinor,
    required int plannedIncomeMinor,
    required int plannedExpenseMinor,
    required int avgDailyExpenseMinor,
  }) {
    final safeBalance =
        freeBalanceMinor + plannedIncomeMinor - plannedExpenseMinor;
    final rawDays = avgDailyExpenseMinor <= 0
        ? 999
        : (safeBalance / avgDailyExpenseMinor).floor();
    return rawDays < 0 ? 0 : rawDays;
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
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: TextStyle(
                  fontSize: AppText.footnote,
                  fontWeight: FontWeight.w500,
                  color: colors.secondaryLabel,
                ),
              ),
               SizedBox(height: 1),
              Text(
                'MeAxis',
                style: TextStyle(
                  fontSize: AppText.largeTitle,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: colors.label,
                ),
              ),
            ],
          ),
        ),
        _HeaderAction(
          icon: CupertinoIcons.money_rubl_circle,
          tint: colors.green,
          onPressed: onQuickEntry,
          semanticLabel: AppLocalizations.of(context)!.dashboardQuickOp,
        ),
         SizedBox(width: AppSpacing.sm),
        _HeaderAction(
          icon: CupertinoIcons.add,
          tint: colors.accent,
          filled: true,
          onPressed: onAddTask,
          semanticLabel: AppLocalizations.of(context)!.dashboardNewTask,
        ),
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.tint,
    required this.onPressed,
    required this.semanticLabel,
    this.filled = false,
  });

  final IconData icon;
  final Color tint;
  final VoidCallback onPressed;
  final String semanticLabel;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize:  Size(42, 42),
        onPressed: onPressed,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: filled ? tint : colors.card,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Icon(
            icon,
            size: 20,
            color: filled ?  Color(0xFFFFFFFF) : tint,
          ),
        ),
      ),
    );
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
          Icon(
            CupertinoIcons.eye,
            size: 15,
            color: colors.secondaryLabel,
          ),
           SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.dashboardSimpleModeHint,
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
        AppChip(
          label: overduePayments.length > 1
              ? AppLocalizations.of(context)!.dashboardPayMany(
                  overduePayments.length,
                )
              : AppLocalizations.of(context)!.dashboardPayOne(payment.title),
          icon: CupertinoIcons.creditcard,
          color: colors.red,
          onTap: () => onPay(payment),
        ),
      );
    }
    if (task != null) {
      chips.add(
        AppChip(
          label: overdueTasks.length > 1
              ? AppLocalizations.of(context)!.dashboardDoMany(
                  overdueTasks.length,
                )
              : AppLocalizations.of(context)!.dashboardDoOne(task.task.title),
          icon: CupertinoIcons.checkmark_circle,
          color: colors.orange,
          onTap: () => onCompleteTask(task),
        ),
      );
    }
    if (missedReminders > 0) {
      chips.add(
        AppChip(
          label: AppLocalizations.of(context)!.dashboardSkippedMissed(missedReminders.toString()),
          icon: CupertinoIcons.bell,
          color: colors.purple,
          onTap: onOpenMissedReminders,
        ),
      );
    }

    final total =
        overduePayments.length +
        overdueTasks.length +
        (missedReminders > 0 ? 1 : 0);

    return AppCard(
      padding:  EdgeInsets.fromLTRB(14, 12, 14, 12),
      color: colors.tint(colors.red, 0.06),
      border: Border.all(color: colors.tint(colors.red, 0.16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                size: 15,
                color: colors.red,
              ),
               SizedBox(width: 6),
              Text(
                AppLocalizations.of(context)!.dashboardNeedsAttention,
                style: TextStyle(
                  fontSize: AppText.subhead,
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ),
               SizedBox(width: 6),
              Pill('$total', color: colors.red),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: chips),
        ],
      ),
    );
  }
}

/// Survival mode banner — shown when free balance < mandatory expenses until month end.
class _SurvivalModeBanner extends StatelessWidget {
  const _SurvivalModeBanner({
    required this.freeBalanceMinor,
    required this.mandatoryExpensesMinor,
  });

  final int freeBalanceMinor;
  final int mandatoryExpensesMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shortfall = mandatoryExpensesMinor - freeBalanceMinor;
    return AppCard(
      padding:  EdgeInsets.fromLTRB(14, 12, 14, 12),
      color: colors.tint(colors.red, 0.08),
      border: Border.all(color: colors.tint(colors.red, 0.2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_octagon_fill,
                size: 16,
                color: colors.red,
              ),
               SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.dashboardSurvivalMode,
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    fontWeight: FontWeight.w600,
                    color: colors.red,
                  ),
                ),
              ),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          Text(
            AppLocalizations.of(context)!.dashboardShortfall(
              formatMoney(freeBalanceMinor),
              formatMoney(mandatoryExpensesMinor),
              formatMoney(shortfall),
            ),
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.secondaryLabel,
            ),
          ),
           SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: AppLocalizations.of(context)!.dashboardOpenBudget,
                  icon: CupertinoIcons.list_bullet,
                  onPressed: () {
                    // Navigate to budget screen
                    Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) =>
                             FinancialTasksScreen(),
                      ),
                    );
                  },
                ),
              ),
               SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: AppLocalizations.of(context)!.dashboardQuickIncome,
                  icon: CupertinoIcons.plus_circle,
                  onPressed: () {
                    Navigator.of(context).pop();
                    QuickEntrySheet.show(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FreeBalanceCard extends StatelessWidget {
  const _FreeBalanceCard({
    required this.snapshot,
    required this.reserveDays,
    required this.reserveBalanceMinor,
    required this.canSpendPerDayMinor,
    required this.onOpenBudget,
  });

  final DashboardSnapshot snapshot;
  final int reserveDays;
  final int reserveBalanceMinor;
  final int canSpendPerDayMinor;
  final VoidCallback onOpenBudget;

  @override
  Widget build(BuildContext context) {
    final reserveTint = reserveDays >= 30
        ?  Color(0xFF9EF0B5)
        : (reserveDays >= 7 ?  Color(0xFFFFE0A3) :  Color(0xFFFFC2C2));

    return Container(
      padding:  EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        gradient:  LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F6BFF), Color(0xFF1B3AA8)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
               Expanded(
                child: Text(
                  AppLocalizations.of(context)!.dashboardFreeUntilEom,
                  style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
                ),
              ),
              Container(
                padding:  EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:  Color(0x1FFFFFFF),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.shield_fill,
                      size: 10,
                      color: reserveTint,
                    ),
                     SizedBox(width: 4),
                    Text(
                      reserveDays >= 999
                           ? AppLocalizations.of(context)!.dashboardReserveMoreThanYear
                           : AppLocalizations.of(context)!.dashboardReserveDays(
                               reserveDays.toString(),
                             ),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: reserveTint,
                      ),
                    ),
                    if (canSpendPerDayMinor > 0)
                      Padding(
                        padding:  EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.attach_money,
                              size: 10,
                              color: Colors.green,
                            ),
                             SizedBox(width: 4),
                            Text(
                              AppLocalizations.of(context)!.dashboardPerDay(formatMoney(canSpendPerDayMinor).trim()),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          Text(
            formatMoney(snapshot.freeBalanceMinor),
            style:  TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: AppSpacing.md),
          Container(height: 0.5, color:  Color(0x26FFFFFF)),
           SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _HeroStat(
                label: AppLocalizations.of(context)!.dashboardOnAccounts,
                value: formatMoney(snapshot.totalBalanceMinor),
              ),
               SizedBox(width: AppSpacing.xl),
              _HeroStat(
                label: AppLocalizations.of(context)!.dashboardIncomeLabel,
                value: '+${formatMoney(snapshot.monthIncomeMinor)}',
                tint:  Color(0xFF9EF0B5),
              ),
               SizedBox(width: AppSpacing.xl),
              _HeroStat(
                label: AppLocalizations.of(context)!.dashboardExpenseLabel,
                value: '-${formatMoney(snapshot.monthExpenseMinor)}',
                tint:  Color(0xFFFFC2C2),
              ),
            ],
          ),
           SizedBox(height: AppSpacing.md),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize:  Size(0, 32),
            onPressed: onOpenBudget,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(context)!.dashboardReserveAmount(
                     formatMoney(reserveBalanceMinor),
                   ),
                  style:  TextStyle(
                    fontSize: AppText.caption,
                    color: Color(0xAAFFFFFF),
                  ),
                ),
                 SizedBox(width: 3),
                 Icon(
                  CupertinoIcons.chevron_forward,
                  size: 11,
                  color: Color(0xAAFFFFFF),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Котёл / Личное»: общие и личные деньги отдельно, без смены сумм выше.
class _PotPersonalCard extends StatelessWidget {
  const _PotPersonalCard();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final settings = context.watch<SettingsController>();
    final colors = context.colors;
    final now = DateTime.now();
    final showPersonal = store.hasPersonalMoney && store.activeMember != null;
    final pot = store.totalBalanceMinorFor(MoneyScope.shared);
    final potMonth = store.monthTotalsFor(now, MoneyScope.shared);
    final personal = store.totalBalanceMinorFor(MoneyScope.personal);
    final personalMonth = store.monthTotalsFor(now, MoneyScope.personal);

    Widget column(String title, int balance, int spent, MoneyScope scope) {
      final selected = settings.moneyScope == scope;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => settings.setMoneyScope(selected ? MoneyScope.all : scope),
          child: Container(
            padding:  EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: selected
                  ? colors.tint(colors.accent, 0.12)
                  : colors.cardElevated,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
                ),
                 SizedBox(height: 2),
                Text(
                  formatMoney(balance),
                  style: TextStyle(
                    color: colors.label,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                 SizedBox(height: 2),
                Text(
                  AppLocalizations.of(context)!.dashboardMonthlySpend(formatMoney(spent)),
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppCard(
      child: Row(
        children: [
          column(AppLocalizations.of(context)!.dashboardReserveWord, pot, potMonth.expense, MoneyScope.shared),
          if (showPersonal) ...[
             SizedBox(width: AppSpacing.sm),
            column(AppLocalizations.of(context)!.dashboardPersonal, personal, personalMonth.expense, MoneyScope.personal),
          ],
        ],
      ),
    );
  }
}

/// Расход каждого участника за текущий месяц — «кто сколько потратил».
class _MembersSpendCard extends StatelessWidget {
  const _MembersSpendCard();

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceStore>();
    final colors = context.colors;
    final members = finance.activeMembers;
    if (members.length < 2) return  SizedBox.shrink();

    final now = DateTime.now();
    final from = DateTime(now.year, now.month);
    final to = DateTime(now.year, now.month + 1);

    return AppCard(
      padding:  EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.person_2, size: 15, color: colors.accent),
               SizedBox(width: 5),
              Text(
                AppLocalizations.of(context)!.dashboardExpenseThisMonth,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          for (final member in members)
            Padding(
              padding:  EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      member.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.footnote,
                        color: colors.label,
                      ),
                    ),
                  ),
                   SizedBox(width: AppSpacing.sm),
                  Text(
                    formatMoney(
                      finance.expensesForMember(from, to, member.id),
                    ),
                    style: TextStyle(
                      fontSize: AppText.footnote,
                      fontWeight: FontWeight.w600,
                      color: colors.label,
                      fontFeatures:  [FontFeature.tabularFigures()],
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

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value, this.tint});

  final String label;
  final String value;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:  TextStyle(color: Color(0x99FFFFFF), fontSize: 11),
          ),
           SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tint ??  Color(0xFFFFFFFF),
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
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
            padding:  EdgeInsets.fromLTRB(12, 10, 12, 10),
            color: _tint(colors, reminder.severity),
            onTap: reminder.paymentId == null
                ? null
                : () => onPaymentTap(reminder.paymentId!),
            child: Row(
              children: [
                Icon(
                  _icon(reminder.kind),
                  color: _color(colors, reminder.severity),
                  size: 19,
                ),
                 SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppText.subhead,
                          fontWeight: FontWeight.w600,
                          color: colors.label,
                        ),
                      ),
                       SizedBox(height: 1),
                      Text(
                        reminder.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppText.caption,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                if (reminder.paymentId != null)
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 14,
                    color: colors.tertiaryLabel,
                  ),
              ],
            ),
          ),
           SizedBox(height: AppSpacing.sm),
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
        SmartReminderSeverity.critical => colors.tint(colors.red, 0.08),
        SmartReminderSeverity.warning => colors.tint(colors.orange, 0.09),
        SmartReminderSeverity.info => colors.tint(colors.accent, 0.07),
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
        padding:  EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Icon(CupertinoIcons.checkmark_seal, color: colors.green, size: 20),
             SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.dashboardNoTasksToday,
                style: TextStyle(
                  fontSize: AppText.subhead,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding:  EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Column(
        children: [
          if (overdueCount > 0)
            Padding(
              padding:  EdgeInsets.fromLTRB(14, 8, 14, 2),
              child: Row(
                children: [
                  Icon(CupertinoIcons.clock, size: 13, color: colors.red),
                   SizedBox(width: 5),
                  Text(
                    AppLocalizations.of(context)!.dashboardOverdueCount(overdueCount.toString()),
                    style: TextStyle(
                      fontSize: AppText.caption,
                      fontWeight: FontWeight.w500,
                      color: colors.red,
                    ),
                  ),
                ],
              ),
            ),
          for (var i = 0; i < items.length; i++)
            _TaskRow(
              item: items[i],
              showDivider: i < items.length - 1,
              onTap: () => onTap(items[i]),
              onComplete: () => onComplete(items[i]),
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
    this.showDivider = false,
  });

  final DashboardTaskItem item;
  final VoidCallback onTap;
  final VoidCallback onComplete;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = item.task;
    return Column(
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          pressedOpacity: 0.7,
          onPressed: onTap,
          child: Padding(
            padding:  EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 9,
            ),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: AppLocalizations.of(context)!.dashboardMarkDone(task.title),
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize:  Size(28, 28),
                    onPressed: onComplete,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: item.isOverdue
                              ? colors.red
                              : colors.tertiaryLabel,
                          width: 1.5,
                        ),
                      ),
                      child: task.status == TaskStatus.inProgress
                          ? Icon(
                              CupertinoIcons.play_arrow_solid,
                              size: 11,
                              color: colors.accent,
                            )
                          : null,
                    ),
                  ),
                ),
                 SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: colors.label,
                          letterSpacing: -0.1,
                          decoration: task.status == TaskStatus.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (task.deadlineAt != null) ...[
                         SizedBox(height: 1),
                        Text(
                          item.isOverdue
                              ? AppLocalizations.of(context)!.dashboardOverdue
                              : DateFormat('HH:mm', 'ru').format(
                                  task.deadlineAt!,
                                ),
                          style: TextStyle(
                            fontSize: 11,
                            color: item.isOverdue
                                ? colors.red
                                : colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (item.hasBudget) ...[
                   SizedBox(width: AppSpacing.sm),
                  Pill(
                    formatMoney(item.budget!.amountMinor),
                    color: item.budget!.isPaid ? colors.green : colors.orange,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showDivider)  Hairline(indent: 46),
      ],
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
      padding:  EdgeInsets.fromLTRB(14, 12, 14, 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.timer, size: 15, color: colors.purple),
               SizedBox(width: 5),
              Text(
                AppLocalizations.of(context)!.dashboardFocus,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
               Spacer(),
              if (onPlay != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize:  Size(26, 26),
                  onPressed: onPlay,
                  child: Icon(
                    CupertinoIcons.play_circle_fill,
                    size: 20,
                    color: colors.purple,
                  ),
                ),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          Text(
            AppLocalizations.of(context)!.dashboardMinutesMin(minutes.toString()),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: colors.label,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: 1),
          Text(
            AppLocalizations.of(context)!.dashboardGoalSessions(
               goalMinutes.toString(),
               sessions.toString(),
             ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: AppText.caption, color: colors.secondaryLabel),
          ),
           SizedBox(height: AppSpacing.sm),
          ProgressBar(value: progress, color: colors.purple, height: 4),
          if (streak > 0) ...[
             SizedBox(height: AppSpacing.xs),
            Text(
              AppLocalizations.of(context)!.dashboardStreakDays(streak.toString()),
              style: TextStyle(
                fontSize: AppText.caption,
                color: colors.secondaryLabel,
              ),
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
      padding:  EdgeInsets.fromLTRB(14, 12, 14, 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.money_dollar_circle,
                size: 15,
                color: colors.orange,
              ),
               SizedBox(width: 5),
              Text(
                AppLocalizations.of(context)!.dashboardBudget,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
               Spacer(),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 13,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
           SizedBox(height: AppSpacing.sm),
          Text(
            formatMoney(unpaidMinor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: colors.label,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: 1),
          Text(
             unpaidCount == 0 ? AppLocalizations.of(context)!.dashboardAllPaid : AppLocalizations.of(context)!.dashboardUnpaidLabel(unpaidCount.toString()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: AppText.caption, color: colors.secondaryLabel),
          ),
           SizedBox(height: AppSpacing.sm),
          ProgressBar(
            value: unpaidCount == 0 ? 1 : 0.35,
            color: unpaidCount == 0 ? colors.green : colors.orange,
            height: 4,
          ),
        ],
      ),
    );
  }
}

String _paymentDueLabel(BuildContext context, DashboardPaymentItem payment) {
  final l10n = AppLocalizations.of(context)!;
  final days = payment.daysUntilDue;
  if (payment.isOverdue || days < 0) {
    final overdueDays = days < 0 ? -days : 1;
    return l10n.dashboardOverdueDays(overdueDays.toString());
  }
  if (days == 0) return l10n.dashboardDueToday;
  if (days == 1) return l10n.dashboardDueTomorrow;
  return l10n.dashboardDueInDays(days);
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
      padding:  EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Column(
        children: [
          for (var i = 0; i < payments.length; i++) ...[
            Padding(
              padding:  EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 9,
              ),
              child: Row(
                children: [
                  Icon(
                    (payments[i].isOverdue || payments[i].daysUntilDue < 0)
                        ? CupertinoIcons.exclamationmark_circle
                        : CupertinoIcons.calendar,
                    size: 17,
                    color: _paymentStatusColor(payments[i], colors),
                  ),
                   SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payments[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:  TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                         SizedBox(height: 1),
                        Text(
                          '${formatMoney(payments[i].amountMinor)} · '
                          '${DateFormat('d MMM', 'ru').format(payments[i].dueDate)} · '
                          '${_paymentDueLabel(context, payments[i])}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: _paymentStatusColor(payments[i], colors),
                          ),
                        ),
                      ],
                    ),
                  ),
                   SizedBox(width: AppSpacing.sm),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize:  Size(0, 32),
                    onPressed: () => onPay(payments[i]),
                    child: Container(
                      padding:  EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.tint(colors.accent, 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.dashboardPayButton,
                        style: TextStyle(
                          fontSize: AppText.caption,
                          fontWeight: FontWeight.w600,
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < payments.length - 1)  Hairline(indent: 41),
          ],
        ],
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard({
    required this.goals,
    this.onTap,
    this.onTogglePause,
  });

  final List<DashboardGoalItem> goals;
  final VoidCallback? onTap;
  final void Function(String goalId, bool isPaused)? onTogglePause;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (goals.isEmpty) {
      return AppCard(
        padding:  EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: onTap,
        child: Row(
          children: [
            Icon(CupertinoIcons.compass, color: colors.accent, size: 20),
             SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.dashboardCreateFirstGoal,
                style: TextStyle(
                  fontSize: AppText.subhead,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 14,
              color: colors.tertiaryLabel,
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding:  EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      onTap: onTap,
      child: Column(
        children: [
          for (var i = 0; i < goals.length; i++) ...[
            Padding(
              padding:  EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 9,
              ),
              child: Row(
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
                                style:  TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (goals[i].atRisk) ...[
                               SizedBox(width: 5),
                              Icon(
                                CupertinoIcons.exclamationmark_triangle,
                                size: 12,
                                color: colors.orange,
                              ),
                            ],
                            if (goals[i].isPaused) ...[
                               SizedBox(width: 5),
                              Icon(
                                CupertinoIcons.pause_fill,
                                size: 12,
                                color: colors.secondaryLabel,
                              ),
                            ],
                          ],
                        ),
                         SizedBox(height: 1),
                        Text(
                          goals[i].subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: colors.secondaryLabel,
                          ),
                        ),
                         SizedBox(height: 5),
                        ProgressBar(
                          value: goals[i].progress,
                          color: goals[i].atRisk
                              ? colors.orange
                              : (goals[i].isPaused ? colors.secondaryLabel : colors.green),
                          height: 4,
                        ),
                      ],
                    ),
                  ),
                   SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(goals[i].progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: AppText.caption,
                          fontWeight: FontWeight.w600,
                          color: colors.secondaryLabel,
                          fontFeatures:  [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (onTogglePause != null) ...[
                         SizedBox(height: 4),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize:  Size(28, 28),
                          onPressed: () => onTogglePause!(goals[i].id, !goals[i].isPaused),
                          child: Icon(
                            goals[i].isPaused
                                ? CupertinoIcons.play_circle
                                : CupertinoIcons.pause_circle,
                            size: 20,
                            color: goals[i].isPaused ? colors.green : colors.orange,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (i < goals.length - 1)  Hairline(indent: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

/// Compact footer with sync/backup state: one row instead of two tall cards.
class _ServiceStrip extends StatelessWidget {
  const _ServiceStrip({
    required this.syncLabel,
    required this.lastSyncedAt,
    required this.backupCount,
    required this.backupLatest,
    required this.busy,
    required this.onSync,
    required this.onBackupRefresh,
  });

  final String syncLabel;
  final DateTime? lastSyncedAt;
  final int backupCount;
  final DateTime? backupLatest;
  final bool busy;
  final VoidCallback onSync;
  final VoidCallback onBackupRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final syncTime = lastSyncedAt == null
        ? AppLocalizations.of(context)!.dashboardNoData
        : DateFormat('dd.MM HH:mm').format(lastSyncedAt!);
    final backupTime = backupLatest == null
        ? AppLocalizations.of(context)!.dashboardNoData
        : DateFormat('dd.MM HH:mm').format(backupLatest!);

    return Row(
      children: [
        Expanded(
          child: _ServiceChip(
            icon: CupertinoIcons.arrow_2_circlepath,
            tint: colors.accent,
            label: busy ? AppLocalizations.of(context)!.dashboardSyncing : syncLabel,
            value: syncTime,
            onTap: busy ? null : onSync,
          ),
        ),
         SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _ServiceChip(
            icon: CupertinoIcons.doc_on_doc,
            tint: colors.secondaryLabel,
            label: AppLocalizations.of(context)!.dashboardBackupCopies(
              backupCount.toString(),
            ),
            value: backupTime,
            onTap: onBackupRefresh,
          ),
        ),
      ],
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$label, $value',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: Container(
          padding:  EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: tint),
               SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.caption,
                        fontWeight: FontWeight.w600,
                        color: colors.label,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
