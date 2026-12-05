import 'dart:convert';

import 'package:flutter/foundation.dart' hide Category;
import 'package:sqflite/sqflite.dart';

import '../core/app_mode.dart';
import '../core/budget_calculator.dart';
import '../core/calculators/free_balance_calculator.dart';
import '../core/calculators/money_scope.dart';
import '../core/currency.dart';
import '../data/models/debt.dart';
import '../data/models/goal.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/models/loan.dart';
import '../data/models/loan_payment.dart';
import '../data/repositories/loan_repository.dart';
import '../core/recurring_schedule.dart';
import '../core/reminder_service.dart';
import '../core/sync_row_applier.dart';
import '../core/utils/app_utils.dart';
import '../data/app_database.dart';
import '../l10n/app_localizations_ru.dart';
import 'settings_controller.dart';
import '../data/repositories/sync_repository.dart';
import '../data/models/account.dart';
import '../data/models/budget.dart';
import '../data/models/category.dart';
import '../data/models/money_visibility.dart';
import '../data/models/recurring_payment.dart';
import '../data/models/transaction.dart';
import '../data/models/financial_task.dart';
import '../data/models/member.dart';
import '../data/models/plan_item.dart';
import '../data/repositories/member_repository.dart';
import '../data/repositories/plan_item_repository.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/recurring_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/schema/sync_tables.dart';

class FinanceStore extends ChangeNotifier {
  FinanceStore(AppDatabase database, {this._syncRepository, this.settings})
    : _db = database.database,
      _accounts = AccountRepository(database.database),
      _categories = CategoryRepository(database.database),
      _transactions = TransactionRepository(database.database),
      _budgets = BudgetRepository(database.database),
      _recurring = RecurringRepository(database.database),
      _members = MemberRepository(database.database),
      _loans = LoanRepository(database.database),
      _debts = DebtRepository(database.database),
      _goals = GoalRepository(database.database),
      _planItems = PlanItemRepository(database.database);

  final Database _db;
  final SyncRepository? _syncRepository;
  final List<FinanceTransaction> _deletedTransactions = <FinanceTransaction>[];
  final List<Debt> _deletedDebts = <Debt>[];
  final List<Goal> _deletedGoals = <Goal>[];
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final TransactionRepository _transactions;
  final BudgetRepository _budgets;
  final RecurringRepository _recurring;
  final MemberRepository _members;
  final LoanRepository _loans;
  final DebtRepository _debts;
  final GoalRepository _goals;
  final PlanItemRepository _planItems;
  final SettingsController? settings;

  static const SyncRowApplier _applier = SyncRowApplier(
    tables: financeSyncTables,
    softDeleteTables: softDeleteSyncTables,
    compositeKeys: compositeSyncKeys,
  );

  List<Loan> loans = const [];
  List<Goal> goals = const [];
  List<Debt> debts = const [];
  List<Member> members = const [];
  List<Member> archivedMembers = const [];
  List<PlanItem> planItems = const [];
  String selectedMonthKey = '';

  List<Account> accounts = const [];
  List<Category> categories = const [];
  List<FinanceTransaction> transactions = const [];
  List<Budget> budgets = const [];
  List<RecurringPayment> recurringPayments = const [];

  bool _loaded = false;
  bool get isLoaded => _loaded;

  int get totalBalanceMinor => accounts
      .where((a) => !a.isArchived)
      .fold(0, (s, a) => s + a.balanceMinor);

  /// Баланс с учётом области: всё / общее / личное.
  ///
  /// `all` совпадает с [totalBalanceMinor], поэтому старые вызовы не меняются.
  int totalBalanceMinorFor(MoneyScope scope) {
    if (scope == MoneyScope.all) return totalBalanceMinor;
    final activeMember = settings?.activeMemberId;
    return accounts
        .where((a) => !a.isArchived)
        .where(
          (a) => MoneyScopeFilter.matches(
            ownerMemberId: a.ownerMemberId,
            visibility: a.visibility,
            scope: scope,
            activeMemberId: activeMember,
          ),
        )
        .fold(0, (s, a) => s + a.balanceMinor);
  }

  /// Счета, попадающие в область.
  List<Account> accountsFor(MoneyScope scope) {
    if (scope == MoneyScope.all) return activeAccounts;
    final activeMember = settings?.activeMemberId;
    return activeAccounts
        .where(
          (a) => MoneyScopeFilter.matches(
            ownerMemberId: a.ownerMemberId,
            visibility: a.visibility,
            scope: scope,
            activeMemberId: activeMember,
          ),
        )
        .toList(growable: false);
  }

  Member? get activeMember {
    final id = settings?.activeMemberId;
    if (id == null) return null;
    for (final member in activeMembers) {
      if (member.id == id) return member;
    }
    return null;
  }

  bool get isFamilyMode => settings?.appMode.isFamily ?? false;

  bool get hasPersonalMoney => settings?.appMode.hasPersonalMoney ?? false;

  int totalBalanceInBaseMinor(Map<String, double> rates) => accounts
      .where((a) => !a.isArchived)
      .fold<int>(
        0,
        (s, a) =>
            s +
            convertMinorToBase(
              amountMinor: a.balanceMinor,
              fromCurrency: a.currency,
              ratesToBase: rates,
            ),
      );

  List<Account> get activeAccounts =>
      accounts.where((a) => !a.isArchived).toList();

  List<Member> get activeMembers =>
      members.where((m) => m.deletedAt == null).toList();

  bool get hasActiveAdult =>
      members.any((m) => m.deletedAt == null && !m.isChild);

  bool get hasActiveChild =>
      members.any((m) => m.deletedAt == null && m.isChild);

  bool get isChildRestrictedContext =>
      activeMembers.isNotEmpty && !hasActiveAdult;

  bool hasActiveAdultMember() => hasActiveAdult;

  /// Returns true if free balance is less than mandatory expenses until month end.
  /// This indicates survival mode: user cannot cover essential expenses.
  bool get isSurvivalMode {
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: planItems,
    );
    final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalanceMinor,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
    return BudgetCalculator.isSurvivalMode(
      freeBalanceMinor: freeBalance,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
  }

  List<RecurringPayment> get dueRecurringPayments => recurringPayments
      .where(
        (p) =>
            p.isActive &&
            !p.autoPost &&
            p.remind &&
            !p.nextDueDate.isAfter(DateTime.now()),
      )
      .toList();

  List<Category> categoriesByType(CategoryType type) =>
      categories.where((c) => c.type == type && !c.isArchived).toList();

