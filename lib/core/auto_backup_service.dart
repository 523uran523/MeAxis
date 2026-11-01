import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/app_database.dart';
import '../state/focus_store.dart';
import '../state/settings_controller.dart';

class AutoBackupService {
  static const taskName = 'focus-auto-backup';

  static Future<({int count, DateTime? latest})> status() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, "FocusBackups"));
      if (!dir.existsSync()) return (count: 0, latest: null);
      final files =
          dir
              .listSync()
              .whereType<File>()
              .where((f) => p.basename(f.path).startsWith('focus-auto-'))
              .toList()
            ..sort(
              (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
            );
      if (files.isEmpty) return (count: 0, latest: null);
      return (count: files.length, latest: files.first.statSync().modified);
    } catch (_) {
      return (count: 0, latest: null);
    }
  }

  static Future<String?> run() async {
    try {
      final database = await AppDatabase.open();
      final settings = await SettingsController.load();
      final store = FocusStore(database, settings);
      await store.load();

      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'FocusBackups'));
      await dir.create(recursive: true);

      final data = store.backupData();
      final stamped = DateFormatForFile.format(DateTime.now());
      final name = 'focus-auto-$stamped.json';
      final file = File(p.join(dir.path, name));
      final encoded = const JsonEncoder.withIndent('  ').convert(data);
      await file.writeAsString(encoded, flush: true);
      // Validate the safety copy before reporting success.
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Неверный формат аварийной копии');
      }

      await _pruneOld(dir);
      await database.close();
      return file.path;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _pruneOld(Directory dir) async {
    final files =
        dir
            .listSync()
            .whereType<File>()
            .where((f) => p.basename(f.path).startsWith('focus-auto-'))
            .toList()
          ..sort(
            (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
          );
    for (var i = 7; i < files.length; i++) {
      try {
        await files[i].delete();
      } catch (_) {}
    }
  }

  static Future<String> createEmergencyBackup() async {
    final path = await run();
    if (path == null) {
      throw Exception('Не удалось создать аварийную копию');
    }
    await validateEmergencyBackup(path);
    return path;
  }

  static Future<void> validateEmergencyBackup(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw const FormatException('Аварийная копия не найдена');
    }
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Неверный формат аварийной копии');
    }
  }

  static Future<void> schedule({int hour = 2}) async {
    // Scheduling actual WorkManager task is done in main.dart already.
    // Keep this method for future per-hour fine-tuning.
  }

  static Future<void> cancel() async {}
}

class DateFormatForFile {
  static String format(DateTime value) {
    final y = value.year.toString().padLeft(4, '0');
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    final h = value.hour.toString().padLeft(2, '0');
    final min = value.minute.toString().padLeft(2, '0');
    return '$y$m$d-$h$min';
  }
}
