# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\finance_schema.dart"
s = open(p, encoding="utf-8").read()
old1 = "      receipt_path TEXT,\n      created_at INTEGER NOT NULL,\n"
new1 = "      receipt_path TEXT,\n      import_batch_id TEXT,\n      created_at INTEGER NOT NULL,\n"
s = s.replace(old1, new1, 1)

old2 = "addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');\n"
new2 = old2 + "addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');\n"
assert old2 in s
s = s.replace(old2, new2, 1)

old3 = "      ['receipt_path', 'TEXT'],\n"
new3 = old3 + "      ['import_batch_id', 'TEXT'],\n"
assert old3 in s
s = s.replace(old3, new3, 1)

open(p, "w", encoding="utf-8").write(s)
print("ok")
