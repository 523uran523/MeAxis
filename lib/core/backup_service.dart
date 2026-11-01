import 'dart:convert';
import 'dart:typed_data';

import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/models/account.dart';
import '../data/models/category.dart';
import '../data/models/transaction.dart';

class BackupService {
  static Future<bool> saveJson(Map<String, dynamic> data) async {
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final bytes = Uint8List.fromList(utf8.encode(json));
    final name =
        'finance-backup-${DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now())}.json';

    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: 'Сохранить резервную копию',
    );

    return uri != null;
  }

  static Future<Map<String, dynamic>?> pickJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      dialogTitle: 'Выбрать резервную копию',
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('Файл не является корректным JSON');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Корневой элемент файла должен быть объектом JSON',
      );
    }
    return decoded;
  }

  static Future<bool> saveTransactionsCsv(
    List<FinanceTransaction> transactions, {
    List<Account> accounts = const [],
    List<Category> categories = const [],
  }) async {
    Account? accountById(String id) {
      for (final a in accounts) {
        if (a.id == id) return a;
      }
      return null;
    }

    Category? categoryById(String id) {
      for (final c in categories) {
        if (c.id == id) return c;
      }
      return null;
    }

    final rows = <List<dynamic>>[
      ['Дата', 'Тип', 'Сумма', 'Счёт', 'Категория', 'Заметка'],
      for (final t in transactions)
        [
          DateFormat('yyyy-MM-dd HH:mm').format(t.date),
          t.type.name,
          (t.amountMinor / 100.0).toStringAsFixed(2),
          accountById(t.accountId)?.name ?? t.accountId,
          t.categoryId == null
              ? ''
              : (categoryById(t.categoryId!)?.name ?? t.categoryId!),
          t.note ?? '',
        ],
    ];

    final csv = const CsvEncoder().convert(rows);
    final bytes = Uint8List.fromList(utf8.encode(csv));
    final name =
        'finance-transactions-${DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now())}.csv';

    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'text/csv',
      dialogTitle: 'Экспорт операций',
    );

    return uri != null;
  }

  static Future<String?> saveAutoJson(Map<String, dynamic> data) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'finance-autobackup.json'));
      final json = const JsonEncoder.withIndent('  ').convert(data);
      await file.writeAsString(json);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> saveEmergencyJson(Map<String, dynamic> data) async {
    try {
      final dir = await getApplicationSupportDirectory();
      await dir.create(recursive: true);
      final stamp = DateFormat('yyyy-MM-dd-HHmmss').format(DateTime.now());
      final file = File(p.join(dir.path, 'finance-emergency-$stamp.json'));
      final json = const JsonEncoder.withIndent('  ').convert(data);
      await file.writeAsString(json, flush: true);
      // Validate the safety copy immediately after writing it.
      await readJsonFile(file.path);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  static Future<String> createEmergencyBackup(Map<String, dynamic> data) async {
    final path = await saveEmergencyJson(data);
    if (path == null) {
      throw Exception('Не удалось создать аварийную копию');
    }
    return path;
  }

  static Future<Map<String, dynamic>> readJsonFile(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FormatException('Аварийная копия не найдена');
    }
    final bytes = await file.readAsBytes();
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Неверный формат файла резервной копии');
    }
    return decoded;
  }

  static Future<void> validateEmergencyBackup(String path) async {
    await readJsonFile(path);
  }
}
