# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\schema\finance_schema.dart"
s = open(p, encoding="utf-8").read()
# This file has two lines with receipt_path; target the first occurrences.
old1 = "      receipt_path TEXT,\n      created_at INTEGER NOT NULL,\n"
new1 = "      receipt_path TEXT,\n      import_batch_id TEXT,\n      created_at INTEGER NOT NULL,\n"
cnt = s.count(old1)
s = s.replace(old1, new1, 1)

# line 433 exact pattern
old2 = "await addColumnIfMissing(db, 'fin_transactions', 'receipt_path', 'TEXT');\n"
new2 = old2 + "await addColumnIfMissing(db, 'fin_transactions', 'import_batch_id', 'TEXT');\n"
assert old2 in s, "old2 miss"
s = s.replace(old2, new2, 1)

old3 = "       ['receipt_path', 'TEXT'],\n"
new3 = old3 + "       ['import_batch_id', 'TEXT'],\n"
assert old3 in s, "old3 miss"
s = s.replace(old3, new3, 1)

open(p, "w", encoding="utf-8").write(s)
print("done cnt", cnt)
