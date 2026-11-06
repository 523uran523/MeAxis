import 'package:sqflite/sqflite.dart';

import '../../data/models/account.dart';
import '../../data/models/budget.dart';
import '../../data/models/category.dart';
import '../../data/models/debt.dart';
import '../../data/models/goal.dart';
import '../../data/models/habit.dart';
import '../../data/models/loan.dart';
import '../../data/models/money_visibility.dart';
import '../../data/models/recurring_payment.dart';
import '../../data/models/task.dart';
import '../../data/models/task_list.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/debt_repository.dart';
import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/repositories/list_repository.dart';
import '../../data/repositories/loan_repository.dart';
import '../../data/repositories/recurring_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../state/settings_controller.dart';
import '../utils/app_utils.dart';
import 'template_models.dart';

/// Применяет шаблон к базе и умеет откатывать ровно созданное.
///
/// Идентификаторы детерминированы (`template:<id>:<step>`), поэтому повторное
/// применение того же шаблона не создаёт дублей, а откат удаляет только те
/// строки, которые появились при применении.
class TemplateApplier {
  TemplateApplier(
    Database database, {
    this.settings,
  }) : _db = database,
       _tasks = TaskRepository(database),
       _habits = HabitRepository(database),
       _lists = ListRepository(database),
       _accounts = AccountRepository(database),
       _budgets = BudgetRepository(database),
       _categories = CategoryRepository(database),
       _goals = GoalRepository(database),
       _debts = DebtRepository(database),
       _recurring = RecurringRepository(database),
       _loans = LoanRepository(database);

  final Database _db;
  final SettingsController? settings;
  final TaskRepository _tasks;
  final HabitRepository _habits;
  final ListRepository _lists;
  final AccountRepository _accounts;
  final BudgetRepository _budgets;
  final CategoryRepository _categories;
  final GoalRepository _goals;
  final DebtRepository _debts;
  final RecurringRepository _recurring;
  final LoanRepository _loans;

  /// Ключ настройки: какие шаблоны уже применены.
  static const String appliedKey = 'applied_templates';

  String _idFor(TemplateDefinition template, int index) =>
      newDeterministicId('template', '${template.id}:$index');

  String _monthKey(DateTime now) =>
      '${now.year}-${now.month.toString().padLeft(2, '0')}';

  String _periodKeyFor(String period, DateTime now) => switch (period) {
    'week' => _dayKey(
      DateTime(now.year, now.month, now.day).subtract(
        Duration(days: DateTime(now.year, now.month, now.day).weekday - 1),
      ),
    ),
    'year' => '${now.year}',
    _ => _monthKey(now),
  };

  String _dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<TemplateApplyResult> apply(TemplateDefinition template) async {
    final created = <TemplateCreatedRow>[];
    final skipped = <String>[];
    final now = DateTime.now();
    final me = settings?.activeMemberId;
    _firstAccountId = await _resolveAccountId();
    _slots = await _resolveSlots(me);

    for (var index = 0; index < template.steps.length; index++) {
      final step = template.steps[index];
      final id = _idFor(template, index);
      final added = await _applyStep(
        step: step,
        id: id,
        now: now,
        me: me,
        family: template.kind == TemplateKind.family,
      );
      if (added == null) {
        skipped.add(step.title);
      } else {
        created.add(added);
      }
    }

    if (created.isNotEmpty) {
      await settings?.setTemplatesApplied(true);
    }

    return TemplateApplyResult(
      templateId: template.id,
      created: created,
      skipped: skipped,
    );
  }

  /// id участников по слотам: `self`, `partner`, `child`.
  Map<String, String?> _slots = const <String, String?>{};

