import 'package:home_widget/home_widget.dart';

import '../state/finance_store.dart';

class WidgetService {
  static Future<void> update(FinanceStore store) async {
    await HomeWidget.saveWidgetData<String>('widget_title', 'Finance');
    await HomeWidget.saveWidgetData<String>(
        'widget_progress', formatBalance(store.totalBalanceMinor));
    await HomeWidget.saveWidgetData<String>(
      'widget_subtitle',
      'Счетов: ${store.activeAccounts.length}, операций: ${store.transactions.length}',
    );
    await HomeWidget.updateWidget(name: 'FinanceHomeWidgetProvider');
  }

  static String formatBalance(int minor) {
    return (minor / 100.0).toStringAsFixed(2);
  }
}
