import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/core/dashboard/dashboard_aggregator.dart';
import 'package:meaxis/core/smart_reminder_service.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/budget.dart';
import 'package:meaxis/data/models/category.dart';
import 'package:meaxis/data/models/financial_task.dart';
import 'package:meaxis/data/models/focus_session.dart';
import 'package:meaxis/data/models/goal.dart';
import 'package:meaxis/data/models/recurring_payment.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/data/repositories/financial_task_repository.dart';
import 'package:meaxis/state/finance_store.dart';
import 'package:meaxis/state/focus_store.dart';
import 'package:meaxis/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Harness {
  _Harness(this.db, this.finance, this.focus);

  final Database db;
  final FinanceStore finance;
  final FocusStore focus;

  Future<void> dispose() async {
    finance.dispose();
    focus.dispose();
    await db.close();
  }
}

Future<_Harness> _createHarness() async {
  SharedPreferences.setMockInitialValues({});
  final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
  await AppDatabase.createSchemaForTest(db);
  final appDb = AppDatabase.fromDatabase(db);
  final settings = await SettingsController.load();
  final finance = FinanceStore(appDb);
  final focus = FocusStore(appDb, settings);
  await finance.load();
  await focus.load();
  return _Harness(db, finance, focus);
}

String _monthKey(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}';

