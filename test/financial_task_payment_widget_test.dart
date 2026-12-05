import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:meaxis/app/theme/app_theme.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/category.dart';
import 'package:meaxis/data/models/financial_task.dart';
import 'package:meaxis/data/repositories/financial_task_repository.dart';
import 'package:meaxis/features/meaxis/financial_tasks_screen.dart';
import 'package:meaxis/l10n/app_localizations.dart';
import 'package:meaxis/state/finance_store.dart';
import 'package:meaxis/state/focus_store.dart';
import 'package:meaxis/state/settings_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Harness {
  _Harness({
    required this.db,
    required this.appDb,
    required this.finance,
    required this.focus,
    required this.settings,
  });

  final Database db;
  final AppDatabase appDb;
  final FinanceStore finance;
  final FocusStore focus;
  final SettingsController settings;

  Future<void> dispose() async {
    finance.dispose();
    focus.dispose();
    await db.close();
  }
}

class _Seed {
  const _Seed({
    required this.accountId,
    required this.financialTaskId,
    required this.amountMinor,
    required this.initialBalance,
  });

  final String accountId;
  final String financialTaskId;
  final int amountMinor;
  final int initialBalance;
}

class _BudgetState {
  const _BudgetState({
    required this.isPaid,
    required this.transactionId,
    required this.updatedAt,
    required this.transactionIds,
  });

  final bool isPaid;
  final String? transactionId;
  final int updatedAt;
  final List<String> transactionIds;

  String get signature =>
      '$isPaid|$transactionId|$updatedAt|${transactionIds.join(',')}';
}

Future<_Harness> _createHarness() async {
  final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
  await AppDatabase.createSchemaForTest(db);
  final appDb = AppDatabase.fromDatabase(db);
  final settings = await SettingsController.load();
  final finance = FinanceStore(appDb, settings: settings);
  final focus = FocusStore(appDb, settings);
  await finance.load();
  await focus.load();
  return _Harness(
    db: db,
    appDb: appDb,
    finance: finance,
    focus: focus,
    settings: settings,
  );
}

Future<_Seed> _seedSyntheticTask(_Harness harness) async {
  const accountId = 'acc-financial-task-test';
  const categoryId = 'cat-financial-task-test';
  const financialTaskId = 'ft-financial-task-test';
  const amountMinor = 12345;
  const initialBalance = 1000000;
  final now = DateTime(2026, 11, 14, 12);

  await harness.finance.addAccount(
    Account(
      id: accountId,
      name: 'Тестовый счёт',
      balanceMinor: initialBalance,
      createdAt: now,
      updatedAt: now,
    ),
  );
  await harness.finance.addCategory(
    Category(
      id: categoryId,
      name: 'Тестовая категория',
      type: CategoryType.expense,
      createdAt: now,
    ),
  );
  await FinancialTaskRepository(harness.db).save(
    FinancialTask(
      id: financialTaskId,
      amountMinor: amountMinor,
      accountId: accountId,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
    ),
  );

  return const _Seed(
    accountId: accountId,
    financialTaskId: financialTaskId,
    amountMinor: amountMinor,
    initialBalance: initialBalance,
  );
}

Widget _host(Database db, FinanceStore finance, FocusStore focus) {
  return MultiProvider(
    providers: [
      Provider<Database>.value(value: db),
      ChangeNotifierProvider<FinanceStore>.value(value: finance),
      ChangeNotifierProvider<FocusStore>.value(value: focus),
    ],
    child: CupertinoApp(
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildCupertinoTheme(Brightness.light),
      home: const FinancialTasksScreen(),
    ),
  );
}

