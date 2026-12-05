import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/category.dart';
import 'package:meaxis/data/models/financial_task.dart';
import 'package:meaxis/data/repositories/financial_task_repository.dart';
import 'package:meaxis/state/finance_store.dart';
import 'package:meaxis/state/finance_store_methods.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Deterministic in-memory coverage for the planned atomic financial-task
/// payment API. The store is created without a sync repository, so no outbox
/// rows are involved and every assertion reads the database directly.
const _accountId = 'acc-financial-task-atomic';
const _categoryId = 'cat-financial-task-atomic';
const _taskId = 'ft-financial-task-atomic';
const _amountMinor = 12345;
const _initialBalanceMinor = 100000;
const _title = 'Synthetic budget';

class _Fixture {
  _Fixture({required this.db, required this.store, required this.budget});

  final Database db;
  final FinanceStore store;
  final FinancialTask budget;
}

Future<_Fixture> _openFixture() async {
  final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
  await AppDatabase.createSchemaForTest(db);
  final appDb = AppDatabase.fromDatabase(db);
  final store = FinanceStore(appDb);

  // A fixed 2020 timestamp keeps stale-state checks independent of wall time.
  final now = DateTime(2020, 1, 1, 12);
  await store.addAccount(
    Account(
      id: _accountId,
      name: 'Synthetic account',
      balanceMinor: _initialBalanceMinor,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await store.addCategory(
    Category(
      id: _categoryId,
      name: 'Synthetic category',
      type: CategoryType.expense,
      createdAt: now,
    ),
  );

  final budget = FinancialTask(
    id: _taskId,
    amountMinor: _amountMinor,
    accountId: _accountId,
    categoryId: _categoryId,
    createdAt: now,
    updatedAt: now,
  );
  await FinancialTaskRepository(db).save(budget);

  await store.load();

  return _Fixture(db: db, store: store, budget: budget);
}

Future<Map<String, Object?>> _taskRow(Database db) async {
  final rows = await db.query(
    'financial_task',
    where: 'id = ?',
    whereArgs: [_taskId],
  );
  expect(rows, hasLength(1));
  return rows.single;
}

Future<List<Map<String, Object?>>> _transactions(Database db) =>
    db.query('fin_transactions');

Future<List<Map<String, Object?>>> _transactionsById(Database db, String id) =>
    db.query('fin_transactions', where: 'id = ?', whereArgs: [id]);

Future<int> _accountBalance(Database db) async {
  final rows = await db.query(
    'fin_accounts',
    where: 'id = ?',
    whereArgs: [_accountId],
  );
  expect(rows, hasLength(1));
  return (rows.single['balance_minor'] as num).toInt();
}

void _closeFixture(_Fixture fixture) {
  addTearDown(() async {
    fixture.store.dispose();
    await fixture.db.close();
  });
}

Future<bool> _pay(FinanceStore store, FinancialTask expected) async =>
    store.setFinancialTaskPayment(
      expected,
      paid: true,
      accountId: _accountId,
      categoryId: _categoryId,
      title: _title,
    );

Future<bool> _unpay(FinanceStore store, FinancialTask expected) async =>
    store.setFinancialTaskPayment(
      expected,
      paid: false,
      accountId: _accountId,
      categoryId: _categoryId,
      title: _title,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('pay then unpay links one expense and restores the account', () async {
    final fixture = await _openFixture();
    _closeFixture(fixture);

    expect(await _pay(fixture.store, fixture.budget), isTrue);

    final paidRow = await _taskRow(fixture.db);
    expect(paidRow['is_paid'], 1);
    final transactionId = paidRow['transaction_id'] as String?;
    expect(transactionId, isNotNull);

    final transactions = await _transactions(fixture.db);
    expect(transactions, hasLength(1));
    expect(transactions.single['id'], transactionId);
    expect(transactions.single['type'], 'expense');
    expect(transactions.single['amount_minor'], _amountMinor);
    expect(transactions.single['account_id'], _accountId);
    expect(transactions.single['category_id'], _categoryId);
    expect(
      await _accountBalance(fixture.db),
      _initialBalanceMinor - _amountMinor,
    );

    expect(await _unpay(fixture.store, FinancialTask.fromMap(paidRow)), isTrue);

    final unpaidRow = await _taskRow(fixture.db);
    expect(unpaidRow['is_paid'], 0);
    expect(unpaidRow['transaction_id'], isNull);
    expect(await _transactionsById(fixture.db, transactionId!), isEmpty);
    expect(await _accountBalance(fixture.db), _initialBalanceMinor);
  });

  test('duplicate concurrent payments with one snapshot settle once', () async {
    final fixture = await _openFixture();
    _closeFixture(fixture);

    final results = await Future.wait([
      _pay(fixture.store, fixture.budget),
      _pay(fixture.store, fixture.budget),
    ]);

    expect(results.where((paid) => paid).length, 1);
    expect(results.where((paid) => !paid).length, 1);

    final transactions = await _transactions(fixture.db);
    expect(transactions, hasLength(1));
    expect(transactions.single['type'], 'expense');
    expect(transactions.single['amount_minor'], _amountMinor);
    expect(
      await _accountBalance(fixture.db),
      _initialBalanceMinor - _amountMinor,
    );

    final row = await _taskRow(fixture.db);
    expect(row['is_paid'], 1);
    expect(row['transaction_id'], transactions.single['id']);
  });

  test('stale unpay cannot delete the newer transaction link', () async {
    final fixture = await _openFixture();
    _closeFixture(fixture);

    expect(await _pay(fixture.store, fixture.budget), isTrue);

    final paidRow = await _taskRow(fixture.db);
    final transactionId = paidRow['transaction_id'] as String;
    final balanceAfterPay = await _accountBalance(fixture.db);

    // The original unpaid snapshot is stale after the payment above.
    expect(await _unpay(fixture.store, fixture.budget), isFalse);

    final row = await _taskRow(fixture.db);
    expect(row['is_paid'], 1);
    expect(row['transaction_id'], transactionId);
    expect(await _transactionsById(fixture.db, transactionId), hasLength(1));
    expect(await _accountBalance(fixture.db), balanceAfterPay);
  });

  test('failed financial_task update rolls back account, tx and task', () async {
    final fixture = await _openFixture();
    _closeFixture(fixture);

    await fixture.db.execute('''
      CREATE TRIGGER fail_financial_task_payment
      BEFORE UPDATE ON financial_task
      WHEN NEW.is_paid = 1
      BEGIN
        SELECT RAISE(ABORT, 'injected financial_task update failure');
      END
    ''');

    await expectLater(_pay(fixture.store, fixture.budget), throwsA(anything));

    final row = await _taskRow(fixture.db);
    expect(row['is_paid'], 0);
    expect(row['transaction_id'], isNull);
    expect(await _transactions(fixture.db), isEmpty);
    expect(await _accountBalance(fixture.db), _initialBalanceMinor);
  });

  test('deleting a paid budget restores balance and soft-deletes it', () async {
    final fixture = await _openFixture();
    _closeFixture(fixture);

    expect(await _pay(fixture.store, fixture.budget), isTrue);

    final paidRow = await _taskRow(fixture.db);
    final transactionId = paidRow['transaction_id'] as String;

    expect(
      await fixture.store.deleteFinancialTask(FinancialTask.fromMap(paidRow)),
      isTrue,
    );

    final row = await _taskRow(fixture.db);
    expect(row['deleted_at'], isNotNull);
    expect(await _transactionsById(fixture.db, transactionId), isEmpty);
    expect(await _accountBalance(fixture.db), _initialBalanceMinor);
  });
}