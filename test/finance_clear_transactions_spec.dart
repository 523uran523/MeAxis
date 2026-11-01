import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/models/account.dart';
import 'package:meaxis/data/models/category.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/state/finance_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late FinanceStore store;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchemaForTest(db);
    final appDb = AppDatabase.fromDatabase(db);
    store = FinanceStore(appDb);
    await store.load();
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  test(
    'clearTransactions removes transactions but keeps accounts and categories',
    () async {
      final now = DateTime(2026, 10, 15);
      await store.addAccount(
        Account(
          id: 'acc-1',
          name: 'Карта',
          balanceMinor: 100000,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await store.addCategory(
        Category(id: 'cat-1', name: 'Продукты', createdAt: now),
      );
      await store.addTransaction(
        FinanceTransaction(
          id: 'tx-1',
          type: TransactionType.expense,
          amountMinor: 25000,
          accountId: 'acc-1',
          categoryId: 'cat-1',
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(store.transactions, hasLength(1));
      expect(store.accounts, hasLength(2));
      expect(store.categories, isNotEmpty);

      await store.clearTransactions();

      expect(store.transactions, isEmpty);
      final rows = await db.query('fin_transactions');
      expect(rows, isEmpty);
      expect(store.accounts, hasLength(2));
      expect(store.categories, isNotEmpty);
      expect(store.canUndoTransactionDelete, isFalse);
    },
  );
}
