# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\data\models\transaction.dart"
s = open(p, encoding="utf-8").read()

s = s.replace("  final List<String> tags;\n", "  final List<String> tags;\n  final String? importBatchId;\n", 1)
s = s.replace("    this.tags = const [],\n    required this.createdAt,", "    this.tags = const [],\n    this.importBatchId,\n    required this.createdAt,", 1)
s = s.replace("      tags: tags == _unset ? this.tags : tags as List<String>,", "      tags: tags == _unset ? this.tags : tags as List<String>,\n      importBatchId: importBatchId == _unset ? this.importBatchId : importBatchId as String?,", 1)
s = s.replace("    'receipt_path': receiptPath,\n", "    'receipt_path': receiptPath,\n    'import_batch_id': importBatchId,\n", 1)
s = s.replace("        receiptPath: map['receipt_path'] as String?,\n", "        receiptPath: map['receipt_path'] as String?,\n        importBatchId: map['import_batch_id'] as String?,\n", 1)

# ensure _unset consideration not needed; add field to _unset copyWith signature if present
open(p, "w", encoding="utf-8").write(s)
print("ok")