  Future<Map<String, String?>> _resolveSlots(String? activeMemberId) async {
    final rows = await _db.query(
      'fin_members',
      columns: const <String>['id', 'role', 'name'],
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    if (rows.isEmpty) return const <String, String?>{};
    final adults = <String>[];
    String? child;
    for (final row in rows) {
      final id = row['id'] as String;
      _memberNames[id] = (row['name'] as String?) ?? 'участник';
      if ((row['role'] as String?) == 'child') {
        child ??= id;
      } else {
        adults.add(id);
      }
    }
    final self =
        (activeMemberId != null && rows.any((r) => r['id'] == activeMemberId))
        ? activeMemberId
        : adults.isNotEmpty
        ? adults.first
        : rows.first['id'] as String;
    final partner = adults.where((id) => id != self).firstOrNull;
    return <String, String?>{
      'self': self,
      'partner': partner,
      'child': child,
    };
  }

  /// Участник по слоту; если слота нет в базе — шаг остаётся общим.
  String? _slot(String? name) => name == null ? null : _slots[name];

  Future<TemplateCreatedRow?> _applyStep({
    required TemplateStep step,
    required String id,
    required DateTime now,
    required String? me,
    required bool family,
  }) async {
    switch (step.kind) {
      case TemplateStepKind.task:
      case TemplateStepKind.event:
        if (await _exists('foc_tasks', id)) return null;
        await _tasks.save(
          Task(
            id: id,
            title: step.title,
            description: step.subtitle ?? '',
            kind: step.kind == TemplateStepKind.event
                ? TaskKind.event
                : TaskKind.task,
            memberId: family ? null : me,
            createdAt: now,
            updatedAt: now,
            deadlineAt: step.kind == TemplateStepKind.event
                ? DateTime(now.year, now.month, now.day, 10)
                : null,
            repeat: step.repeatDays == null
                ? null
                : RepeatRule(
                    type: RepeatType.everyNDays,
                    interval: step.repeatDays!,
                  ),
          ),
        );
        return TemplateCreatedRow(table: 'foc_tasks', id: id);

      case TemplateStepKind.habit:
        if (await _exists('foc_habits', id)) return null;
        await _habits.upsert(
          Habit(
            id: id,
            title: step.title,
            createdAt: now,
            targetCount: step.targetCount,
            period: step.period ?? 'day',
            unit: step.unit,
            memberId: family ? null : me,
          ),
        );
        return TemplateCreatedRow(table: 'foc_habits', id: id);

      case TemplateStepKind.list:
        if (await _exists('foc_lists', id)) return null;
        await _lists.saveList(
          TaskList(
            id: id,
            title: step.title,
            kind: ListKind.checklist,
            ownerMemberId: family ? null : me,
            createdAt: now,
            updatedAt: now,
          ),
        );
        return TemplateCreatedRow(table: 'foc_lists', id: id);

      case TemplateStepKind.account:
        if (await _exists('fin_accounts', id)) return null;
        _firstAccountId = id;
        await _accounts.save(
          Account(
            id: id,
            name: step.title,
            balanceMinor: step.amountMinor ?? 0,
            ownerMemberId: family ? null : me,
            visibility: family ? MoneyVisibility.shared : MoneyVisibility.personal,
            createdAt: now,
            updatedAt: now,
          ),
        );
        return TemplateCreatedRow(table: 'fin_accounts', id: id);

      case TemplateStepKind.budget:
        if (await _exists('fin_budgets', id)) return null;
        final ownerId = _slot(step.ownerSlot);
        final categoryId = await _ensureCategory(
          '${step.title} (бюджет)',
          id,
        );
        await _budgets.save(
          Budget(
            id: id,
            categoryId: categoryId,
            period: step.period ?? 'month',
            periodKey: _periodKeyFor(step.period ?? 'month', now),
            limitAmountMinor: step.amountMinor ?? 0,
            // Семейный шаг с ownerSlot — личный лимит (карманные),
            // без слота — общий бюджет.
            ownerMemberId: family ? ownerId : me,
            visibility:
                family && ownerId == null
                    ? MoneyVisibility.shared
                    : MoneyVisibility.personal,
            createdAt: now,
            updatedAt: now,
          ),
        );
        return TemplateCreatedRow(table: 'fin_budgets', id: id);

      case TemplateStepKind.goal:
        if (await _exists('fin_goals', id)) return null;
        await _goals.save(
          Goal(
            id: id,
            title: step.title,
            targetMinor: step.amountMinor ?? 0,
            ownerMemberId: family ? null : me,
            visibility: family
                ? MoneyVisibility.shared
                : MoneyVisibility.personal,
            createdAt: now,
            updatedAt: now,
          ),
        );
        return TemplateCreatedRow(table: 'fin_goals', id: id);

      case TemplateStepKind.recurring:
        if (_firstAccountId.isEmpty) return null;
        if (await _exists('fin_recurring_payments', id)) return null;
        await _recurring.save(
          RecurringPayment(
            id: id,
            title: step.title,
            amountMinor: step.amountMinor ?? 0,
            accountId: _firstAccountId,
            type: TransactionType.expense,
            frequency: switch (step.period) {
              'week' => PaymentFrequency.weekly,
              'year' => PaymentFrequency.yearly,
              'day' => PaymentFrequency.daily,
              _ => PaymentFrequency.monthly,
            },
            nextDueDate: now,
            createdAt: now,
            updatedAt: now,
            kind: step.isSubscription
                ? RecurringKind.subscription
                : RecurringKind.bill,
            cancelBeforeDays: step.cancelBeforeDays,
          ),
        );
        return TemplateCreatedRow(table: 'fin_recurring_payments', id: id);

      case TemplateStepKind.debt:
        if (await _exists('fin_debts', id)) return null;
        // Долг между двумя слотами: owner должен counterparty.
        final debtorId = _slot(step.ownerSlot ?? 'self');
        final creditorId = _slot(step.memberSlot ?? 'partner');
        if (family && (debtorId == null || creditorId == null)) return null;
        await _debts.save(
          Debt(
            id: id,
            title: step.title,
            counterparty:
                family && creditorId != null
                    ? (_memberNames[creditorId] ?? 'участник')
                    : (step.subtitle ?? ''),
            type: 'iOwe',
            amountMinor: step.amountMinor ?? 0,
            remainingMinor: step.amountMinor ?? 0,
            isClosed: false,
            createdAt: now,
            updatedAt: now,
            ownerMemberId: debtorId,
            counterpartyMemberId: family ? creditorId : null,
            visibility: MoneyVisibility.shared,
          ),
        );
        return TemplateCreatedRow(table: 'fin_debts', id: id);

      case TemplateStepKind.loan:
        if (await _exists('fin_loans', id)) return null;
        final loanOwnerId = _slot(step.ownerSlot);
        final startDate = DateTime(now.year, now.month, now.day);
        await _loans.save(
          Loan(
            id: id,
            title: step.title,
            principalMinor: step.amountMinor ?? 0,
            annualRatePercent: step.annualRatePercent ?? 0,
            termMonths: step.termMonths ?? 0,
            loanType: step.loanType ?? 'annuity',
            startDate: startDate,
            accountId: _firstAccountId.isNotEmpty ? _firstAccountId : null,
            remainingMinor: step.amountMinor ?? 0,
            createdAt: now,
            updatedAt: now,
            ownerMemberId: loanOwnerId,
            visibility: MoneyVisibility.shared,
            sharePercent: 100,
          ),
        );
        return TemplateCreatedRow(table: 'fin_loans', id: id);
    }
  }

  final Map<String, String> _memberNames = <String, String>{};

  /// Первый счёт: регулярный платёж без счёта не применяется.
  String _firstAccountId = '';

  Future<String> _resolveAccountId() async {
    final rows = await _db.query(
      'fin_accounts',
      columns: const <String>['id'],
      where: 'deleted_at IS NULL AND is_archived = 0',
      orderBy: 'created_at ASC',
      limit: 1,
    );
    return rows.isEmpty ? '' : rows.first['id'] as String;
  }

  Future<bool> _exists(String table, String id) async {
    final rows = await _db.query(
      table,
      columns: const <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<String> _ensureCategory(String name, String seed) async {
    final categoryId = newDeterministicId('template-category', seed);
    if (await _exists('fin_categories', categoryId)) return categoryId;
    await _categories.save(
      Category(
        id: categoryId,
        name: name,
        type: CategoryType.expense,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    return categoryId;
  }

  /// Удаляет ровно то, что создал шаблон.
  Future<int> rollback(TemplateApplyResult result) async {
    var removed = 0;
    for (final row in result.created) {
      final count = await _db.delete(
        row.table,
        where: 'id = ?',
        whereArgs: <Object?>[row.id],
      );
      removed += count;
    }
    return removed;
  }
}