  Future<void> load() async {
    accounts = await _accounts.getAll();
    categories = await _categories.getAll();
    transactions = await _transactions.getAll();
    budgets = await _budgets.getAll();
    members = await _members.getAll();
    archivedMembers = await _members.allDeleted();
    loans = await _loans.getAll();
    debts = await _debts.getAll();
    goals = await _goals.getAll();
    recurringPayments = await _recurring.getAll();
    for (final p in recurringPayments) {
      await ReminderService.schedulePaymentReminder(p);
    }

    final now = DateTime.now();
    selectedMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    planItems = await _planItems.getForMonth(selectedMonthKey);

    if (categories.isEmpty) {
      await _seedCategories();
      categories = await _categories.getAll();
    }
    if (accounts.isEmpty) {
      final now = DateTime.now();
      final acc = Account(
        id: newId(),
        name: AppLocalizationsRu().finCash,
        type: AccountType.cash,
        currency: 'RUB',
        balanceMinor: 0,
        color: 0xFF34C759,
        icon: 0,
        createdAt: now,
        updatedAt: now,
      );
      await _accounts.save(acc);
      accounts = await _accounts.getAll();
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> _seedCategories() async {
    final l10n = AppLocalizationsRu();
    final defaults = <Category>[
      _cat(l10n.finCatFood, CategoryType.expense, 0xFFFF3B30),
      _cat(l10n.finCatTransport, CategoryType.expense, 0xFFFF9500),
      _cat(l10n.finCatHousing, CategoryType.expense, 0xFFAF52DE),
      _cat(l10n.finCatFun, CategoryType.expense, 0xFFFF2D55),
      _cat(l10n.finCatHealth, CategoryType.expense, 0xFF34C759),
      _cat(l10n.finCatClothing, CategoryType.expense, 0xFF5856D6),
      _cat(l10n.finCatComms, CategoryType.expense, 0xFF007AFF),
      _cat(l10n.finCatOtherExp, CategoryType.expense, 0xFF8E8E93),
      _cat(l10n.finCatSalary, CategoryType.income, 0xFF34C759),
      _cat(l10n.finCatGifts, CategoryType.income, 0xFFFF9500),
      _cat(l10n.finCatInvestments, CategoryType.income, 0xFF007AFF),
      _cat(l10n.finCatOtherInc, CategoryType.income, 0xFF8E8E93),
    ];
    for (final c in defaults) {
      await _categories.save(c);
    }
  }

  Category _cat(String name, CategoryType type, int color) {
    final now = DateTime.now();
    return Category(
      id: newId(),
      name: name,
      type: type,
      color: color,
      isDefault: true,
      createdAt: now,
    );
  }

  Account? accountById(String id) {
    try {
      return accounts.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Category? categoryById(String id) {
    try {
      return categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // Accounts
  Future<void> addAccount(Account account) async {
    await _accounts.save(account);
    await _enqueueSync(
      entityType: 'account',
      entityId: account.id,
      operation: 'upsert',
      payload: (account.toJson()..remove('balance_minor')),
    );
    accounts = [...accounts.where((a) => a.id != account.id), account];
    notifyListeners();
  }

  Future<void> updateAccount(Account account) async {
    await _accounts.save(account);
    await _enqueueSync(
      entityType: 'account',
      entityId: account.id,
      operation: 'upsert',
      payload: (account.toJson()..remove('balance_minor')),
    );
    accounts = accounts
        .map((a) => a.id == account.id ? account : a)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> archiveAccount(String id, bool archived) async {
    final acc = accountById(id);
    if (acc == null) return;
    await updateAccount(
      acc.copyWith(isArchived: archived, updatedAt: DateTime.now()),
    );
  }

  // Categories
  Future<void> addCategory(Category category) async {
    await _categories.save(category);
    await _enqueueSync(
      entityType: 'category',
      entityId: category.id,
      operation: 'upsert',
      payload: category.toJson(),
    );
    categories = [...categories.where((c) => c.id != category.id), category];
    notifyListeners();
  }

  Future<void> updateCategory(Category category) async {
    await _categories.save(category);
    await _enqueueSync(
      entityType: 'category',
      entityId: category.id,
      operation: 'upsert',
      payload: category.toJson(),
    );
    categories = categories
        .map((c) => c.id == category.id ? category : c)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> archiveCategory(String id, bool archived) async {
    final cat = categoryById(id);
    if (cat == null) return;
    await updateCategory(cat.copyWith(isArchived: archived));
  }

  // Members
  Future<void> addMember(Member member) async {
    await _members.save(member);
    await _enqueueSync(
      entityType: 'member',
      entityId: member.id,
      operation: 'upsert',
      payload: member.toJson(),
    );
    members = [...members.where((m) => m.id != member.id), member];
    notifyListeners();
  }

  Future<void> updateMember(Member member) async {
    await _members.save(member);
    await _enqueueSync(
      entityType: 'member',
      entityId: member.id,
      operation: 'upsert',
      payload: member.toJson(),
    );
    members = members
        .map((m) => m.id == member.id ? member : m)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> deleteMember(String id) async {
    await _members.delete(id);
    await _enqueueSync(entityType: 'member', entityId: id, operation: 'delete');
    members = members.where((m) => m.id != id).toList();
    archivedMembers = await _members.allDeleted();
    notifyListeners();
  }

  Future<void> restoreMember(String id) async {
    final deletedRow = archivedMembers.where((m) => m.id == id).firstOrNull;
    await _members.restore(id);
    if (deletedRow != null) {
      final restored = deletedRow.copyWith(
        deletedAt: null,
        updatedAt: DateTime.now(),
      );
      await _enqueueSync(
        entityType: 'member',
        entityId: id,
        operation: 'upsert',
        payload: restored.toJson(),
      );
    }
    members = await _members.getAll();
    archivedMembers = await _members.allDeleted();
    notifyListeners();
  }

  FinanceTransaction _applyCategoryRules(FinanceTransaction tx) {
    final s = settings;
    if (s == null) return tx;
    final note = (tx.note ?? '').toLowerCase();
    for (final rule in s.categoryRules) {
      final keyword = rule.keyword.trim().toLowerCase();
      if (keyword.isNotEmpty &&
          note.contains(keyword) &&
          rule.categoryId.isNotEmpty) {
        return tx.copyWith(categoryId: rule.categoryId);
      }
    }
    return tx;
  }

  // Transactions
  /// Top-5 (category, account) pairs by recency over the last 30 days.
  List<({String? categoryId, String accountId})> get recentCategoryAccountPairs {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final byPair = <String, DateTime>{};
    final order = <String>[];
    for (final t in transactions) {
      if (t.type == TransactionType.transfer) continue;
      if (!t.date.isAfter(cutoff)) continue;
      if (t.accountId.isEmpty) continue;
      final key = '${t.categoryId ?? ''}|${t.accountId}';
      final prev = byPair[key];
      if (prev == null || t.createdAt.isAfter(prev)) byPair[key] = t.createdAt;
      if (prev == null) order.add(key);
    }
    final keys = order.toList()
      ..sort((a, b) => byPair[b]!.compareTo(byPair[a]!));
    return [
      for (final key in keys.take(5))
        (categoryId: key.split('|').first.isEmpty ? null : key.split('|').first, accountId: key.split('|').last),
    ];
  }

  Future<bool> setFinancialTaskPayment(
    FinancialTask expected, {
    required bool paid,
    String? accountId,
    String? categoryId,
    required String title,
  }) => _changeFinancialTask(
    expected,
    paid: paid,
    accountId: accountId,
    categoryId: categoryId,
    title: title,
    delete: false,
  );

  Future<bool> deleteFinancialTask(FinancialTask expected) =>
      _changeFinancialTask(expected, delete: true);

  Future<bool> _changeFinancialTask(
    FinancialTask expected, {
    bool? paid,
    String? accountId,
    String? categoryId,
    String title = '',
    required bool delete,
  }) async {
    final changed = await _db.transaction((txn) async {
      final rows = await txn.query(
        'financial_task',
        where: 'id = ?',
        whereArgs: [expected.id],
        limit: 1,
      );
      if (rows.isEmpty || rows.first['deleted_at'] != null) return false;
      final row = rows.first;
      final original = expected.toMap();
      if (original.keys.any((key) => row[key] != original[key])) return false;
      if (!delete && paid == expected.isPaid) return false;
      final now = DateTime.now();
      final timestamp = now.millisecondsSinceEpoch;
      Future<void> enqueue(
        String type,
        String id,
        String operation, [
        Map<String, dynamic>? payload,
      ]) async {
        if (_syncRepository == null) return;
        await txn.insert('sync_outbox', {
          'id': newId(),
          'entity_type': type,
          'entity_id': id,
          'operation': operation,
          'payload_json': payload == null ? null : jsonEncode(payload),
          'idempotency_key': '$type:$id:$operation',
          'created_at': timestamp,
          'attempts': 0,
          'last_error': null,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      Future<void> updateBalance(String id, int delta) async {
        final count = await txn.rawUpdate(
          'UPDATE fin_accounts SET balance_minor = balance_minor + ?, updated_at = ? WHERE id = ?',
          [delta, timestamp, id],
        );
        if (count != 1) throw StateError('Account not found');
        final account = (await txn.query(
          'fin_accounts',
          where: 'id = ?',
          whereArgs: [id],
        )).single;
        await enqueue(
          'account',
          id,
          'upsert',
          Account.fromMap(account).toJson()..remove('balance_minor'),
        );
      }

      if (expected.isPaid) {
        final id = expected.transactionId;
        if (id == null)
          throw StateError('Paid budget has no linked transaction');
        final txRows = await txn.query(
          'fin_transactions',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (txRows.isEmpty) throw StateError('Linked transaction not found');
        final tx = FinanceTransaction.fromMap(txRows.single);
        if (tx.type != TransactionType.expense)
          throw StateError('Linked transaction is not an expense');
        await updateBalance(tx.accountId, tx.amountMinor);
        await txn.delete('fin_transactions', where: 'id = ?', whereArgs: [id]);
        await enqueue('transaction', id, 'delete');
      } else if (!delete && paid == true) {
        final selectedAccount = accountId ?? expected.accountId;
        if (selectedAccount == null || expected.amountMinor <= 0)
          throw StateError('Invalid budget or account');
        final draft = FinanceTransaction(
          id: newId(),
          type: TransactionType.expense,
          amountMinor: expected.amountMinor,
          accountId: selectedAccount,
          categoryId: categoryId ?? expected.categoryId,
          date: now,
          note: 'Бюджет задачи: $title',
          tags: const ['budget-task'],
          createdAt: now,
          updatedAt: now,
        );
        final payment = (draft.categoryId != null && draft.categoryId!.isNotEmpty)
            ? draft
            : _applyCategoryRules(draft);
        await updateBalance(selectedAccount, -payment.amountMinor);
        await txn.insert('fin_transactions', payment.toMap());
        await enqueue('transaction', payment.id, 'upsert', payment.toJson());
        await txn.update(
          'financial_task',
          {
            'is_paid': 1,
            'transaction_id': payment.id,
            'account_id': selectedAccount,
            'category_id': payment.categoryId,
            'updated_at': timestamp,
          },
          where: 'id = ?',
          whereArgs: [expected.id],
        );
        return true;
      }
      await txn.update(
        'financial_task',
        {
          'is_paid': 0,
          'transaction_id': null,
          'updated_at': timestamp,
          if (delete) 'deleted_at': timestamp,
        },
        where: 'id = ?',
        whereArgs: [expected.id],
      );
      return true;
    });
    if (changed) {
      accounts = await _accounts.getAll();
      transactions = await _transactions.getAll();
      notifyListeners();
    }
    return changed;
  }

  Future<void> addTransaction(FinanceTransaction tx) async {
    // Auto-apply category rules from text when no category is provided.
    final effectiveTx = (tx.categoryId != null && tx.categoryId!.isNotEmpty)
        ? tx
        : _applyCategoryRules(tx);
    // Apply balance effects
    final acc = accountById(effectiveTx.accountId);
    if (acc != null) {
      if (effectiveTx.type == TransactionType.income) {
        await updateAccount(
          acc.copyWith(
            balanceMinor: acc.balanceMinor + effectiveTx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      } else if (effectiveTx.type == TransactionType.expense) {
        await updateAccount(
          acc.copyWith(
            balanceMinor: acc.balanceMinor - effectiveTx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      } else if (effectiveTx.type == TransactionType.transfer &&
          effectiveTx.toAccountId != null) {
        final from = accountById(effectiveTx.accountId);
        final to = accountById(effectiveTx.toAccountId!);
        if (from != null) {
          await updateAccount(
            from.copyWith(
              balanceMinor: from.balanceMinor - effectiveTx.amountMinor,
              updatedAt: DateTime.now(),
            ),
          );
        }
        if (to != null) {
          await updateAccount(
            to.copyWith(
              balanceMinor: to.balanceMinor + effectiveTx.amountMinor,
              updatedAt: DateTime.now(),
            ),
          );
        }
      }
    }
    await _transactions.save(effectiveTx);
    await _enqueueSync(
      entityType: 'transaction',
      entityId: effectiveTx.id,
      operation: 'upsert',
      payload: effectiveTx.toJson(),
    );
    final filtered = transactions.where((t) => t.id != effectiveTx.id).toList();
    transactions = [effectiveTx, ...filtered]
      ..sort((a, b) => b.date.compareTo(a.date));
    // account already updated in list? updateAccount in-memory.
    notifyListeners();
  }

  Future<void> importTransactions(List<FinanceTransaction> txs, String batchId) async {
    await _transactions.bulkInsert(txs, batchId: batchId);
    transactions = await _transactions.getAll();
    notifyListeners();
  }

  Future<void> deleteImportBatch(String batchId) async {
    await _transactions.deleteBatch(batchId);
    transactions = await _transactions.getAll();
    notifyListeners();
  }

  Future<void> _revertTransaction(FinanceTransaction tx) async {
    final acc = accountById(tx.accountId);
    if (tx.type == TransactionType.income) {
      if (acc != null) {
        await updateAccount(
          acc.copyWith(
            balanceMinor: acc.balanceMinor - tx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      }
    } else if (tx.type == TransactionType.expense) {
      if (acc != null) {
        await updateAccount(
          acc.copyWith(
            balanceMinor: acc.balanceMinor + tx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      }
    } else if (tx.type == TransactionType.transfer && tx.toAccountId != null) {
      final from = accountById(tx.accountId);
      final to = accountById(tx.toAccountId!);
      if (from != null) {
        await updateAccount(
          from.copyWith(
            balanceMinor: from.balanceMinor + tx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      }
      if (to != null) {
        await updateAccount(
          to.copyWith(
            balanceMinor: to.balanceMinor - tx.amountMinor,
            updatedAt: DateTime.now(),
          ),
        );
      }
    }
  }

  Future<void> deleteTransaction(String id) async {
    FinanceTransaction? tx;
    try {
      tx = transactions.firstWhere((t) => t.id == id);
    } catch (_) {}
    if (tx != null) await _revertTransaction(tx);
    await _transactions.delete(id);
    final deleted = tx;
    if (deleted != null) _deletedTransactions.add(deleted);
    await _enqueueSync(
      entityType: 'transaction',
      entityId: id,
      operation: 'delete',
    );
    transactions = transactions.where((t) => t.id != id).toList();
    notifyListeners();
  }

  Future<void> updateTransaction(FinanceTransaction updated) async {
    FinanceTransaction? old;
    try {
      old = transactions.firstWhere((t) => t.id == updated.id);
    } catch (_) {}
    if (old != null) await _revertTransaction(old);
    await addTransaction(updated.copyWith(updatedAt: DateTime.now()));
  }

  // Budgets
  Future<void> addBudget(Budget budget) async {
    await _budgets.save(budget);
    await _enqueueSync(
      entityType: 'budget',
      entityId: budget.id,
      operation: 'upsert',
      payload: budget.toJson(),
    );
    budgets = [...budgets.where((b) => b.id != budget.id), budget];
    notifyListeners();
  }

  Future<void> updateBudget(Budget budget) async {
    await _budgets.save(budget);
    await _enqueueSync(
      entityType: 'budget',
      entityId: budget.id,
      operation: 'upsert',
      payload: budget.toJson(),
    );
    budgets = budgets
        .map((b) => b.id == budget.id ? budget : b)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> deleteBudget(String id) async {
    await _budgets.delete(id);
    await _enqueueSync(entityType: 'budget', entityId: id, operation: 'delete');
    budgets = budgets.where((b) => b.id != id).toList();
    notifyListeners();
  }

  // Recurring
  Future<void> addRecurring(RecurringPayment p) async {
    await _recurring.save(p);
    await _enqueueSync(
      entityType: 'recurring_payment',
      entityId: p.id,
      operation: 'upsert',
      payload: p.toJson(),
    );
    recurringPayments = [...recurringPayments.where((e) => e.id != p.id), p]
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    await ReminderService.schedulePaymentReminder(p);
    notifyListeners();
  }

  Future<void> updateRecurring(RecurringPayment p) async {
    await _recurring.save(p);
    await _enqueueSync(
      entityType: 'recurring_payment',
      entityId: p.id,
      operation: 'upsert',
      payload: p.toJson(),
    );
    recurringPayments =
        recurringPayments
            .map((e) => e.id == p.id ? p : e)
            .toList(growable: false)
          ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    await ReminderService.schedulePaymentReminder(p);
    notifyListeners();
  }

  Future<void> deleteRecurring(String id) async {
    await ReminderService.cancelPaymentReminder(id);
    await _recurring.delete(id);
    await _enqueueSync(
      entityType: 'recurring_payment',
      entityId: id,
      operation: 'delete',
    );
    recurringPayments = recurringPayments.where((e) => e.id != id).toList();
    notifyListeners();
  }

  Future<void> processRecurring() async {
    final now = DateTime.now();
    for (final p in [...recurringPayments]) {
      if (!p.isActive) continue;
      if (p.autoPost) {
        var current = p;
        while (!current.nextDueDate.isAfter(now)) {
          final tx = FinanceTransaction(
            id: newDeterministicId(
              'recurring',
              '${current.id}:${current.nextDueDate.toIso8601String().substring(0, 10)}',
            ),
            type: current.type,
            amountMinor: current.amountMinor,
            accountId: current.accountId,
            categoryId: current.categoryId,
            date: current.nextDueDate,
            note: AppLocalizationsRu().finAutoNote(current.title),
            tags: const ['recurring'],
            createdAt: now,
            updatedAt: now,
          );
          await addTransaction(tx);
          current = current.copyWith(
            nextDueDate: shiftRecurringDate(
              current.nextDueDate,
              current.frequency,
            ),
            updatedAt: now,
          );
          await _recurring.save(current);
        }
      } else if (p.remind) {
        if (!p.nextDueDate.isAfter(now)) {
          final l10n = AppLocalizationsRu();
          await ReminderService.showImmediate(
            p.id.hashCode,
            l10n.remPaymentTitle(p.title),
            l10n.remPaymentOverdueBody(formatMoney(p.amountMinor)),
          );
        }
      }
    }
    recurringPayments = await _recurring.getAll();
    for (final p in recurringPayments) {
      await ReminderService.schedulePaymentReminder(p);
    }
    transactions = await _transactions.getAll();
    accounts = await _accounts.getAll();
    notifyListeners();
  }

  Future<void> payRecurring(String id) async {
    RecurringPayment? p;
    try {
      p = recurringPayments.firstWhere((e) => e.id == id);
    } catch (_) {}
    if (p == null) return;
    final now = DateTime.now();
    final tx = FinanceTransaction(
      id: newDeterministicId(
        'recurring-payment',
        '${p.id}:${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      ),
      type: p.type,
      amountMinor: p.amountMinor,
      accountId: p.accountId,
      categoryId: p.categoryId,
      date: now,
      note: AppLocalizationsRu().finPaymentNote(p.title),
      tags: const ['recurring'],
      createdAt: now,
      updatedAt: now,
    );
    await addTransaction(tx);
    final updated = p.copyWith(
      nextDueDate: shiftRecurringDate(p.nextDueDate, p.frequency),
      updatedAt: now,
    );
    await _recurring.save(updated);
    recurringPayments = await _recurring.getAll();
    notifyListeners();
  }

  Future<void> snoozeRecurring(String id, [int days = 1]) async {
    RecurringPayment? p;
    try {
      p = recurringPayments.firstWhere((e) => e.id == id);
    } catch (_) {}
    if (p == null) return;
    final now = DateTime.now();
    final updated = p.copyWith(
      nextDueDate: p.nextDueDate.add(Duration(days: days)),
      updatedAt: now,
    );
    await updateRecurring(updated);
  }

  Future<void> postponeRecurring(String id, {int days = 1}) async {
    await snoozeRecurring(id, days);
  }

  Future<void> deferRecurring(String id, {int days = 1}) async {
    await snoozeRecurring(id, days);
  }

  Future<void> snoozeRecurringBy(String id, {required int days}) async {
    await snoozeRecurring(id, days);
  }

  /// Ключ месяца, под которым хранится шаблон бюджета.
  static const planTemplateKey = '__template__';

  Future<List<PlanItem>> _planTemplateItems() =>
      _planItems.getForMonth(planTemplateKey);

  Future<bool> hasPlanTemplate() async =>
      (await _planTemplateItems()).isNotEmpty;

  /// Сохранить текущий план месяца как шаблон для всех следующих месяцев.
  Future<void> savePlanTemplate() async {
    final existing = await _planTemplateItems();
    for (final item in existing) {
      await _planItems.delete(item.id);
    }
    final now = DateTime.now();
    for (final item in planItems) {
      if (item.kind == 'reserve') continue;
      await _planItems.save(
        PlanItem(
          id: newId(),
          monthKey: planTemplateKey,
          kind: item.kind,
          categoryId: item.categoryId,
          memberId: item.memberId,
          plannedMinor: item.plannedMinor,
          title: item.title,
          note: item.note,
          sortOrder: item.sortOrder,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    notifyListeners();
  }

  Future<void> clearPlanTemplate() async {
    final existing = await _planTemplateItems();
    for (final item in existing) {
      await _planItems.delete(item.id);
    }
    notifyListeners();
  }

  /// Добавить позиции шаблона в выбранный месяц, не дублируя существующие.
  Future<int> applyPlanTemplate() async {
    final template = await _planTemplateItems();
    if (template.isEmpty) return 0;
    final currentKeys = planItems
        .map((item) => '${item.kind}|${item.title ?? ''}|${item.categoryId ?? ''}')
        .toSet();
    final now = DateTime.now();
    var added = 0;
    for (final item in template) {
      final key = '${item.kind}|${item.title ?? ''}|${item.categoryId ?? ''}';
      if (currentKeys.contains(key)) continue;
      await _planItems.save(
        PlanItem(
          id: newId(),
          monthKey: selectedMonthKey,
          kind: item.kind,
          categoryId: item.categoryId,
          memberId: item.memberId,
          plannedMinor: item.plannedMinor,
          title: item.title,
          note: item.note,
          sortOrder: item.sortOrder,
          createdAt: now,
          updatedAt: now,
        ),
      );
      added++;
    }
    planItems = await _planItems.getForMonth(selectedMonthKey);
    notifyListeners();
    return added;
  }

  Future<void> loadPlanForMonth(
    String monthKey, {
    int? reserveAnnualMinor,
  }) async {
    selectedMonthKey = monthKey;
    planItems = await _planItems.getForMonth(monthKey);

    // Automatically keep one reserve item for irregular expenses.
    if (reserveAnnualMinor != null && reserveAnnualMinor > 0) {
      final monthly = (reserveAnnualMinor / 12).round();
      final existing = planItems
          .where((item) => item.kind == 'reserve')
          .toList();
      final now = DateTime.now();
      if (existing.isEmpty) {
        await _planItems.save(
          PlanItem(
            id: newId(),
            monthKey: monthKey,
            kind: 'reserve',
            title: AppLocalizationsRu().finReserveTitle,
            plannedMinor: monthly,
            note: AppLocalizationsRu().finReserveNote(formatMoney(reserveAnnualMinor)),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await _planItems.save(
          existing.first.copyWith(
            plannedMinor: monthly,
            note: AppLocalizationsRu().finReserveNote(formatMoney(reserveAnnualMinor)),
            updatedAt: now,
          ),
        );
      }
      planItems = await _planItems.getForMonth(monthKey);
    }

    // Automatically surface monthly goal contributions in the monthly plan.
    final savingTitles = planItems
        .where((item) => item.kind == 'saving')
        .map((item) => item.title)
        .toSet();
    final now = DateTime.now();
    for (final goal in goals) {
      if (goal.monthlyContributionMinor <= 0) continue;
      if (savingTitles.contains(goal.title)) continue;
      await _planItems.save(
        PlanItem(
          id: newId(),
          monthKey: monthKey,
          kind: 'saving',
          title: goal.title,
          plannedMinor: goal.monthlyContributionMinor,
          createdAt: now,
          updatedAt: now,
        ),
      );
      savingTitles.add(goal.title);
    }
    if (goals.any((g) => g.monthlyContributionMinor > 0)) {
      planItems = await _planItems.getForMonth(monthKey);
    }

    // Пустой месяц заполняется сохранённым шаблоном бюджета.
    if (planItems.isEmpty) {
      final template = await _planTemplateItems();
      if (template.isNotEmpty) {
        final now2 = DateTime.now();
        for (final item in template) {
          await _planItems.save(
            PlanItem(
              id: newId(),
              monthKey: monthKey,
              kind: item.kind,
              categoryId: item.categoryId,
              memberId: item.memberId,
              plannedMinor: item.plannedMinor,
              title: item.title,
              note: item.note,
              sortOrder: item.sortOrder,
              createdAt: now2,
              updatedAt: now2,
            ),
          );
        }
        planItems = await _planItems.getForMonth(monthKey);
      }
    }

    notifyListeners();
  }

  Future<void> addPlanItem(PlanItem item) async {
    await _planItems.save(item);
    await _enqueueSync(
      entityType: 'plan_item',
      entityId: item.id,
      operation: 'upsert',
      payload: item.toJson(),
    );
    planItems = await _planItems.getForMonth(selectedMonthKey);
    notifyListeners();
  }

  Future<void> updatePlanItem(PlanItem item) async {
    await _planItems.save(item);
    await _enqueueSync(
      entityType: 'plan_item',
      entityId: item.id,
      operation: 'upsert',
      payload: item.toJson(),
    );
    planItems = await _planItems.getForMonth(selectedMonthKey);
    notifyListeners();
  }

  Future<void> deletePlanItem(String id) async {
    await _planItems.delete(id);
    await _enqueueSync(
      entityType: 'plan_item',
      entityId: id,
      operation: 'delete',
    );
    planItems = await _planItems.getForMonth(selectedMonthKey);
    notifyListeners();
  }

  Map<String, int> averageExpenseByCategory({int monthsBack = 6}) {
    final now = DateTime.now();
    final sums = <String, int>{};
    for (var i = 0; i < monthsBack; i++) {
      final d = DateTime(now.year, now.month - i, 1);
      for (final tx in transactions) {
        if (tx.type != TransactionType.expense) continue;
        if (tx.date.year != d.year || tx.date.month != d.month) continue;
        final key = tx.categoryId ?? 'uncategorized';
        sums[key] = (sums[key] ?? 0) + tx.amountMinor;
      }
    }
    return {
      for (final entry in sums.entries)
        entry.key: (entry.value / monthsBack).round(),
    };
  }

  MonthlyPlanSummary planSummary(String monthKey) {
    // Fact income this month
    final monthParts = monthKey.split('-');
    final y = int.parse(monthParts[0]);
    final m = int.parse(monthParts[1]);
    final factIncome = transactions
        .where(
          (t) =>
              t.type == TransactionType.income &&
              t.date.year == y &&
              t.date.month == m,
        )
        .fold<int>(0, (s, t) => s + t.amountMinor);
    final mandatoryFact = transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.year == y &&
              t.date.month == m &&
              (t.tags.contains('recurring')),
        )
        .fold<int>(0, (s, t) => s + t.amountMinor);
    final categoryFact = transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.year == y &&
              t.date.month == m &&
              !t.tags.contains('recurring'),
        )
        .fold<int>(0, (s, t) => s + t.amountMinor);
    final List<PlanItem> items = monthKey == selectedMonthKey
        ? planItems
        : const <PlanItem>[];
    // ensure plan items
    return BudgetCalculator.calculate(
      planItems: items,
      factIncome: factIncome,
      mandatoryFact: mandatoryFact,
      categoryFact: categoryFact,
      savingsFact: 0,
    );
  }

  Future<void> copyPlanFromPrevious() async {
    final parts = selectedMonthKey.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    int py = y;
    int pm = m - 1;
    if (pm < 1) {
      pm += 12;
      py -= 1;
    }
    final prevKey = '$py-${pm.toString().padLeft(2, '0')}';
    final prevItems = await _planItems.getForMonth(prevKey);
    for (final item in prevItems) {
      await _planItems.save(
        PlanItem(
          id: newId(),
          monthKey: selectedMonthKey,
          kind: item.kind,
          categoryId: item.categoryId,
          memberId: item.memberId,
          plannedMinor: item.plannedMinor,
          title: item.title,
          note: item.note,
          sortOrder: item.sortOrder,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    }
    planItems = await _planItems.getForMonth(selectedMonthKey);
    notifyListeners();
  }

  Future<void> rolloverRemaining() async {
    final summary = planSummary(selectedMonthKey);
    final remaining = summary.remainingToSpend;
    final parts = selectedMonthKey.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    int ny = y;
    int nm = m + 1;
    if (nm > 12) {
      nm -= 12;
      ny += 1;
    }
    final nextKey = '$ny-${nm.toString().padLeft(2, '0')}';
    await loadPlanForMonth(nextKey);
    await addPlanItem(
      PlanItem(
        id: newId(),
        monthKey: nextKey,
        kind: 'income',
        title: AppLocalizationsRu().finCarryoverTitle,
        plannedMinor: remaining,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    await loadPlanForMonth(selectedMonthKey);
  }

  /// Перенос неиспользованных остатков бюджетов [periodKey] в следующий месяц.
  ///
  /// Идентификатор нового лимита детерминирован по паре «бюджет:месяц»,
  /// поэтому повторный вызов не удваивает перенос.
  /// Возвращает сумму, добавленную к лимитам следующего периода.
  Future<int> rolloverBudgetsFrom(String periodKey) async {
    final sources = budgets
        .where((b) => b.rollover && b.period == 'month' && b.periodKey == periodKey)
        .toList(growable: false);
    if (sources.isEmpty) return 0;

    final parts = periodKey.split('-');
    if (parts.length < 2) return 0;
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    final next = DateTime(year, month + 1, 1);
    final nextKey =
        '${next.year}-${next.month.toString().padLeft(2, '0')}';

    final now = DateTime.now();
    var moved = 0;
    for (final source in sources) {
      final remaining = source.limitAmountMinor - spentForBudget(source);
      if (remaining <= 0) continue;
      final id = newDeterministicId('rollover', '${source.id}:$nextKey');
      if (budgets.any((b) => b.id == id)) continue;
      await addBudget(
        Budget(
          id: id,
          categoryId: source.categoryId,
          period: 'month',
          periodKey: nextKey,
          limitAmountMinor: source.limitAmountMinor + remaining,
          ownerMemberId: source.ownerMemberId,
          visibility: source.visibility,
          rollover: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      moved += remaining;
    }
    return moved;
  }

  /// Остатки бюджетов с переносом, которые уйдут в следующий период.
  List<({Budget budget, int remainingMinor})> rolloverCandidates(
    String periodKey,
  ) {
    return [
      for (final b in budgets)
        if (b.rollover &&
            b.period == 'month' &&
            b.periodKey == periodKey &&
            b.limitAmountMinor - spentForBudget(b) > 0)
          (budget: b, remainingMinor: b.limitAmountMinor - spentForBudget(b)),
    ];
  }

  // Loans
  Future<void> addLoan(Loan loan) async {
    await _loans.save(loan);
    await _enqueueSync(
      entityType: 'loan',
      entityId: loan.id,
      operation: 'upsert',
      payload: loan.toJson(),
    );
    loans = [...loans.where((l) => l.id != loan.id), loan];
    notifyListeners();
  }

  Future<void> updateLoan(Loan loan) async {
    await _loans.save(loan);
    await _enqueueSync(
      entityType: 'loan',
      entityId: loan.id,
      operation: 'upsert',
      payload: loan.toJson(),
    );
    loans = loans
        .map((l) => l.id == loan.id ? loan : l)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> deleteLoan(String id) async {
    await _loans.delete(id);
    await _enqueueSync(entityType: 'loan', entityId: id, operation: 'delete');
    loans = loans.where((l) => l.id != id).toList();
    notifyListeners();
  }

  Future<List<LoanPayment>> loanPayments(String id) => _loans.payments(id);

  Future<void> addLoanPayment(LoanPayment payment, Loan updatedLoan) async {
    await _loans.savePayment(payment);
    await _enqueueSync(
      entityType: 'loan_payment',
      entityId: payment.id,
      operation: 'upsert',
      payload: payment.toJson(),
    );
    await _loans.save(updatedLoan);
    await _enqueueSync(
      entityType: 'loan',
      entityId: updatedLoan.id,
      operation: 'upsert',
      payload: updatedLoan.toJson(),
    );
    loans = await _loans.getAll();
    notifyListeners();
  }

  // Debts
  Future<void> addDebt(Debt debt) async {
    await _debts.save(debt);
    await ReminderService.scheduleDebtReminder(debt);
    await _enqueueSync(
      entityType: 'debt',
      entityId: debt.id,
      operation: 'upsert',
      payload: debt.toJson(),
    );
    debts = [...debts.where((d) => d.id != debt.id), debt];
    notifyListeners();
  }

  Future<void> updateDebt(Debt debt) async {
    await _debts.save(debt);
    await ReminderService.scheduleDebtReminder(debt);
    await _enqueueSync(
      entityType: 'debt',
      entityId: debt.id,
      operation: 'upsert',
      payload: debt.toJson(),
    );
    debts = debts
        .map((d) => d.id == debt.id ? debt : d)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> payDebt(Debt debt, int amountMinor) async {
    if (amountMinor <= 0) return;
    final accountId = debt.accountId ?? activeAccounts.firstOrNull?.id;
    final now = DateTime.now();
    if (accountId != null) {
      final tx = FinanceTransaction(
        id: newId(),
        type: debt.type == 'iOwe'
            ? TransactionType.expense
            : TransactionType.income,
        amountMinor: amountMinor,
        accountId: accountId,
        date: now,
        note: AppLocalizationsRu().finDebtPayNote(debt.title),
        tags: ['debt', 'debt:${debt.id}'],
        createdAt: now,
        updatedAt: now,
      );
      await addTransaction(tx);
      if (debt.accountId == null) {
        await updateDebt(debt.copyWith(accountId: accountId));
      }
    }

    final updated =
        (debt.accountId == null && accountId != null
                ? debt.copyWith(accountId: accountId)
                : debt)
            .copyWith(
              remainingMinor: (debt.remainingMinor - amountMinor).clamp(
                0,
                debt.remainingMinor,
              ),
              isClosed: (debt.remainingMinor - amountMinor) <= 0,
              updatedAt: now,
            );
    await updateDebt(updated);
  }

  /// Закрыть долг между двумя участниками семьи одной операцией.
  ///
  /// Suspend-вариант `payDebt`: закрывает все открытые внутренние долги этой
  /// пары (в обе стороны) и пишет ровно одну транзакцию на `accountId`.
  Future<void> settleUp({
    required String fromMemberId,
    required String toMemberId,
    required int amountMinor,
    required String accountId,
  }) async {
    if (amountMinor <= 0 || fromMemberId == toMemberId) return;
    final now = DateTime.now();
    final pairDebts = debts
        .where(
          (d) =>
              !d.isClosed &&
              d.counterpartyMemberId != null &&
              ((d.ownerMemberId == fromMemberId &&
                      d.counterpartyMemberId == toMemberId) ||
                  (d.ownerMemberId == toMemberId &&
                      d.counterpartyMemberId == fromMemberId)),
        )
        .toList(growable: false);
    final memberLabel = AppLocalizationsRu().finMember;
    final fromName = members
        .where((m) => m.id == fromMemberId)
        .firstOrNull
        ?.name ?? memberLabel;
    final toName = members
        .where((m) => m.id == toMemberId)
        .firstOrNull
        ?.name ?? memberLabel;
    await addTransaction(
      FinanceTransaction(
        id: newId(),
        type: TransactionType.expense,
        amountMinor: amountMinor,
        accountId: accountId,
        memberId: fromMemberId,
        date: now,
        note: AppLocalizationsRu().finSettleNote(fromName, toName),
        tags: const ['settle'],
        createdAt: now,
        updatedAt: now,
      ),
    );
    for (final debt in pairDebts) {
      await updateDebt(
        debt.copyWith(
          remainingMinor: 0,
          isClosed: true,
          accountId: debt.accountId ?? accountId,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> deleteDebt(String id) async {
    final debt = debts.where((d) => d.id == id).cast<Debt?>().firstOrNull;
    if (debt != null) _deletedDebts.add(debt);
    await ReminderService.cancelDebtReminder(id);
    await _debts.delete(id);
    await _enqueueSync(entityType: 'debt', entityId: id, operation: 'delete');
    debts = debts.where((d) => d.id != id).toList();
    notifyListeners();
  }

  // Goals
  Future<void> addGoal(Goal goal) async {
    await _goals.save(goal);
    await _enqueueSync(
      entityType: 'goal',
      entityId: goal.id,
      operation: 'upsert',
      payload: goal.toJson(),
    );
    goals = [...goals.where((g) => g.id != goal.id), goal];
    notifyListeners();
  }

  Future<void> updateGoal(Goal goal) async {
    await _goals.save(goal);
    await _enqueueSync(
      entityType: 'goal',
      entityId: goal.id,
      operation: 'upsert',
      payload: goal.toJson(),
    );
    goals = goals
        .map((g) => g.id == goal.id ? goal : g)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> deleteGoal(String id) async {
    final goal = goals.where((g) => g.id == id).cast<Goal?>().firstOrNull;
    if (goal != null) _deletedGoals.add(goal);
    await _goals.delete(id);
    await _enqueueSync(entityType: 'goal', entityId: id, operation: 'delete');
    goals = goals.where((g) => g.id != id).toList();
    notifyListeners();
  }

  bool get canUndoDebtDelete => _deletedDebts.isNotEmpty;

  Future<void> undoLastDebtDelete() async {
    if (_deletedDebts.isEmpty) return;
    await addDebt(_deletedDebts.removeLast());
  }

  bool get canUndoGoalDelete => _deletedGoals.isNotEmpty;

  Future<void> undoLastGoalDelete() async {
    if (_deletedGoals.isEmpty) return;
    await addGoal(_deletedGoals.removeLast());
  }

  Future<void> rebuildBalances() async {
    final balances = <String, int>{};
    for (final a in accounts) {
      balances[a.id] = 0;
    }
    final sorted = [...transactions]..sort((a, b) => a.date.compareTo(b.date));
    for (final tx in sorted) {
      if (tx.type == TransactionType.income) {
        balances[tx.accountId] = (balances[tx.accountId] ?? 0) + tx.amountMinor;
      } else if (tx.type == TransactionType.expense) {
        balances[tx.accountId] = (balances[tx.accountId] ?? 0) - tx.amountMinor;
      } else if (tx.type == TransactionType.transfer) {
        balances[tx.accountId] = (balances[tx.accountId] ?? 0) - tx.amountMinor;
        if (tx.toAccountId != null) {
          balances[tx.toAccountId!] =
              (balances[tx.toAccountId!] ?? 0) + tx.amountMinor;
        }
      }
    }
    final next = <Account>[];
    for (final a in accounts) {
      final balance = balances[a.id] ?? 0;
      if (balance == a.balanceMinor) {
        next.add(a);
        continue;
      }
      // Only touch the row when the value really changed: bumping `updated_at`
      // on every recalculation would make balances win every sync conflict.
      final updated = a.copyWith(balanceMinor: balance);
      await _accounts.save(updated);
      next.add(updated);
    }
    accounts = next;
    notifyListeners();
  }

  String _deviceIdCache = '';

  Future<String> _syncDeviceId() async {
    if (_deviceIdCache.isNotEmpty) return _deviceIdCache;
    final repo = _syncRepository;
    if (repo == null) return '';
    try {
      _deviceIdCache = await repo.getOrCreateDeviceId();
    } catch (_) {
      return '';
    }
    return _deviceIdCache;
  }

  /// Full local snapshot in the transport row format.
  ///
  /// Rows are read straight from the tables (not from the in-memory models) so
  /// tombstones of soft-deleted rows and server-only columns survive a round
  /// trip through the sync server.
  Future<List<Map<String, Object?>>> syncRows() async {
    final deviceId = await _syncDeviceId();
    final rows = <Map<String, Object?>>[];
    for (final entry in financeSyncTables.entries) {
      // `entry.key` is the logical server name, the physical table is the value.
      final raw = await _db.query(entry.value);
      for (final source in raw) {
        final id = source['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final row = <String, Object?>{...source};
        // The transport and the applier both speak logical names; the physical
        // table only exists locally.
        row['table'] = entry.key;
        row['device_id'] = deviceId;
        row['updated_at'] =
            _rowEpoch(row['updated_at']) ?? _rowEpoch(row['created_at']) ?? 0;
        row['deleted'] = _rowEpoch(row['deleted_at']) != null;
        rows.add(row);
      }
    }
    return rows;
  }

  static int? _rowEpoch(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Future<void> applyRemoteRows(List<Map<String, Object?>> rows) async {
    final groups = SyncRowApplier.group(rows);
    if (groups.isEmpty) return;
    final baseGroups = await _baseGroups();
    await _applier.applyGroups(_db, groups, baseGroups);
    await _reloadFromDatabase();
    notifyListeners();
  }

  /// Loads the last shared snapshot used as the merge base.
  Future<Map<String, Map<String, Map<String, Object?>>>> _baseGroups() async {
    final raw = await _syncRepository?.getState('base_snapshot');
    final result = <String, Map<String, Map<String, Object?>>>{};
    if (raw == null || raw.isEmpty) return result;
    try {
      final data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      _backupGroups(data, result);
    } catch (_) {
      // A corrupt snapshot only costs field-level merge precision.
    }
    return result;
  }

  Future<void> _reloadFromDatabase() async {
    accounts = await _accounts.getAll();
    categories = await _categories.getAll();
    transactions = await _transactions.getAll();
    budgets = await _budgets.getAll();
    members = await _members.getAll();
    archivedMembers = await _members.allDeleted();
    loans = await _loans.getAll();
    debts = await _debts.getAll();
    goals = await _goals.getAll();
    recurringPayments = await _recurring.getAll();
    if (selectedMonthKey.isNotEmpty) {
      planItems = await _planItems.getForMonth(selectedMonthKey);
    }
    await rebuildBalances();
  }

  void _backupGroups(
    Map<String, dynamic> data,
    Map<String, Map<String, Map<String, Object?>>> target,
  ) {
    void collect(String table, dynamic list) {
      if (list is! List) return;
      final byId = <String, Map<String, Object?>>{};
      for (final raw in list) {
        final map = Map<String, Object?>.from(raw as Map);
        final id = map['id']?.toString();
        if (id != null) byId[id] = map;
      }
      target[table] = byId;
    }

    collect('accounts', data['accounts']);
    collect('categories', data['categories']);
    collect('members', data['members']);
    collect('transactions', data['transactions']);
    collect('budgets', data['budgets']);
    collect('recurring_payments', data['recurringPayments']);
    collect('plan_items', data['planItems']);
    collect('loans', data['loans']);
    collect('loan_payments', data['loanPayments']);
    collect('debts', data['debts']);
    collect('goals', data['goals']);
  }

  Future<void> clearTransactions() async {
    await _transactions.deleteAll();
    _deletedTransactions.clear();
    transactions = const [];
    await rebuildBalances();
    notifyListeners();
  }

  /// Lightweight templates derived from recent transactions, without DB changes.
  /// Returns up to [limit] recent, distinct category/account combinations.
  List<FinanceTransaction> recentTransactionTemplates({
    TransactionType? type,
    int limit = 4,
  }) {
    final seen = <String>{};
    final result = <FinanceTransaction>[];
    final cappedLimit = limit.clamp(0, 4);
    for (final tx in transactions) {
      if (type != null && tx.type != type) continue;
      if (tx.type == TransactionType.transfer) continue;
      if (tx.categoryId == null || tx.categoryId!.isEmpty) continue;
      final category = categoryById(tx.categoryId!);
      final account = accountById(tx.accountId);
      if (category == null || account == null) continue;
      if (category.isArchived || account.isArchived) continue;
      final key = '${tx.categoryId}|${tx.accountId}';
      if (!seen.add(key)) continue;
      result.add(tx);
      if (result.length >= cappedLimit) break;
    }
    return result;
  }

  // Convenience aliases with common names.
  List<FinanceTransaction> transactionTemplates({
    TransactionType? type,
    int limit = 4,
  }) => recentTransactionTemplates(type: type, limit: limit);

  List<FinanceTransaction> templateTransactions({
    TransactionType? type,
    int limit = 4,
  }) => recentTransactionTemplates(type: type, limit: limit);

  List<FinanceTransaction> transactionTemplatesFor(
    TransactionType type, {
    int limit = 4,
  }) => recentTransactionTemplates(type: type, limit: limit);

  List<FinanceTransaction> get recentTemplates => recentTransactionTemplates();
  List<FinanceTransaction> get quickTemplates => recentTransactionTemplates();

  bool get canUndoTransactionDelete => _deletedTransactions.isNotEmpty;

  Future<void> undoLastTransactionDelete() async {
    if (_deletedTransactions.isEmpty) return;
    final restored = _deletedTransactions.removeLast();
    await addTransaction(restored);
  }

  Future<void> _enqueueSync({
    required String entityType,
    required String entityId,
    required String operation,
    Map<String, dynamic>? payload,
  }) async {
    final repo = _syncRepository;
    if (repo == null) return;
    try {
      await repo.enqueue(
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: payload == null ? null : jsonEncode(payload),
      );
    } catch (_) {
      // Sync queue is best-effort and must not break local operations.
    }
  }

  static void _validateFinanceBackupShape(Map<String, dynamic> data) {
    final l10n = AppLocalizationsRu();
    final sections = <List<String>>[
      ['accounts'],
      ['categories'],
      ['transactions'],
      ['budgets'],
      ['recurringPayments', 'recurring_payments'],
      ['planItems', 'plan_items'],
      ['members'],
      ['loans'],
      ['loanPayments', 'loan_payments'],
      ['debts'],
      ['goals'],
    ];
    for (final aliases in sections) {
      String? presentKey;
      for (final key in aliases) {
        if (data.containsKey(key)) {
          presentKey = key;
          break;
        }
      }
      if (presentKey == null) {
        throw FormatException(
          l10n.finBackupMissingSection(aliases.first),
        );
      }
      final value = data[presentKey];
      if (value is! List) {
        throw FormatException(
          l10n.finBackupSectionNotList(aliases.first),
        );
      }
    }
  }

  static void validateBackupShape(Map<String, dynamic> data) =>
      _validateFinanceBackupShape(data);

  static void validateFinanceBackupShape(Map<String, dynamic> data) =>
      _validateFinanceBackupShape(data);

  static void validateFinanceBackup(Map<String, dynamic> data) {
    final l10n = AppLocalizationsRu();
    _validateFinanceBackupShape(data);
    final version = (data['schemaVersion'] as num?)?.toInt() ?? 0;
    if (version > 3) {
      throw FormatException(
        l10n.finBackupUnsupportedVersion(version),
      );
    }
    if (data['app'] != null && data['app'] != 'finance') {
      throw FormatException(l10n.finNotFinanceBackup);
    }
  }

  Future<void> mergeFromBackup(Map<String, dynamic> data) async {
    try {
      _validateFinanceBackupShape(data);
      final version = (data['schemaVersion'] as num?)?.toInt() ?? 0;
      if (version > 3) {
        throw FormatException(
          AppLocalizationsRu().finBackupUnsupportedVersion(version),
        );
      }

      final toUpsert = <_BackupWrite>[];

      for (final raw in (data['accounts'] as List? ?? const [])) {
        final item = Account.fromJson(Map<String, dynamic>.from(raw as Map));
        final existing = accountById(item.id);
        if (existing == null || item.updatedAt.isAfter(existing.updatedAt)) {
          toUpsert.add(_BackupWrite('fin_accounts', item.toMap()));
        }
      }
      for (final raw in (data['categories'] as List? ?? const [])) {
        final item = Category.fromJson(Map<String, dynamic>.from(raw as Map));
        final existing = categoryById(item.id);
        final newUpdated = item.updatedAt ?? item.createdAt;
        final existingUpdated = existing == null
            ? null
            : (existing.updatedAt ?? existing.createdAt);
        if (existing == null ||
            (existingUpdated != null && newUpdated.isAfter(existingUpdated))) {
          toUpsert.add(_BackupWrite('fin_categories', item.toMap()));
        }
      }
      for (final raw in (data['transactions'] as List? ?? const [])) {
        final item = FinanceTransaction.fromJson(
          Map<String, dynamic>.from(raw as Map),
        );
        toUpsert.add(_BackupWrite('fin_transactions', item.toMap()));
      }
      for (final raw in (data['budgets'] as List? ?? const [])) {
        final item = Budget.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_budgets', item.toMap()));
      }
      for (final raw in (data['recurringPayments'] as List? ?? const [])) {
        final item = RecurringPayment.fromJson(
          Map<String, dynamic>.from(raw as Map),
        );
        toUpsert.add(_BackupWrite('fin_recurring_payments', item.toMap()));
      }
      for (final raw
          in (data['planItems'] as List? ??
              (data['plan_items'] as List? ?? const []))) {
        final item = PlanItem.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_plan_items', item.toMap()));
      }
      for (final raw in (data['members'] as List? ?? const [])) {
        final item = Member.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_members', item.toMap()));
      }
      for (final raw in (data['loans'] as List? ?? const [])) {
        final item = Loan.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_loans', item.toMap()));
      }
      for (final raw
          in (data['loanPayments'] as List? ??
              (data['loan_payments'] as List? ?? const []))) {
        final item = LoanPayment.fromJson(
          Map<String, dynamic>.from(raw as Map),
        );
        toUpsert.add(_BackupWrite('fin_loan_payments', item.toMap()));
      }
      for (final raw in (data['debts'] as List? ?? const [])) {
        final item = Debt.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_debts', item.toMap()));
      }
      for (final raw in (data['goals'] as List? ?? const [])) {
        final item = Goal.fromJson(Map<String, dynamic>.from(raw as Map));
        toUpsert.add(_BackupWrite('fin_goals', item.toMap()));
      }

      // One transaction: either all rows upserted or none.
      await _db.transaction((txn) async {
        for (final write in toUpsert) {
          await txn.insert(
            write.table,
            write.values,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      await rebuildBalances();
      await load();
    } catch (e) {
      try {
        await load();
      } catch (_) {}
      rethrow;
    }
  }

  Future<Map<String, dynamic>> backupData() async {
    final loanPaymentMaps = <Map<String, dynamic>>[];
    for (final loan in loans) {
      final payments = await loanPayments(loan.id);
      loanPaymentMaps.addAll(payments.map((p) => p.toJson()));
    }
    return {
      'schemaVersion': 3,
      'app': 'finance',
      'exportedAt': DateTime.now().toIso8601String(),
      'accounts': accounts.map((a) => a.toJson()).toList(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'transactions': transactions.map((t) => t.toJson()).toList(),
      'budgets': budgets.map((b) => b.toJson()).toList(),
      'recurringPayments': recurringPayments.map((r) => r.toJson()).toList(),
      'planItems': planItems.map((p) => p.toJson()).toList(),
      'members': members.map((m) => m.toJson()).toList(),
      'loans': loans.map((l) => l.toJson()).toList(),
      'loanPayments': loanPaymentMaps,
      'debts': debts.map((d) => d.toJson()).toList(),
      'goals': goals.map((g) => g.toJson()).toList(),
    };
  }

  Future<void> restoreFromBackup(Map<String, dynamic> data) async {
    try {
      _validateFinanceBackupShape(data);
      final version = (data['schemaVersion'] as num?)?.toInt() ?? 0;
      if (version > 3) {
        throw FormatException(
          AppLocalizationsRu().finBackupUnsupportedVersion(version),
        );
      }

      // Flatten models now; perform writes in one transaction.
      final writes = <_BackupWrite>[
        ...((data['accounts'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_accounts',
            Account.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['categories'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_categories',
            Category.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['members'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_members',
            Member.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['transactions'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_transactions',
            FinanceTransaction.fromJson(Map<String, dynamic>.from(raw as Map))
                .toMap(),
          ),
        )),
        ...((data['budgets'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_budgets',
            Budget.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['recurringPayments'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_recurring_payments',
            RecurringPayment.fromJson(Map<String, dynamic>.from(raw as Map))
                .toMap(),
          ),
        )),
        ...((data['planItems'] as List? ??
                (data['plan_items'] as List? ?? const []))
            .map(
              (raw) => _BackupWrite(
                'fin_plan_items',
                PlanItem.fromJson(Map<String, dynamic>.from(raw as Map))
                    .toMap(),
              ),
            )),
        ...((data['loans'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_loans',
            Loan.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['loanPayments'] as List? ??
                (data['loan_payments'] as List? ?? const []))
            .map(
              (raw) => _BackupWrite(
                'fin_loan_payments',
                LoanPayment.fromJson(Map<String, dynamic>.from(raw as Map))
                    .toMap(),
              ),
            )),
        ...((data['debts'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_debts',
            Debt.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
        ...((data['goals'] as List? ?? const []).map(
          (raw) => _BackupWrite(
            'fin_goals',
            Goal.fromJson(Map<String, dynamic>.from(raw as Map)).toMap(),
          ),
        )),
      ];

      try {
        await _db.transaction((txn) async {
          // Clear all app tables.
          final tables = <String>[
            'fin_loan_payments',
            'fin_loans',
            'fin_debts',
            'fin_goals',
            'fin_plan_items',
            'fin_recurring_payments',
            'fin_budgets',
            'fin_transactions',
            'fin_categories',
            'fin_accounts',
            'fin_members',
          ];
          for (final table in tables) {
            await txn.delete(table);
          }
          for (final write in writes) {
            await txn.insert(
              write.table,
              write.values,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });
      } catch (e) {
        throw Exception(
          AppLocalizationsRu().finBackupRestoreCancelled('$e'),
        );
      }

      await rebuildBalances();
      await load();
    } catch (e) {
      try {
        await load();
      } catch (_) {}
      rethrow;
    }
  }

  // Helpers for reports
  List<FinanceTransaction> transactionsForMonth(DateTime month) {
    return transactions.where((t) {
      return t.date.year == month.year && t.date.month == month.month;
    }).toList();
  }

  int expensesForRange(
    DateTime from,
    DateTime to, {
    String? categoryId,
    String? ownerMemberId,
  }) {
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              !t.date.isBefore(from) &&
              t.date.isBefore(to) &&
              (categoryId == null || t.categoryId == categoryId) &&
              (ownerMemberId == null || t.memberId == ownerMemberId),
        )
        .fold(0, (s, t) => s + t.amountMinor);
  }

  int expensesForMonth(
    DateTime month, {
    String? categoryId,
    String? ownerMemberId,
  }) {
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.year == month.year &&
              t.date.month == month.month &&
              (categoryId == null || t.categoryId == categoryId) &&
              (ownerMemberId == null || t.memberId == ownerMemberId),
        )
        .fold(0, (s, t) => s + t.amountMinor);
  }

  /// Суммы месяца с учётом области (всё / общее / личное).
  ({int income, int expense}) monthTotalsFor(
    DateTime month,
    MoneyScope scope,
  ) {
    if (scope == MoneyScope.all) {
      return (
        income: incomeForMonth(month),
        expense: expensesForMonth(month),
      );
    }
    final activeMember = settings?.activeMemberId;
    var income = 0;
    var expense = 0;
    for (final t in transactions) {
      if (t.date.year != month.year || t.date.month != month.month) continue;
      final account = accountById(t.accountId);
      final owner = account?.ownerMemberId;
      final visibility = account?.visibility ?? MoneyVisibility.shared;
      if (!MoneyScopeFilter.matches(
        ownerMemberId: owner,
        visibility: visibility,
        scope: scope,
        activeMemberId: activeMember,
      )) {
        continue;
      }
      if (t.type == TransactionType.income) {
        income += t.amountMinor;
      } else if (t.type == TransactionType.expense) {
        expense += t.amountMinor;
      }
    }
    return (income: income, expense: expense);
  }

  int incomeForMonth(DateTime month, {String? categoryId}) {
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.income &&
              t.date.year == month.year &&
              t.date.month == month.month &&
              (categoryId == null || t.categoryId == categoryId),
        )
        .fold(0, (s, t) => s + t.amountMinor);
  }

  Map<String, int> expenseByCategory(DateTime month) {
    final map = <String, int>{};
    for (final t in transactions.where(
      (t) =>
          t.type == TransactionType.expense &&
          t.date.year == month.year &&
          t.date.month == month.month,
    )) {
      final key = t.categoryId ?? 'uncategorized';
      map[key] = (map[key] ?? 0) + t.amountMinor;
    }
    return map;
  }

  List<MapEntry<DateTime, ({int income, int expense})>> monthlyTotals(
    int monthsBack, {
    DateTime? endMonth,
  }) {
    final now = endMonth ?? DateTime.now();
    final result = <MapEntry<DateTime, ({int income, int expense})>>[];
    for (var i = monthsBack - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      result.add(
        MapEntry(d, (income: incomeForMonth(d), expense: expensesForMonth(d))),
      );
    }
    return result;
  }

  // Budget progress for period
  int spentForBudget(Budget b) {
    final cat = b.categoryId;
    final period = _normalizeBudgetPeriod(b.period);
    // Личный бюджет считает только операции своего владельца; общий — всё
    // общее, но не чужие личные траты.
    final owner = b.ownerMemberId;
    final onlyOwner = owner != null && b.visibility != MoneyVisibility.shared;
    switch (period) {
      case 'year':
        final year = _parseBudgetYear(b.periodKey);
        return expensesForRange(
          DateTime(year, 1, 1),
          DateTime(year + 1, 1, 1),
          categoryId: cat,
          ownerMemberId: onlyOwner ? owner : null,
        );
      case 'week':
        final start = _mondayFromPeriodKey(b.periodKey);
        return expensesForRange(
          start,
          start.add(const Duration(days: 7)),
          categoryId: cat,
          ownerMemberId: onlyOwner ? owner : null,
        );
      default: // month
        final month = _parseBudgetMonth(b.periodKey);
        return expensesForMonth(
          month,
          categoryId: cat,
          ownerMemberId: onlyOwner ? owner : null,
        );
    }
  }

  /// Собственные траты участника за период — для карманных и личных лимитов.
  int expensesForMember(DateTime from, DateTime to, String memberId) {
    return transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.memberId == memberId &&
              !t.date.isBefore(from) &&
              t.date.isBefore(to),
        )
        .fold(0, (s, t) => s + t.amountMinor);
  }

  String _normalizeBudgetPeriod(String period) {
    return const {'month', 'week', 'year'}.contains(period) ? period : 'month';
  }

  int _parseBudgetYear(String periodKey) {
    final year = int.tryParse(periodKey.trim());
    if (year == null || year < 1) return DateTime.now().year;
    return year;
  }

  DateTime _parseBudgetMonth(String periodKey) {
    final parts = periodKey.split('-');
    try {
      if (parts.length < 2) throw const FormatException('month');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      if (month < 1 || month > 12) throw const FormatException('month');
      return DateTime(year, month, 1);
    } catch (_) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, 1);
    }
  }

  DateTime _mondayFromPeriodKey(String periodKey) {
    final parts = periodKey.split('-');
    if (parts.length >= 3) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final day = int.tryParse(parts[2]);
      if (year != null &&
          month != null &&
          day != null &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31) {
        final date = DateTime(year, month, day);
        if (date.year == year && date.month == month && date.day == day) {
          return DateTime(
            date.year,
            date.month,
            date.day,
          ).subtract(Duration(days: date.weekday - DateTime.monday));
        }
      }
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: today.weekday - DateTime.monday));
  }
}

class _BackupWrite {
  const _BackupWrite(this.table, this.values);
  final String table;
  final Map<String, Object?> values;
}
