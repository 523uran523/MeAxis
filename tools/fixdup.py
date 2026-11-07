# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\shared_schema.dart"
s = open(p, encoding="utf-8").read()
old = """Future<void> migrateV10ToV11(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
}

/// v10 -> v11: батч импорта транзакций.
Future<void> migrateV10ToV11(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
}
"""
new = """/// v10 -> v11: батч импорта транзакций.
Future<void> migrateV10ToV11(DatabaseExecutor db) async {
  await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');
}
"""
assert old in s
s = s.replace(old, new, 1)
open(p, "w", encoding="utf-8").write(s)
print("ok")
