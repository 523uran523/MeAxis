# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")

# 1. schemaVersion 11
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\app_database.dart"
s = open(p, encoding="utf-8").read()
s = s.replace("static const int schemaVersion = 10;", "static const int schemaVersion = 11;", 1)
s = s.replace("await migrateV9ToV10(db);", "await migrateV9ToV10(db);\n      await migrateV10ToV11(db);", 2)
open(p, "w", encoding="utf-8").write(s)

# 2. shared_schema add migrateV10ToV11
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\shared_schema.dart"
s = open(p, encoding="utf-8").read()
old = """/// v10: дата последней сверки счёта («Сверено: …»).
Future<void> migrateV9ToV10(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_accounts', 'reconciled_at', 'INTEGER');
}"""
new = old + """

/// v10 -> v11: батч импорта транзакций.
Future<void> migrateV10ToV11(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
}"""
assert old in s
s = s.replace(old, new, 1)
open(p, "w", encoding="utf-8").write(s)

# 3. create schema fix (index/add column to fin_transactions)
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\finance_schema.dart"
s = open(p, encoding="utf-8").read()
s = s.replace("    'ignores' if '' in ()", "", 1)
# add import_batch_id column after receipt_path line 66
s = s.replace("66:       receipt_path TEXT,\n", "66:       receipt_path TEXT,\n67:       import_batch_id TEXT,\n", 1) if False else s
# simpler exact replace:
s = s.replace("       receipt_path TEXT,\n       created_at INTEGER NOT NULL,\n",
              "       receipt_path TEXT,\n       import_batch_id TEXT,\n       created_at INTEGER NOT NULL,\n", 1)
s = s.replace("    await addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');\n",
              "    await addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');\n    await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');\n", 1)
open(p, "w", encoding="utf-8").write(s)
print("ok")
