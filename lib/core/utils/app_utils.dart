import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';

String newDeterministicId(String namespace, String name) {
  // Produces a stable UUID-like value for idempotent records. Use for
  // auto-generated recurring transactions so two devices converge on one row.
  final digest = sha256.convert(utf8.encode('$namespace:$name'));
  final hex = digest.toString();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '5${hex.substring(13, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
}

String newId() {
  // RFC 4122 v4 UUID. Keeps existing call sites working while making new
  // records sync-friendly (stable, globally unique, backend-compatible).
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
      '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
}

String formatMinutes(int minutes) {
  if (minutes <= 0) return '0 мин';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest мин';
  if (rest == 0) return '$hours ч';
  return '$hours ч $rest мин';
}

String pluralRu(int value, List<String> forms) {
  final abs = value.abs() % 100;
  if (abs >= 11 && abs <= 14) return forms[2];

  switch (abs % 10) {
    case 1:
      return forms[0];
    case 2:
    case 3:
    case 4:
      return forms[1];
    default:
      return forms[2];
  }
}

String booksWord(int value) => pluralRu(value, ['книга', 'книги', 'книг']);
String pagesWord(int value) =>
    pluralRu(value, ['страница', 'страницы', 'страниц']);
String sessionsWord(int value) =>
    pluralRu(value, ['сессия', 'сессии', 'сессий']);
String daysWord(int value) => pluralRu(value, ['день', 'дня', 'дней']);
String weeksWord(int value) => pluralRu(value, ['неделя', 'недели', 'недель']);
String monthsWord(int value) => pluralRu(value, ['месяц', 'месяца', 'месяцев']);

DateTime? parseDateOrNull(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final normalized = value.trim().replaceAll('/', '-');
  return DateTime.tryParse(normalized);
}

String formatDay(DateTime date) => DateFormat('d MMM', 'ru').format(date);

String formatFullDate(DateTime date) =>
    DateFormat('d MMMM y', 'ru').format(date);

String formatMonthShort(int month) =>
    DateFormat('LLL', 'ru').format(DateTime(2020, month)).replaceAll('.', '');

String formatNumber(num value) =>
    NumberFormat.decimalPattern('ru').format(value);

String formatMoney(int minor, {String currency = 'RUB'}) {
  final symbol = switch (currency) {
    'RUB' || 'RUR' => '₽',
    'USD' => '\$',
    'EUR' => '€',
    _ => currency,
  };
  return NumberFormat.currency(
    locale: 'ru',
    symbol: symbol,
    decimalDigits: 2,
  ).format(minor / 100.0);
}

String formatIsoDay(DateTime? date) =>
    date == null ? '' : DateFormat('yyyy-MM-dd').format(date);

String dayKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

String pluralShelfCount(int count) =>
    '${formatNumber(count)} ${booksWord(count)}';

double clamp01(double value) => value.clamp(0.0, 1.0);

int clampInt(int value, int min, int max) =>
    value < min ? min : (value > max ? max : value);

String timerLabel(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}

int parseMoneyToMinor(String text) {
  final normalized = text.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (normalized.isEmpty) return 0;
  final value = _evaluateExpression(normalized) ?? 0.0;
  return (value * 100).round();
}

/// Разбирает сумму, возвращая null вместо 0 при некорректном вводе.
int? tryParseMoneyToMinor(String text) {
  final normalized = text.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  final value = _evaluateExpression(normalized);
  if (value == null) return null;
  return (value * 100).round();
}

double? _evaluateExpression(String s) {
  try {
    final parser = _ExprParser(s);
    final v = parser.parse();
    if (!v.isFinite) return null;
    return v;
  } catch (_) {
    return double.tryParse(s);
  }
}

class _ExprParser {
  _ExprParser(this._src);
  final String _src;
  int _pos = 0;

  double parse() {
    final v = _parseExpr();
    _skipSpaces();
    if (_pos != _src.length) throw FormatException('unexpected');
    return v;
  }

  double _parseExpr() {
    var v = _parseTerm();
    while (true) {
      _skipSpaces();
      if (_match('+')) {
        v += _parseTerm();
      } else if (_match('-')) {
        v -= _parseTerm();
      } else {
        break;
      }
    }
    return v;
  }

  double _parseTerm() {
    var v = _parseFactor();
    while (true) {
      _skipSpaces();
      if (_match('*')) {
        v *= _parseFactor();
      } else if (_match('/')) {
        final d = _parseFactor();
        if (d == 0) throw FormatException('div0');
        v /= d;
      } else {
        break;
      }
    }
    return v;
  }

  double _parseFactor() {
    _skipSpaces();
    if (_match('(')) {
      final v = _parseExpr();
      _skipSpaces();
      if (!_match(')')) throw FormatException('paren');
      return v;
    }
    if (_match('-')) {
      return -_parseFactor();
    }
    if (_match('+')) {
      return _parseFactor();
    }
    final start = _pos;
    while (_pos < _src.length && (_isDigit(_src[_pos]) || _src[_pos] == '.')) {
      _pos++;
    }
    if (_pos == start) throw FormatException('number');
    final token = _src.substring(start, _pos);
    final v = double.tryParse(token);
    if (v == null) throw FormatException('number');
    return v;
  }

  void _skipSpaces() {}

  bool _match(String c) {
    if (_pos < _src.length && _src[_pos] == c) {
      _pos++;
      return true;
    }
    return false;
  }

  bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}