Future<void> _pumpAsync(WidgetTester tester, {int turns = 20}) async {
  for (var i = 0; i < turns; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

Future<void> _waitForScreen(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 40; i++) {
    if (find.byType(CupertinoSwitch).evaluate().isNotEmpty) return;
    await _pumpAsync(tester, turns: 1);
  }
  fail('FinancialTasksScreen did not finish loading');
}

Future<void> _waitForSwitchValue(WidgetTester tester, bool expected) async {
  for (var i = 0; i < 40; i++) {
    final paymentSwitch = find.byType(CupertinoSwitch);
    if (paymentSwitch.evaluate().isNotEmpty &&
        tester.widget<CupertinoSwitch>(paymentSwitch).value == expected) {
      return;
    }
    await _pumpAsync(tester, turns: 1);
  }
  fail('Payment switch did not reach $expected');
}

/// Reads every field the payment flow can change. Polling it lets the test wait
/// until both concurrent writes (or the single write in the happy path) have
/// actually reached the database instead of guessing with a delay.
Future<_BudgetState> _budgetState(
  WidgetTester tester,
  Database db,
  String taskId,
) {
  return _io(tester, () async {
    final taskRows = await db.query(
      'financial_task',
      where: 'id = ?',
      whereArgs: [taskId],
    );
    final task = taskRows.single;
    final transactions = await db.query('fin_transactions');
    final transactionIds = transactions
        .where(
          (row) => (row['tags'] as String? ?? '')
              .split(',')
              .contains('budget-task'),
        )
        .map((row) => row['id'] as String)
        .toList();
    return _BudgetState(
      isPaid: (task['is_paid'] as num).toInt() == 1,
      transactionId: task['transaction_id'] as String?,
      updatedAt: (task['updated_at'] as num).toInt(),
      transactionIds: transactionIds,
    );
  });
}

Future<void> _waitForStableBudgetState(
  WidgetTester tester,
  Database db,
  String taskId, {
  required bool expectPaid,
}) async {
  _BudgetState? previous;
  var stableTurns = 0;
  for (var i = 0; i < 200; i++) {
    final state = await _budgetState(tester, db, taskId);
    final reachedTarget =
        state.isPaid == expectPaid &&
        (expectPaid
            ? state.transactionIds.isNotEmpty
            : state.transactionIds.isEmpty);
    if (reachedTarget && state.signature == previous?.signature) {
      stableTurns++;
      if (stableTurns >= 20) return;
    } else {
      previous = state;
      stableTurns = 0;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    await tester.pump();
  }
  fail('Budget payment state did not settle as paid=$expectPaid');
}

/// Runs real async work (sqflite FFI file IO, store loads) outside the fake
/// async zone that [WidgetTester] installs. Awaiting this work directly inside
/// a widget test hangs because the IO completions are driven by the real event
/// loop, which the fake clock never yields to.
Future<T> _io<T>(WidgetTester tester, Future<T> Function() action) async {
  final result = await tester.runAsync(action);
  if (result == null) {
    throw StateError('tester.runAsync completed without a value');
  }
  return result;
}

/// Same as [_io], but for teardown work that only needs to complete.
Future<void> _disposeHarness(WidgetTester tester, _Harness harness) async {
  await tester.runAsync(harness.dispose);
}

/// Query + filter wrapper: every DB read must run outside fake async.
Future<List<Map<String, Object?>>> _budgetTransactions(
  WidgetTester tester,
  Database db,
) {
  return _io(tester, () async {
    final rows = await db.query('fin_transactions');
    return rows
        .where(
          (row) =>
              (row['tags'] as String? ?? '').split(',').contains('budget-task'),
        )
        .toList();
  });
}

Future<Map<String, Object?>> _financialTaskRow(
  WidgetTester tester,
  Database db,
  String id,
) {
  return _io(tester, () async {
    final rows = await db.query(
      'financial_task',
      where: 'id = ?',
      whereArgs: [id],
    );
    expect(rows, hasLength(1));
    return rows.single;
  });
}

Future<int> _accountBalance(WidgetTester tester, Database db, String id) {
  return _io(tester, () async {
    final rows = await db.query(
      'fin_accounts',
      where: 'id = ?',
      whereArgs: [id],
    );
    expect(rows, hasLength(1));
    return (rows.single['balance_minor'] as num).toInt();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('ru');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'double-tapping payment before the async write completes creates one '
    'linked transaction and debits the account once',
    (tester) async {
      final harness = await _io(tester, _createHarness);
      addTearDown(() => _disposeHarness(tester, harness));
      final seed = await _io(tester, () => _seedSyntheticTask(harness));

      await tester.pumpWidget(
        _host(harness.db, harness.finance, harness.focus),
      );
      await _waitForScreen(tester);

      // A real double tap hits onChanged twice before the first async write
      // rebuilds the list. Invoking the same switch callback synchronously
      // makes that interleaving deterministic without a fake database.
      final paymentSwitch = tester.widget<CupertinoSwitch>(
        find.byType(CupertinoSwitch),
      );
      paymentSwitch.onChanged!(true);
      paymentSwitch.onChanged!(true);

      await _waitForStableBudgetState(
        tester,
        harness.db,
        seed.financialTaskId,
        expectPaid: true,
      );

      final transactions = await _budgetTransactions(tester, harness.db);
      expect(
        transactions,
        hasLength(1),
        reason: 'The payment switch must not create duplicate linked payments',
      );

      final taskRow = await _financialTaskRow(
        tester,
        harness.db,
        seed.financialTaskId,
      );
      expect(taskRow['is_paid'], 1);
      final linkedTransactionId = taskRow['transaction_id'] as String?;
      expect(linkedTransactionId, isNotNull);
      expect(transactions.single['id'], linkedTransactionId);

      expect(
        await _accountBalance(tester, harness.db, seed.accountId),
        seed.initialBalance - seed.amountMinor,
        reason: 'The account must be debited exactly once',
      );
    },
  );

  testWidgets(
    'pay then unpay restores the account and survives a store reload',
    (tester) async {
      final harness = await _io(tester, _createHarness);
      addTearDown(() => _disposeHarness(tester, harness));
      final seed = await _io(tester, () => _seedSyntheticTask(harness));

      await tester.pumpWidget(
        _host(harness.db, harness.finance, harness.focus),
      );
      await _waitForScreen(tester);

      await tester.tap(find.byType(CupertinoSwitch));
      await _waitForStableBudgetState(
        tester,
        harness.db,
        seed.financialTaskId,
        expectPaid: true,
      );
      await _waitForSwitchValue(tester, true);

      var transactions = await _budgetTransactions(tester, harness.db);
      expect(transactions, hasLength(1));
      var taskRow = await _financialTaskRow(
        tester,
        harness.db,
        seed.financialTaskId,
      );
      expect(taskRow['is_paid'], 1);
      expect(taskRow['transaction_id'], transactions.single['id']);
      expect(
        await _accountBalance(tester, harness.db, seed.accountId),
        seed.initialBalance - seed.amountMinor,
      );

      await tester.tap(find.byType(CupertinoSwitch));
      await _waitForStableBudgetState(
        tester,
        harness.db,
        seed.financialTaskId,
        expectPaid: false,
      );
      await _waitForSwitchValue(tester, false);

      transactions = await _budgetTransactions(tester, harness.db);
      expect(transactions, isEmpty);
      taskRow = await _financialTaskRow(
        tester,
        harness.db,
        seed.financialTaskId,
      );
      expect(taskRow['is_paid'], 0);
      expect(taskRow['transaction_id'], isNull);
      expect(
        await _accountBalance(tester, harness.db, seed.accountId),
        seed.initialBalance,
      );

      // Re-open the screen with fresh stores over the same in-memory database.
      final reloaded = await _io(tester, () async {
        final reloadedFinance = FinanceStore(
          harness.appDb,
          settings: harness.settings,
        );
        final reloadedFocus = FocusStore(harness.appDb, harness.settings);
        await reloadedFinance.load();
        await reloadedFocus.load();
        return (finance: reloadedFinance, focus: reloadedFocus);
      });
      addTearDown(() {
        reloaded.finance.dispose();
        reloaded.focus.dispose();
      });

      await tester.pumpWidget(
        _host(harness.db, reloaded.finance, reloaded.focus),
      );
      await _waitForScreen(tester);
      await _waitForSwitchValue(tester, false);

      expect(
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
        isFalse,
      );
      expect(await _budgetTransactions(tester, harness.db), isEmpty);
      final reloadedTaskRow = await _financialTaskRow(
        tester,
        harness.db,
        seed.financialTaskId,
      );
      expect(reloadedTaskRow['is_paid'], 0);
      expect(reloadedTaskRow['transaction_id'], isNull);
      expect(
        await _accountBalance(tester, harness.db, seed.accountId),
        seed.initialBalance,
      );
    },
  );
}