String _dayKey(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => null,
        );
  });

  group('SmartReminderService', () {
    test(
      'recurring payment creates a linked Focus task and budget once',
      () async {
        final harness = await _createHarness();
        addTearDown(harness.dispose);
        final now = DateTime(2026, 10, 15, 12);
        final due = DateTime(2026, 10, 18);

        await harness.finance.addAccount(
          Account(
            id: 'acc-1',
            name: 'Карта',
            balanceMinor: 500000,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await harness.finance.addCategory(
          Category(id: 'cat-1', name: 'Подписки', createdAt: now),
        );
        await harness.finance.addRecurring(
          RecurringPayment(
            id: 'rec-1',
            title: 'Netflix',
            amountMinor: 99000,
            accountId: 'acc-1',
            categoryId: 'cat-1',
            nextDueDate: due,
            createdAt: now,
            updatedAt: now,
          ),
        );

        final service = SmartReminderService(harness.db);
        final first = await service.run(
          finance: harness.finance,
          focus: harness.focus,
          now: now,
        );

        expect(first.createdTasks, 1);
        expect(first.createdFinancialTasks, 1);
        final paymentReminder = first.reminders.firstWhere(
          (r) => r.kind == SmartReminderKind.recurringPayment,
        );
        expect(paymentReminder.paymentId, 'rec-1');
        expect(paymentReminder.severity, SmartReminderSeverity.warning);

        final task = harness.focus.tasks.single;
        expect(task.title, 'Оплатить: Netflix');
        final marker =
            '${SmartReminderService.markerPrefix}id=rec-1;due=${_dayKey(due)}]';
        expect(task.description, contains(marker));

        final repo = FinancialTaskRepository(harness.db);
        final linked = await repo.findForTask(task.id);
        expect(linked, isNotNull);
        expect(linked!.amountMinor, 99000);
        expect(linked.accountId, 'acc-1');
        expect(linked.categoryId, 'cat-1');
        expect(linked.isPaid, isFalse);

        final second = await service.run(
          finance: harness.finance,
          focus: harness.focus,
          now: now,
        );
        expect(second.createdTasks, 0);
        expect(second.createdFinancialTasks, 0);
        expect(
          harness.focus.tasks
              .where((t) => t.description.contains(marker))
              .length,
          1,
        );
        expect(await repo.getAll(), hasLength(1));
      },
    );

    test('overdue recurring payment is critical', () async {
      final harness = await _createHarness();
      addTearDown(harness.dispose);
      final now = DateTime(2026, 10, 15, 12);

      await harness.finance.addAccount(
        Account(id: 'acc-1', name: 'Карта', createdAt: now, updatedAt: now),
      );
      await harness.finance.addRecurring(
        RecurringPayment(
          id: 'rec-overdue',
          title: 'Аренда',
          amountMinor: 3000000,
          accountId: 'acc-1',
          nextDueDate: DateTime(2026, 10, 10),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final run = await SmartReminderService(harness.db)
          .run(finance: harness.finance, focus: harness.focus, now: now);
      final reminder = run.reminders.firstWhere(
        (r) => r.kind == SmartReminderKind.recurringPayment,
      );
      expect(reminder.severity, SmartReminderSeverity.critical);
      expect(reminder.title, 'Платёж просрочен');
    });

    test('weekly budget overload is reported', () async {
      final harness = await _createHarness();
      addTearDown(harness.dispose);
      final now = DateTime(2026, 10, 15, 12);

      await harness.finance.addAccount(
        Account(
          id: 'acc-1',
          name: 'Карта',
          balanceMinor: 500000,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await harness.finance.addBudget(
        Budget(
          id: 'budget-1',
          periodKey: _monthKey(now),
          limitAmountMinor: 310000,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await harness.finance.addTransaction(
        FinanceTransaction(
          id: 'tx-1',
          type: TransactionType.expense,
          amountMinor: 100000,
          accountId: 'acc-1',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final run = await SmartReminderService(harness.db)
          .run(finance: harness.finance, focus: harness.focus, now: now);
      final reminder = run.reminders.firstWhere(
        (r) => r.kind == SmartReminderKind.budgetOverload,
      );
      expect(reminder.amountMinor, 100000);
      expect(reminder.severity, SmartReminderSeverity.critical);
    });

    test('goal that will miss its deadline is at risk', () async {
      final harness = await _createHarness();
      addTearDown(harness.dispose);
      final now = DateTime(2026, 10, 15, 12);

      await harness.finance.addGoal(
        Goal(
          id: 'goal-1',
          title: 'Отпуск',
          targetMinor: 1000000,
          currentMinor: 0,
          monthlyContributionMinor: 10000,
          dueDate: DateTime(2026, 10, 25),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final run = await SmartReminderService(harness.db)
          .run(finance: harness.finance, focus: harness.focus, now: now);
      final reminder = run.reminders.firstWhere(
        (r) => r.kind == SmartReminderKind.goalAtRisk,
      );
      expect(reminder.goalId, 'goal-1');
      expect(reminder.severity, SmartReminderSeverity.critical);
    });

    test('overdue Focus tasks are surfaced', () async {
      final harness = await _createHarness();
      addTearDown(harness.dispose);
      final now = DateTime(2026, 10, 15, 12);

      await harness.focus.createTask(
        title: 'Просроченное дело',
        deadlineAt: DateTime(2026, 10, 12, 18),
      );

      final run = await SmartReminderService(harness.db)
          .run(finance: harness.finance, focus: harness.focus, now: now);
      final reminder = run.reminders.firstWhere(
        (r) => r.kind == SmartReminderKind.overdueTasks,
      );
      expect(reminder.message, contains('1 задача'));
    });
  });

  group('FinancialTask', () {
    test('copyWith can clear the linked transaction on unpay', () {
      final now = DateTime(2026, 10, 15);
      final task = FinancialTask(
        id: 'ft-1',
        amountMinor: 10000,
        isPaid: true,
        transactionId: 'tx-1',
        createdAt: now,
        updatedAt: now,
      );
      final unpaid = task.copyWith(
        isPaid: false,
        transactionId: null,
        updatedAt: now,
      );
      expect(unpaid.isPaid, isFalse);
      expect(unpaid.transactionId, isNull);
    });
  });

  group('DashboardAggregator', () {
    test(
      'aggregates balance, today tasks, budgets, focus and payments',
      () async {
        final harness = await _createHarness();
        addTearDown(harness.dispose);
        final now = DateTime.now();

        await harness.finance.addAccount(
          Account(
            id: 'acc-1',
            name: 'Карта',
            balanceMinor: 100000,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await harness.finance.addTransaction(
          FinanceTransaction(
            id: 'tx-1',
            type: TransactionType.expense,
            amountMinor: 25000,
            accountId: 'acc-1',
            date: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await harness.finance.addRecurring(
          RecurringPayment(
            id: 'rec-1',
            title: 'Интернет',
            amountMinor: 70000,
            accountId: 'acc-1',
            nextDueDate: now.add(const Duration(days: 3)),
            createdAt: now,
            updatedAt: now,
          ),
        );

        final task = await harness.focus.createTask(
          title: 'Сдать отчёт',
          deadlineAt: DateTime(now.year, now.month, now.day, 23, 59),
        );
        final repo = FinancialTaskRepository(harness.db);
        await repo.save(
          FinancialTask(
            id: 'ft-1',
            taskId: task.id,
            amountMinor: 5000,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await harness.focus.saveSession(
          FocusSession(id: 'session-1', startedAt: now, durationMinutes: 25),
        );

        final snapshot = DashboardAggregator.build(
          finance: harness.finance,
          focus: harness.focus,
          financialTasks: await repo.getAll(),
          now: now,
        );

        expect(snapshot.totalBalanceMinor, 75000);
        expect(snapshot.freeBalanceMinor, 75000);
        expect(snapshot.monthIncomeMinor, 0);
        expect(snapshot.monthExpenseMinor, 25000);
        expect(snapshot.monthNetMinor, -25000);
        expect(snapshot.todayTasks, hasLength(1));
        expect(snapshot.todayTasks.single.task.id, task.id);
        expect(snapshot.todayTasks.single.budget?.amountMinor, 5000);
        expect(snapshot.unpaidBudgetCount, 1);
        expect(snapshot.unpaidBudgetMinor, 5000);
        expect(snapshot.focusMinutesToday, 25);
        expect(snapshot.focusGoalMinutes, 60);
        expect(snapshot.focusSessionsToday, 1);
        expect(snapshot.upcomingPayments, hasLength(1));
        expect(snapshot.upcomingPayments.single.title, 'Интернет');
      },
    );

    test(
      'budget-only task without a deadline appears on the dashboard',
      () async {
        final harness = await _createHarness();
        addTearDown(harness.dispose);
        final now = DateTime.now();

        final task = await harness.focus.createTask(title: 'Купить подарок');
        final repo = FinancialTaskRepository(harness.db);
        await repo.save(
          FinancialTask(
            id: 'ft-2',
            taskId: task.id,
            amountMinor: 150000,
            createdAt: now,
            updatedAt: now,
          ),
        );

        final snapshot = DashboardAggregator.build(
          finance: harness.finance,
          focus: harness.focus,
          financialTasks: await repo.getAll(),
          now: now,
        );

        expect(snapshot.todayTasks, hasLength(1));
        expect(snapshot.todayTasks.single.task.id, task.id);
        expect(snapshot.todayTasks.single.hasBudget, isTrue);
        expect(snapshot.unpaidBudgetMinor, 150000);
      },
    );
  });
}
