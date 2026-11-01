import 'package:sqflite/sqflite.dart';

import '../data/models/financial_task.dart';
import '../data/models/goal.dart';
import '../data/models/recurring_payment.dart';
import '../data/models/task.dart';
import '../data/models/transaction.dart';
import '../data/repositories/financial_task_repository.dart';
import '../state/finance_store.dart';
import '../state/focus_store.dart';
import 'utils/app_utils.dart';

/// What produced a smart reminder.
enum SmartReminderKind {
  recurringPayment,
  budgetOverload,
  goalAtRisk,
  overdueTasks,
}

enum SmartReminderSeverity { info, warning, critical }

/// A single actionable hint shown on the dashboard.
class SmartReminder {
  const SmartReminder({
    required this.id,
    required this.kind,
    required this.severity,
    required this.title,
    required this.message,
    this.paymentId,
    this.taskId,
    this.goalId,
    this.amountMinor,
    this.dueDate,
  });

  final String id;
  final SmartReminderKind kind;
  final SmartReminderSeverity severity;
  final String title;
  final String message;
  final String? paymentId;
  final String? taskId;
  final String? goalId;
  final int? amountMinor;
  final DateTime? dueDate;

  int get sortWeight => switch (severity) {
    SmartReminderSeverity.critical => 0,
    SmartReminderSeverity.warning => 1,
    SmartReminderSeverity.info => 2,
  };
}

/// Result of a SmartReminder run: the hints plus how many records were
/// created so the caller can refresh the stores only when needed.
class SmartReminderRun {
  const SmartReminderRun({
    this.reminders = const [],
    this.createdTasks = 0,
    this.createdFinancialTasks = 0,
  });

  final List<SmartReminder> reminders;
  final int createdTasks;
  final int createdFinancialTasks;

  bool get hasChanges => createdTasks > 0 || createdFinancialTasks > 0;
}

/// Connects Finance and Focus:
///
/// * a recurring payment due soon becomes a Focus task with a linked
///   FinancialTask budget row (idempotent);
/// * spending the weekly share of the monthly budget too fast raises a
///   warning;
/// * a savings goal that will miss its deadline raises a warning;
/// * overdue Focus tasks are surfaced on the dashboard.
class SmartReminderService {
  SmartReminderService(this._db, {this.window = const Duration(days: 7)});

  final Database _db;
  final Duration window;

  static const String markerPrefix = '[meaxis:rec:';

  Future<SmartReminderRun> run({
    required FinanceStore finance,
    required FocusStore focus,
    DateTime? now,
  }) async {
    final moment = now ?? DateTime.now();
    final reminders = <SmartReminder>[];
    var createdTasks = 0;
    var createdFinancialTasks = 0;

    final repo = FinancialTaskRepository(_db);

    for (final payment in finance.recurringPayments) {
      if (!payment.isActive || !payment.remind) continue;
      final due = payment.nextDueDate;
      final horizon = moment.add(window);
      if (due.isAfter(horizon)) continue;

      final overdue = due.isBefore(_startOfDay(moment));
      reminders.add(
        SmartReminder(
          id: 'rec:${payment.id}:${_dayKey(due)}',
          kind: SmartReminderKind.recurringPayment,
          severity: overdue
              ? SmartReminderSeverity.critical
              : SmartReminderSeverity.warning,
          title: overdue ? 'Платёж просрочен' : 'Скоро платёж',
          message:
              '${payment.title} — ${formatMoney(payment.amountMinor)} до ${_shortDate(due)}',
          paymentId: payment.id,
          amountMinor: payment.amountMinor,
          dueDate: due,
        ),
      );

      final marker = _paymentMarker(payment, due);
      var linked = _findTaskByMarker(focus, marker);
      if (linked == null) {
        linked = await focus.createTask(
          title: 'Оплатить: ${payment.title}',
          priority: overdue ? TaskPriority.urgent : TaskPriority.high,
          deadlineAt: DateTime(due.year, due.month, due.day, 10),
          description:
              'Платёж по графику. Сумма: ${formatMoney(payment.amountMinor)}.\n'
              'После оплаты отметьте задачу выполненной.\n$marker',
        );
        createdTasks++;
      }

      final existing = await repo.findForTask(linked.id);
      if (existing == null) {
        await repo.save(
          FinancialTask(
            id: newDeterministicId('smart-financial-task', marker),
            taskId: linked.id,
            amountMinor: payment.amountMinor,
            categoryId: payment.categoryId,
            accountId: payment.accountId,
            isPaid: false,
            createdAt: moment,
            updatedAt: moment,
          ),
        );
        createdFinancialTasks++;
      }
    }

    final budgetReminder = _weeklyBudgetReminder(finance, moment);
    if (budgetReminder != null) reminders.add(budgetReminder);

    final goalReminder = _goalAtRiskReminder(finance.goals, moment);
    if (goalReminder != null) reminders.add(goalReminder);

    final overdueCount = focus.tasks
        .where(
          (t) =>
              t.deadlineAt != null &&
              t.status != TaskStatus.done &&
              t.deadlineAt!.isBefore(_startOfDay(moment)),
        )
        .length;
    if (overdueCount > 0) {
      reminders.add(
        SmartReminder(
          id: 'overdue-tasks',
          kind: SmartReminderKind.overdueTasks,
          severity: SmartReminderSeverity.warning,
          title: 'Просроченные задачи',
          message: overdueCount == 1
              ? '1 задача ждёт внимания'
              : '$overdueCount задач ждут внимания',
        ),
      );
    }

    reminders.sort((a, b) => a.sortWeight.compareTo(b.sortWeight));

    return SmartReminderRun(
      reminders: reminders,
      createdTasks: createdTasks,
      createdFinancialTasks: createdFinancialTasks,
    );
  }

