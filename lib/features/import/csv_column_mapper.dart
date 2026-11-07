const Map<String, List<String>> columnAliases = {
  'date': ['date', 'дата', 'transaction date', 'transaction_date', 'transactiondate'],
  'amount': ['amount', 'сумма', 'amount_minor', 'value', 'стоимость'],
  'note': ['note', 'description', 'описание', 'merchant', 'details', 'comment'],
  'category': ['category', 'категория', 'category_name', 'categoryname'],
  'account': ['account', 'счет', 'счёт', 'account_name', 'accountname'],
  'type': ['type', 'тип', 'operation'],
};

class CsvColumnMapper {
  const CsvColumnMapper(this.headers);
  final List<String> headers;

  Map<String, int> autoMap() {
    final lower = headers.map((h) => h.trim().toLowerCase()).toList();
    final result = <String, int>{};
    columnAliases.forEach((field, aliases) {
      for (int i = 0; i < lower.length; i++) {
        if (aliases.contains(lower[i]) && !result.containsValue(i)) {
          result[field] = i;
          break;
        }
      }
    });
    return result;
  }
}
