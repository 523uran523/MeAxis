# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\finance_schema.dart"
s = open(p, encoding="utf-8").read()
old = "      receipt_path TEXT,\n      created_at INTEGER NOT NULL,\n"
new = "      receipt_path TEXT,\n      import_batch_id TEXT,\n      created_at INTEGER NOT NULL,\n"
assert old in s
s = s.replace(old, new, 1)

target = "    await addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');\n"
assert target in s
s = s.replace(target, target + "    await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');\n", 1)

target2 = "       ['receipt_path', 'TEXT'],\n"
assert target2 in s
s = s.replace(target2, target2 + "       ['import_batch_id', 'TEXT'],\n", 1)

open(p, "w", encoding="utf-8").write(s)
print("ok")