  /// Compatibility hooks kept from the Phase 1 placeholder.
  Future<void> init() async {}

  Future<void> attach() async {}

  Future<void> markPaymentTaskDone(
    FinanceStore finance,
    FocusStore focus,
    String paymentId,
  ) async {
    RecurringPayment? payment;
    for (final p in finance.recurringPayments) {
      if (p.id == paymentId) {
        payment = p;
        break;
      }
    }
    if (payment == null) return;
    final marker = markerPrefix;
    for (final task in focus.tasks) {
      if (!task.description.contains(marker)) continue;
      if (!task.description.contains('id=${payment.id};')) continue;
      if (task.status != TaskStatus.done) {
        await focus.moveTaskStatus(task.id, TaskStatus.done);
      }
    }
  }

  SmartReminder? _weeklyBudgetReminder(FinanceStore finance, DateTime now) {
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final overall = finance.budgets
        .where(
          (b) =>
              b.categoryId == null &&
              b.period == 'month' &&
              b.periodKey == monthKey,
        )
        .fold<int>(0, (sum, b) => sum + b.limitAmountMinor);
    if (overall <= 0) return null;

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final weeklyAllowance = (overall * 7 / daysInMonth).round();
    if (weeklyAllowance <= 0) return null;

    final weekStart = _startOfDay(now).subtract(const Duration(days: 6));
    final spent = finance.transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              !t.date.isBefore(weekStart) &&
              !t.date.isAfter(now),
        )
        .fold<int>(0, (sum, t) => sum + t.amountMinor);

    if (spent <= weeklyAllowance) return null;
    final ratio = spent / weeklyAllowance;
    return SmartReminder(
      id: 'budget-week',
      kind: SmartReminderKind.budgetOverload,
      severity: ratio >= 1.2
          ? SmartReminderSeverity.critical
          : SmartReminderSeverity.warning,
      title: 'Неделя дороже плана',
      message:
          'Потрачено ${formatMoney(spent)} за 7 дней при недельном лимите '
          '${formatMoney(weeklyAllowance)}.',
      amountMinor: spent,
    );
  }

  SmartReminder? _goalAtRiskReminder(List<Goal> goals, DateTime now) {
    Goal? riskiest;
    var worstRatio = 0.0;
    for (final goal in goals) {
      if (goal.isDone || goal.dueDate == null) continue;
      final daysLeft = goal.dueDate!.difference(now).inDays;
      if (daysLeft < 0) {
        riskiest ??= goal;
        continue;
      }
      final monthsLeft = (daysLeft / 30).clamp(1.0, 1200.0);
      final remaining = goal.targetMinor - goal.currentMinor;
      if (remaining <= 0) continue;
      final requiredMonthly = remaining / monthsLeft;
      final planned = goal.monthlyContributionMinor;
      final ratio = planned <= 0 ? 10.0 : requiredMonthly / planned;
      if (ratio > 1.0 && ratio > worstRatio) {
        worstRatio = ratio;
        riskiest = goal;
      }
    }
    if (riskiest == null) return null;
    final remaining = riskiest.targetMinor - riskiest.currentMinor;
    return SmartReminder(
      id: 'goal-risk:${riskiest.id}',
      kind: SmartReminderKind.goalAtRisk,
      severity: worstRatio >= 2.0
          ? SmartReminderSeverity.critical
          : SmartReminderSeverity.warning,
      title: 'Цель под угрозой',
      message:
          '«${riskiest.title}»: нужно ${formatMoney(remaining)} к '
          '${_shortDate(riskiest.dueDate!)}.',
      goalId: riskiest.id,
      amountMinor: remaining,
      dueDate: riskiest.dueDate,
    );
  }

  Task? _findTaskByMarker(FocusStore focus, String marker) {
    for (final task in focus.tasks) {
      if (task.description.contains(marker)) return task;
    }
    return null;
  }

  String _paymentMarker(RecurringPayment payment, DateTime due) =>
      '$markerPrefix'
      'id=${payment.id};due=${_dayKey(due)}]';

  static DateTime _startOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _dayKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}.'
      '${value.month.toString().padLeft(2, '0')}.${value.year}';
}
