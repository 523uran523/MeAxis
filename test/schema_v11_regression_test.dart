import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/data/app_database.dart';
import 'package:meaxis/data/schema/schema_utils.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const int _kTimestamp = 1700000000000;
const String _kAccountId = 'acc-1';
const String _kTransactionId = 'tx-1';

Future<void> _insertDummyFinanceRecord(Database db) async {
  await db.insert('fin_accounts', <String, Object?>{
    'id': _kAccountId,
    'name': 'Cash Wallet',
    'type': 'cash',
    'currency': 'RUB',
    'balance_minor': 500000,
    'color': 4278255359,
    'icon': 0,
    'is_archived': 0,
    'created_at': _kTimestamp,
    'updated_at': _kTimestamp,
  });

  await db.insert('fin_transactions', <String, Object?>{
    'id': _kTransactionId,
    'type': 'expense',
    'amount_minor': 25000,
    'account_id': _kAccountId,
    'date': _kTimestamp,
    'note': 'Deterministic v10 transaction',
    'created_at': _kTimestamp,
    'updated_at': _kTimestamp,
  });
}

Future<void> _verifyPreservedRecord(Database db) async {
  final accountRows = await db.query(
    'fin_accounts',
    where: 'id = ?',
    whereArgs: <Object?>[_kAccountId],
  );
  expect(accountRows, hasLength(1));
  expect(accountRows.single['name'], 'Cash Wallet');
  expect(accountRows.single['balance_minor'], 500000);

  final txRows = await db.query(
    'fin_transactions',
    where: 'id = ?',
    whereArgs: <Object?>[_kTransactionId],
  );
  expect(txRows, hasLength(1));
  expect(txRows.single['type'], 'expense');
  expect(txRows.single['amount_minor'], 25000);
  expect(txRows.single['account_id'], _kAccountId);
  expect(txRows.single['note'], 'Deterministic v10 transaction');
  expect(txRows.single['import_batch_id'], isNull);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Schema v11 import_batch_id regression', () {
    late Database db;

    setUp(() async {
      db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'createSchemaForTest creates fin_transactions.import_batch_id',
      () async {
        await AppDatabase.createSchemaForTest(db);

        final columns = await tableColumns(db, 'fin_transactions');
        expect(columns, contains('import_batch_id'));
      },
    );

    for (final oldVersion in [9, 10]) {
      test(
        'upgrade from v$oldVersion restores import_batch_id and preserves row',
        () async {
          await AppDatabase.createSchemaForTest(db);
          await db.execute(
            'ALTER TABLE fin_transactions DROP COLUMN import_batch_id',
          );
          expect(
            await tableColumns(db, 'fin_transactions'),
            isNot(contains('import_batch_id')),
          );

          await _insertDummyFinanceRecord(db);

          await AppDatabase.upgradeSchemaForTest(db, oldVersion, 11);

          expect(
            await tableColumns(db, 'fin_transactions'),
            contains('import_batch_id'),
          );
          await _verifyPreservedRecord(db);
        },
      );
    }

    test('repairLegacyTableNames restores missing import_batch_id and is idempotent', () async {
      await AppDatabase.createSchemaForTest(db);
      await db.execute(
        'ALTER TABLE fin_transactions DROP COLUMN import_batch_id',
      );
      expect(
        await tableColumns(db, 'fin_transactions'),
        isNot(contains('import_batch_id')),
      );

      await _insertDummyFinanceRecord(db);

      await AppDatabase.repairLegacyTableNames(db);

      expect(
        await tableColumns(db, 'fin_transactions'),
        contains('import_batch_id'),
      );
      await _verifyPreservedRecord(db);

      await AppDatabase.repairLegacyTableNames(db);
      await AppDatabase.upgradeSchemaForTest(db, 10, 11);

      expect(
        await tableColumns(db, 'fin_transactions'),
        contains('import_batch_id'),
      );
      await _verifyPreservedRecord(db);
    });
  });
}
