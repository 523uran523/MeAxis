import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'csv_column_mapper.dart';
import 'csv_normalizer.dart';
import 'csv_parser.dart';
import '../../core/licensing/license_service.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';

class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key, required this.store});
  final FinanceStore store;

  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  List<List<dynamic>> _rows = const [];
  Map<String, int> _mapping = {};
  bool _hasHeader = true;
  String? _fileName;

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (result.isEmpty) return;
    final file = result.first;
    String text;
    if (file.path != null) {
      text = await File(file.path!).readAsString();
    } else {
      return;
    }
    final parsed = CsvParser.parse(text, delimiter: _detectDelimiter(text));
    final mapper = CsvColumnMapper(parsed.isNotEmpty ? parsed.first.map((e) => e.toString()).toList() : const []);
    setState(() {
      _rows = parsed;
      _mapping = mapper.autoMap();
      _fileName = file.name;
    });
  }

  String _detectDelimiter(String text) {
    final sample = text.split('\n').take(5).join('\n');
    final commas = ','.allMatches(sample).length;
    final semis = ';'.allMatches(sample).length;
    final tabs = '\t'.allMatches(sample).length;
    return {',': commas, ';': semis, '\t': tabs}.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  List<String> get _headers {
    if (_rows.isEmpty) return const [];
    if (_hasHeader) {
      return _rows.first.map((e) => e.toString()).toList();
    }
    return List.generate(_rows.first.length, (i) => 'Колонка ${i + 1}');
  }

  List<List<dynamic>> get _dataRows {
    if (_rows.length <= 1 && _hasHeader) return const [];
    final start = _hasHeader ? 1 : 0;
    return _rows.sublist(start);
  }

  int? _col(String field) => _mapping[field];

  Future<void> _runImport({bool dryRun = false}) async {
    final dateIdx = _col('date'), amountIdx = _col('amount');
    if (dateIdx == null || amountIdx == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Выберите обязательные колонки: дата и сумма')));
      }
      return;
    }
    final noteIdx = _col('note');
    final categoryIdx = _col('category');
    final accountIdx = _col('account');
    final typeIdx = _col('type');

    final categoryByName = <String, Category>{};
    for (final c in widget.store.categories) {
      categoryByName[c.name.trim().toLowerCase()] = c;
    }
    final accountByName = <String, Account>{};
    for (final a in widget.store.accounts) {
      accountByName[a.name.trim().toLowerCase()] = a;
    }

    final txs = <FinanceTransaction>[];
    final List<String> errors = [];
    for (final row in _dataRows) {
      try {
        final dt = normalizeDate(row[dateIdx].toString());
        if (dt == null) throw FormatException('дата');
        final amountStr = normalizeAmount(row[amountIdx].toString());
        final amountDouble = double.tryParse(amountStr);
        if (amountDouble == null) throw FormatException('сумма');
        final amountMinor = (amountDouble * 100).round();

        final note = noteIdx != null ? row[noteIdx].toString().trim() : '';
        var typeStr = (typeIdx != null) ? row[typeIdx].toString().toLowerCase().trim() : '';
        final type = (typeStr.contains('доход') || typeStr == 'income' || amountMinor > 0 && typeStr.isEmpty)
            ? TransactionType.income
            : TransactionType.expense;
        final absAmount = amountMinor.abs();

        String? catId;
        if (categoryIdx != null) {
          final name = row[categoryIdx].toString().trim().toLowerCase();
          catId = categoryByName[name]?.id;
        }
        String? accId = widget.store.accounts.isNotEmpty ? widget.store.accounts.first.id : null;
        if (accountIdx != null) {
          final name = row[accountIdx].toString().trim().toLowerCase();
          accId = accountByName[name]?.id ?? accId;
        }

        txs.add(FinanceTransaction(
          id: 'imp_${DateTime.now().microsecondsSinceEpoch}_${txs.length}',
          type: type,
          amountMinor: absAmount,
          accountId: accId!,
          categoryId: catId,
          date: dt,
          note: note.isEmpty ? null : note,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ));
      } catch (e) {
        errors.add(e.toString());
      }
    }

    if (dryRun) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Готово: ${txs.length} транзакций, ошибок: ${errors.length}'),
        ));
      }
      return;
    }
    if (txs.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Нечего импортировать')));
      }
      return;
    }
    final batchId = 'batch_${DateTime.now().microsecondsSinceEpoch}';
    final txs2 = txs.map((t) => t.copyWith(importBatchId: batchId)).toList();
    
    try {
        await widget.store.importTransactions(txs2, batchId);
    } catch (e) {
        if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка импорта: $e')));
        }
        return;
    }

    if (mounted) {
      _showUndo(batchId, txs2.length);
    }
  }

  void _showUndo(String batchId, int count) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Импортировано $count транзакций'),
      action: SnackBarAction(
        label: 'Отменить',
        onPressed: () async {
          await widget.store.deleteImportBatch(batchId);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Импорт отменён')));
          }
        },
      ),
      duration: const Duration(seconds: 8),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final rows = _dataRows;
    final premium = context.watch<LicenseService>().isPremium;
    final limit = premium ? rows.length : 30;
    final displayed = rows.take(limit).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Импорт CSV')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.file_open),
            title: Text(_fileName ?? 'Выберите файл CSV'),
            onTap: _pickFile,
          ),
          SwitchListTile(
            title: const Text('Есть заголовок'),
            value: _hasHeader,
            onChanged: (v) => setState(() => _hasHeader = v),
          ),
          ..._mappingSection(),
          const SizedBox(height: 8),
          Row(
            children: [
              ElevatedButton(
                onPressed: () => _runImport(dryRun: true),
                child: const Text('Проверка'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _runImport(dryRun: false),
                child: const Text('Импортировать'),
              ),
            ],
          ),
          if (!premium && rows.length > 30) ...[
            const SizedBox(height: 8),
            const Text('Бесплатно: до 30 строк. Обновитесь для полной импорта.'),
          ],
          const SizedBox(height: 16),
          if (_rows.isNotEmpty) ...[
            Text('Предпросмотр (${displayed.length}/${rows.length})', style: Theme.of(context).textTheme.titleMedium),
            const Divider(),
            ...displayed.take(15).map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(r.map((e) => e.toString()).join(' | ')),
                )),
          ],
        ],
      ),
    );
  }

  List<Widget> _mappingSection() {
    if (_headers.isEmpty) return const [];
    return [
      const Text('Сопоставление колонок:'),
      for (final field in ['date', 'amount', 'note', 'category', 'account', 'type']) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: DropdownButtonFormField<int?>(
            initialValue: _mapping[field] == -1 ? null : _mapping[field],
            decoration: InputDecoration(labelText: field),
            items: [
              const DropdownMenuItem(value: null, child: Text('—')),
              for (int i = 0; i < _headers.length; i++)
                DropdownMenuItem(value: i, child: Text(_headers[i])),
            ],
            onChanged: (v) => setState(() => _mapping[field] = v ?? -1),
          ),
        ),
      ],
    ];
  }
}
