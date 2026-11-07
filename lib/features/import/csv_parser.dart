import 'package:csv/csv.dart';

class CsvParser {
  static List<List<dynamic>> parse(String text, {String delimiter = ','}) {
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final codec = Csv(fieldDelimiter: delimiter);
    return codec.decode(normalized);
  }
}
