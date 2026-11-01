import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';

Future<void> importTransactionsFromCsv(
  BuildContext context,
  FinanceStore store,
) async {
  try {
    final settings = context.read<SettingsController>();
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
      dialogTitle: 'Выбрать выписку',
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    List<List<dynamic>> rows = const CsvDecoder().convert(text);
    if (rows.isNotEmpty && rows.first.length <= 1) {
      rows = CsvDecoder(fieldDelimiter: ';').convert(text);
    }
    if (rows.isEmpty) return;

    final header = rows.first
        .map((e) => e.toString().toLowerCase().trim())
        .toList();
    int idx(List<String> aliases) {
      for (final alias in aliases) {
        final i = header.indexWhere((h) => h == alias || h.contains(alias));
        if (i >= 0) return i;
      }
      return -1;
    }

    final di = idx(['дата', 'date', 'booking', 'операции']);
    final ti = idx(['тип', 'type', 'вид операции', 'operation']);
    final ai = idx(['сумма', 'amount', 'sum']);
    final acci = idx(['счёт', 'счет', 'account', 'карта', 'card']);
    final ci = idx(['категория', 'category', 'mcc']);
    final ni = idx([
      'описание',
      'description',
      'note',
      'comment',
      'назначение',
      'details',
    ]);
    final debitIdx = idx(['debit', 'списание', 'расход', 'withdrawal']);
    final creditIdx = idx(['credit', 'зачисление', 'приход', 'deposit']);

    if (ai < 0 && debitIdx < 0 && creditIdx < 0) {
      await showAppAlert(context, title: 'Нет колонки amount');
      return;
    }

    int count = 0;
    for (var i = 1; i < rows.length; i++) {
      final r = rows[i];
      if (r.isEmpty || r.every((e) => e.toString().trim().isEmpty)) continue;

      int amount = 0;
      bool creditSide = false;
      bool amountNegative = false;
      if (ai >= 0) {
        amount = parseMoneyToMinor(r[ai].toString());
        if (amount < 0) {
          amount = -amount;
          amountNegative = true;
        }
      } else {
        final debit = debitIdx >= 0
            ? parseMoneyToMinor(r[debitIdx].toString())
            : 0;
        final credit = creditIdx >= 0
            ? parseMoneyToMinor(r[creditIdx].toString())
            : 0;
        if (credit > 0 && debit <= 0) {
          amount = credit;
          creditSide = true;
        } else if (debit > 0) {
          amount = debit;
        } else {
          amount = credit;
          creditSide = credit > 0;
        }
      }
      if (amount <= 0) continue;

      String typeStr;
      if (ti >= 0) {
        typeStr = r[ti].toString().toLowerCase();
      } else if (ai < 0 && debitIdx >= 0 && creditIdx >= 0) {
        typeStr = creditSide ? 'income' : 'expense';
      } else if (creditIdx >= 0 && debitIdx < 0) {
        typeStr = 'income';
      } else if (debitIdx >= 0 && creditIdx < 0) {
        typeStr = 'expense';
      } else if (amountNegative) {
        typeStr = 'income';
      } else {
        typeStr = 'expense';
      }
      final type = typeStr.contains('income')
          ? TransactionType.income
          : (typeStr.contains('transfer')
                ? TransactionType.transfer
                : TransactionType.expense);

      Account? acc;
      if (acci >= 0 && store.activeAccounts.isNotEmpty) {
        final name = r[acci].toString().toLowerCase().trim();
        acc = store.activeAccounts
            .where((a) => a.name.toLowerCase() == name)
            .firstOrNull;
      }
      acc ??= store.activeAccounts.isNotEmpty
          ? store.activeAccounts.first
          : null;
      if (acc == null) continue;

      Category? cat;
      if (ci >= 0) {
        final name = r[ci].toString().toLowerCase().trim();
        cat = store.categories
            .where((c) => c.name.toLowerCase() == name)
            .firstOrNull;
      }

      if (cat == null) {
        final haystack = [
          if (ni >= 0) r[ni].toString(),
          if (acci >= 0) r[acci].toString(),
        ].join(' ').toLowerCase();
        for (final rule in settings.categoryRules) {
          if (haystack.contains(rule.keyword.toLowerCase())) {
            cat = store.categoryById(rule.categoryId);
            break;
          }
        }
      }

      DateTime date = DateTime.now();
      if (di >= 0) {
        date = DateTime.tryParse(r[di].toString().trim()) ?? date;
      }

      final tx = FinanceTransaction(
        id: newId(),
        type: type,
        amountMinor: amount,
        accountId: acc.id,
        categoryId: cat?.id,
        date: date,
        note: ni >= 0 ? r[ni].toString() : null,
        tags: const ['import'],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await store.addTransaction(tx);
      count++;
    }

    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Импорт',
        message: 'Импортировано операций: $count',
      );
    }
  } catch (e) {
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Ошибка импорта',
        message: e.toString(),
      );
    }
  }
}
