import '../../data/models/financial_task.dart';
import '../../data/models/task.dart';
import '../../data/models/unified_goal.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../calculators/free_balance_calculator.dart';
import '../budget_calculator.dart';
import '../smart_reminder_service.dart';

/// One Focus task plus its optional money budget.
class DashboardTaskItem {
  const DashboardTaskItem({required this.task, this.budget});

  final Task task;
  final FinancialTask? budget;

  bool get hasBudget => budget != null;

  bool get isOverdue =>
      task.deadlineAt != null &&
      task.status != TaskStatus.done &&
      task.deadlineAt!.isBefore(DateTime.now());

  bool get isHighPriority =>
      task.priority == TaskPriority.high ||
      task.priority == TaskPriority.urgent;
}

class DashboardPaymentItem {
  const DashboardPaymentItem({
    required this.id,
    required this.title,
    required this.amountMinor,
    required this.dueDate,
    required this.isOverdue,
  });

  final String id;
  final String title;
  final int amountMinor;
  final DateTime dueDate;
  final bool isOverdue;

  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return due.difference(today).inDays;
  }

  int get daysToDue => daysUntilDue;

  int get daysUntil => daysUntilDue;

  int get daysRemaining => daysUntilDue;

  int get daysOverdue => daysUntilDue < 0 ? -daysUntilDue : 0;
}

class DashboardGoalItem {
  const DashboardGoalItem({
    required this.id,
    required this.title,
    required this.progress,
    required this.subtitle,
    required this.atRisk,
    required this.isPaused,
  });

  final String id;
  final String title;
  final double progress;
  final String subtitle;
  final bool atRisk;
  final bool isPaused;
}

/// Everything the home screen needs, computed in one place.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.totalBalanceMinor,
    required this.freeBalanceMinor,
    required this.monthIncomeMinor,
    required this.monthExpenseMinor,
    required this.todayTasks,
    required this.overdueCount,
    required this.focusMinutesToday,
    required this.focusGoalMinutes,
    required this.focusSessionsToday,
    required this.focusStreakDays,
    required this.upcomingPayments,
    required this.unpaidBudgetCount,
    required this.unpaidBudgetMinor,
    required this.canSpendPerDayMinor,
    required this.goals,
    required this.reminders,
    required this.isSurvivalMode,
  });

  final int totalBalanceMinor;
  final int freeBalanceMinor;
  final int monthIncomeMinor;
  final int monthExpenseMinor;
  final List<DashboardTaskItem> todayTasks;
  final int overdueCount;
  final int focusMinutesToday;
  final int focusGoalMinutes;
  final int focusSessionsToday;
  final int focusStreakDays;
  final List<DashboardPaymentItem> upcomingPayments;
  final int unpaidBudgetCount;
  final int unpaidBudgetMinor;
  final int canSpendPerDayMinor;
  final List<DashboardGoalItem> goals;
  final List<SmartReminder> reminders;
  final bool isSurvivalMode;

  double get focusProgress => focusGoalMinutes <= 0
      ? 0
      : (focusMinutesToday / focusGoalMinutes).clamp(0.0, 1.0);

  int get monthNetMinor => monthIncomeMinor - monthExpenseMinor;

  bool get hasCriticalReminder =>
      reminders.any((r) => r.severity == SmartReminderSeverity.critical);

  /// Upcoming recurring payments that are already overdue (or due today-past).
  List<DashboardPaymentItem> get overduePayments => upcomingPayments
      .where((payment) => payment.isOverdue)
      .toList(growable: false);

  /// Today's tasks that are overdue.
  List<DashboardTaskItem> get overdueTasks =>
      todayTasks.where((item) => item.isOverdue).toList(growable: false);

  // Common aliases, so callers can use either naming.
  List<DashboardPaymentItem> get overdueUpcomingPayments => overduePayments;
  List<DashboardPaymentItem> get urgentPayments => overduePayments;
  List<DashboardPaymentItem> get unpaidOverduePayments => overduePayments;
  List<DashboardTaskItem> get overdueTodayTasks => overdueTasks;
  List<DashboardTaskItem> get urgentTasks => overdueTasks;

  int get overduePaymentCount => overduePayments.length;
  int get overdueTaskCount => overdueTasks.length;

  bool get hasOverduePayments => overduePayments.isNotEmpty;
  bool get hasOverdueTasks => overdueTasks.isNotEmpty;
  bool get hasOverdueActions => hasOverduePayments || hasOverdueTasks;
}

class DashboardAggregator {
  const DashboardAggregator._();

  static DashboardSnapshot build({
    required FinanceStore finance,
    required FocusStore focus,
    List<FinancialTask> financialTasks = const [],
    List<UnifiedGoal> unifiedGoals = const [],
    List<SmartReminder> reminders = const [],
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final monthKey =
        '${moment.year}-${moment.month.toString().padLeft(2, '0')}';

    final plan = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: finance.planItems,
    );
    final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: finance.totalBalanceMinor,
      expectedIncomeUntilMonthEndMinor: plan.income,
      mandatoryExpensesUntilMonthEndMinor: plan.mandatory,
    );

    var monthIncome = 0;
    var monthExpense = 0;
    for (final tx in finance.transactions) {
      if (tx.date.year != moment.year || tx.date.month != moment.month)
        continue;
      if (tx.type.name == 'income') monthIncome += tx.amountMinor;
      if (tx.type.name == 'expense') monthExpense += tx.amountMinor;
    }

