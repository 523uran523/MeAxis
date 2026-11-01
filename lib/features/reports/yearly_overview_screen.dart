import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';

class YearlyOverviewScreen extends StatefulWidget {
  const YearlyOverviewScreen({super.key});

  @override
  State<YearlyOverviewScreen> createState() => _YearlyOverviewScreenState();
}

class _YearlyOverviewScreenState extends State<YearlyOverviewScreen> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    final monthly = <int, ({int income, int expense})>{};
    for (var m = 1; m <= 12; m++) {
      monthly[m] = (
        income: store.transactions
            .where(
              (t) =>
                  t.type == TransactionType.income &&
                  t.date.year == _year &&
                  t.date.month == m,
            )
            .fold<int>(0, (s, t) => s + t.amountMinor),
        expense: store.transactions
            .where(
              (t) =>
                  t.type == TransactionType.expense &&
                  t.date.year == _year &&
                  t.date.month == m,
            )
            .fold<int>(0, (s, t) => s + t.amountMinor),
      );
    }

    final catTotals = <String, int>{};
    for (final t in store.transactions.where(
      (t) => t.type == TransactionType.expense && t.date.year == _year,
    )) {
      final key = t.categoryId ?? 'uncategorized';
      catTotals[key] = (catTotals[key] ?? 0) + t.amountMinor;
    }
    final topCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final matrixCats = topCats.take(8).map((e) => e.key).toList();
    final columnTotals = <String, int>{
      for (final key in matrixCats)
        key: store.transactions
            .where(
              (t) =>
                  t.type == TransactionType.expense &&
                  t.date.year == _year &&
                  t.categoryId == key,
            )
            .fold<int>(0, (s, t) => s + t.amountMinor),
    };
    final rowTotals = <int, int>{
      for (var m = 1; m <= 12; m++)
        m: store.transactions
            .where(
              (t) =>
                  t.type == TransactionType.expense &&
                  t.date.year == _year &&
                  t.date.month == m,
            )
            .fold<int>(0, (s, t) => s + t.amountMinor),
    };
    final grandTotal = rowTotals.values.fold<int>(0, (s, v) => s + v);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Годовой обзор $_year'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_left),
          onPressed: () => setState(() => _year--),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_right),
          onPressed: () => setState(() => _year++),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionLabel('Месяцы'),
                ...List<Widget>.generate(12, (i) {
                  final m = i + 1;
                  final d = monthly[m]!;
                  final net = d.income - d.expense;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: AppCard(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 90,
                            child: Text(
                              formatMonthShort(m),
                              style: TextStyle(
                                color: colors.label,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'доход ${formatMoney(d.income)}  расход ${formatMoney(d.expense)}',
                              style: TextStyle(
                                color: colors.secondaryLabel,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          Text(
                            formatMoney(net),
                            style: TextStyle(
                              color: net >= 0 ? colors.green : colors.red,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                SectionLabel('Матрица месяц × категория'),
                AppCard(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 80, child: Text('Месяц')),
                            for (final k in matrixCats)
                              SizedBox(
                                width: 70,
                                child: Text(
                                  store.categoryById(k)?.name ?? k,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 10),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            const SizedBox(
                              width: 70,
                              child: Text('Всего', textAlign: TextAlign.center),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (var m = 1; m <= 12; m++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 80,
                                  child: Text(formatMonthShort(m)),
                                ),
                                for (final k in matrixCats)
                                  SizedBox(
                                    width: 70,
                                    child: Text(
                                      formatMoney(
                                        store.transactions
                                            .where(
                                              (t) =>
                                                  t.type ==
                                                      TransactionType.expense &&
                                                  t.date.year == _year &&
                                                  t.date.month == m &&
                                                  t.categoryId == k,
                                            )
                                            .fold<int>(
                                              0,
                                              (s, t) => s + t.amountMinor,
                                            ),
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                SizedBox(
                                  width: 70,
                                  child: Text(
                                    formatMoney(
                                      store.transactions
                                          .where(
                                            (t) =>
                                                t.type ==
                                                    TransactionType.expense &&
                                                t.date.year == _year &&
                                                t.date.month == m,
                                          )
                                          .fold<int>(
                                            0,
                                            (s, t) => s + t.amountMinor,
                                          ),
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Container(height: 0.5, color: colors.separator),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 80,
                                child: Text(
                                  'Итого',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              for (final k in matrixCats)
                                SizedBox(
                                  width: 70,
                                  child: Text(
                                    formatMoney(columnTotals[k] ?? 0),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  formatMoney(grandTotal),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 80,
                                child: Text(
                                  'Ср./мес',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                              for (final k in matrixCats)
                                SizedBox(
                                  width: 70,
                                  child: Text(
                                    formatMoney(
                                      ((columnTotals[k] ?? 0) / 12).round(),
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  formatMoney((grandTotal / 12).round()),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (topCats.isNotEmpty) ...[
                  SectionLabel('Средние расходы по категориям за год'),
                  ...topCats.take(12).map((e) {
                    final cat = store.categoryById(e.key);
                    final avg = (e.value / 12).round();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: AppCard(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Expanded(child: Text(cat?.name ?? 'Без категории')),
                            Text(
                              '${formatMoney(e.value)}  (~${formatMoney(avg)}/мес)',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
