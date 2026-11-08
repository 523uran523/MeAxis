import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Appends crash / uncaught error records to a local file
/// (`MeAxis/errors.log`). Nothing is transmitted anywhere.
class ErrorLogService {
  static const _fileName = 'errors.log';

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  /// Appends a single entry. Safe to call from any thread; errors are swallowed.
  static Future<void> log(String source, Object error, StackTrace? stack) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/errors.log');
      final ts = DateTime.now().toIso8601String();
      final buf = StringBuffer();
      buf.write('[$ts] $source: $error\n');
      if (stack != null) buf.write(stack.toString());
      buf.write('\n---\n');
      await file.writeAsString(buf.toString(), mode: FileMode.append, flush: true);
    } catch (_) {
      // Never propagate logging failures.
    }
  }

  /// Returns the log file if it exists (and is non-empty), otherwise null.
  Future<File?> currentFile() async {
    try {
      final f = await _file();
      if (!await f.exists()) return null;
      final len = await f.length();
      if (len == 0) return null;
      return f;
    } catch (_) {
      return null;
    }
  }

  /// Clears the log (privacy).
  Future<void> clear() async {
    try {
      final f = await _file();
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}