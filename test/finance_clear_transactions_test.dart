import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/state/finance_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'clearTransactions removes all transactions and resets balances',
    () async {
      final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await AppDatabase.createSchemaForTest(db);
      final appDb = AppDatabase.fromDatabase(db);
      final store = FinanceStore(appDb);
      await store.load();

      final account = store.accounts.first;
      final now = DateTime.now();
      await store.addTransaction(
        FinanceTransaction(
          id: 'tx-1',
          type: TransactionType.income,
          amountMinor: 10000,
          accountId: account.id,
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await store.addTransaction(
        FinanceTransaction(
          id: 'tx-2',
          type: TransactionType.expense,
          amountMinor: 3500,
          accountId: account.id,
          date: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(store.transactions, hasLength(2));
      expect(store.accountById(account.id)!.balanceMinor, 6500);

      await store.clearTransactions();

      expect(store.transactions, isEmpty);
      expect(store.accountById(account.id)!.balanceMinor, 0);
      expect(store.accounts, isNotEmpty);
      expect(store.categories, isNotEmpty);

      await db.close();
    },
  );
}