    final budgetByTask = <String, FinancialTask>{};
    var unpaidBudgetCount = 0;
    var unpaidBudgetMinor = 0;
    for (final item in financialTasks) {
      if (item.taskId != null) budgetByTask[item.taskId!] = item;
      if (!item.isPaid) {
        unpaidBudgetCount++;
        unpaidBudgetMinor += item.amountMinor;
      }
    }

    final todayTasks = <DashboardTaskItem>[];
    for (final task in focus.todaysTasks()) {
      todayTasks.add(
        DashboardTaskItem(task: task, budget: budgetByTask[task.id]),
      );
    }
    // Budget-only tasks without a deadline are still useful on the home screen.
    for (final item in financialTasks) {
      if (item.isPaid || item.taskId == null) continue;
      final task = focus.taskById(item.taskId);
      if (task == null || task.status == TaskStatus.done) continue;
      if (todayTasks.any((e) => e.task.id == task.id)) continue;
      if (task.deadlineAt != null) continue;
      todayTasks.add(DashboardTaskItem(task: task, budget: item));
    }
    todayTasks.sort((a, b) {
      if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      if (a.isHighPriority != b.isHighPriority)
        return a.isHighPriority ? -1 : 1;
      final ad = a.task.deadlineAt;
      final bd = b.task.deadlineAt;
      if (ad == null && bd == null) return 0;
      if (ad == null) return 1;
      if (bd == null) return -1;
      return ad.compareTo(bd);
    });

    final horizon = moment.add(const Duration(days: 14));
    final payments = <DashboardPaymentItem>[];
    for (final payment in finance.recurringPayments) {
      if (!payment.isActive) continue;
      if (payment.nextDueDate.isAfter(horizon)) continue;
      payments.add(
        DashboardPaymentItem(
          id: payment.id,
          title: payment.title,
          amountMinor: payment.amountMinor,
          dueDate: payment.nextDueDate,
          isOverdue: payment.nextDueDate.isBefore(
            DateTime(moment.year, moment.month, moment.day),
          ),
        ),
      );
    }
    payments.sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final goals = <DashboardGoalItem>[];
    for (final goal in finance.goals) {
      final atRisk =
          goal.dueDate != null &&
          !goal.isDone &&
          goal.dueDate!.isBefore(moment.add(const Duration(days: 30))) &&
          goal.monthlyContributionMinor <=
              (goal.targetMinor - goal.currentMinor);
      goals.add(
        DashboardGoalItem(
          id: goal.id,
          title: goal.title,
          progress: goal.progress,
          subtitle: goal.dueDate == null
              ? '${_money(goal.currentMinor)} из ${_money(goal.targetMinor)}'
              : 'до ${_date(goal.dueDate!)}',
          atRisk: atRisk,
          isPaused: goal.isPaused,
        ),
      );
    }
    for (final goal in unifiedGoals) {
      final progress = goal.targetProgress ?? goal.taskProgress;
      if (progress == null) continue;
      goals.add(
        DashboardGoalItem(
          id: goal.id,
          title: goal.title,
          progress: progress.clamp(0.0, 1.0),
          subtitle: goal.deadline == null
              ? 'Общая цель'
              : 'до ${_date(goal.deadline!)}',
          atRisk:
              goal.deadline != null &&
              progress < 0.5 &&
              goal.deadline!.isBefore(moment.add(const Duration(days: 30))),
          isPaused: false,
        ),
      );
    }

    final overdue = todayTasks.where((t) => t.isOverdue).length;

    final daysInMonth = DateTime(moment.year, moment.month + 1, 0).day;
    final daysLeft = daysInMonth - moment.day + 1;
    final canSpendPerDayMinor = BudgetCalculator.canSpendPerDay(
      remainingToSpend: freeBalance,
      upcomingMandatory: 0, // Placeholder as aggregator doesn't have upcoming mandatory logic
      daysLeft: daysLeft,
    );

    final isSurvivalMode = BudgetCalculator.isSurvivalMode(
      freeBalanceMinor: freeBalance,
      mandatoryExpensesUntilMonthEndMinor: plan.mandatory,
    );

    return DashboardSnapshot(
      totalBalanceMinor: finance.totalBalanceMinor,
      freeBalanceMinor: freeBalance,
      monthIncomeMinor: monthIncome,
      monthExpenseMinor: monthExpense,
      todayTasks: todayTasks,
      overdueCount: overdue,
      focusMinutesToday: focus.minutesForDay(moment),
      focusGoalMinutes: focus.goalFor('day'),
      focusSessionsToday: focus.sessionsForDay(moment),
      focusStreakDays: focus.streakDays(),
      upcomingPayments: payments,
      unpaidBudgetCount: unpaidBudgetCount,
      unpaidBudgetMinor: unpaidBudgetMinor,
      canSpendPerDayMinor: canSpendPerDayMinor,
      goals: goals,
      // Critical first: the dashboard has little room and the most urgent
      // hint must be the one the user actually sees.
      reminders: <SmartReminder>[...reminders]
        ..sort((a, b) => a.sortWeight.compareTo(b.sortWeight)),
      isSurvivalMode: isSurvivalMode,
    );
  }

  static String _money(int minor) {
    final rubles = (minor / 100).round();
    final text = rubles.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(text[i]);
    }
    return '$buffer ₽';
  }

  static String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}.'
      '${value.month.toString().padLeft(2, '0')}.${value.year}';
}
