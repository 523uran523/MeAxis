import 'package:intl/intl.dart';

String normalizeAmount(String input) {
  var s = input.trim();
  s = s.replaceAll(' ', '')
      .replaceAll(RegExp(r'[^0-9.,\-+]'), '');
  if (s.isEmpty) return '';
  // Handle (123.45) negative
  if (input.trim().startsWith('(') && input.trim().endsWith(')')) {
    s = '-' + s.replaceAll('(', '').replaceAll(')', '');
  }
  if (s.contains(',') && s.contains('.')) {
    if (s.indexOf(',') > s.indexOf('.')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
  } else if (s.contains(',')) {
    s = s.replaceAll(',', '.');
  }
  return s;
}

DateTime? normalizeDate(String input) {
  input = input.trim();
  if (input.isEmpty) return null;
  // ISO
  try {
    return DateTime.parse(input);
  } catch (_) {}
  // Common dd.mm.yyyy, dd/mm/yyyy
  final dt = RegExp(r'^(\d{1,2})[./](\d{1,2})[./](\d{2,4})$').firstMatch(input);
  if (dt != null) {
    var day = int.parse(dt.group(1)!);
    var month = int.parse(dt.group(2)!);
    var year = int.parse(dt.group(3)!);
    if (year < 100) year += 2000;
    try {
      return DateTime(year, month, day);
    } catch (_) {}
  }
  // mm/dd/yyyy fallback
  try {
    return DateFormat('MM/dd/yyyy').parse(input);
  } catch (_) {}
  try {
    return DateFormat('dd.MM.yyyy').parse(input);
  } catch (_) {}
  return null;
}
