import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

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

    final income = <int, int>{for (var m = 1; m <= 12; m++) m: 0};
    final expense = <int, int>{for (var m = 1; m <= 12; m++) m: 0};
    final byMonthCategory = <int, Map<String, int>>{};

    for (final tx in store.transactions) {
      if (tx.date.year != _year) continue;
      if (tx.type == TransactionType.income) {
        income[tx.date.month] = (income[tx.date.month] ?? 0) + tx.amountMinor;
      } else if (tx.type == TransactionType.expense) {
        expense[tx.date.month] = (expense[tx.date.month] ?? 0) + tx.amountMinor;
        final monthMap = byMonthCategory.putIfAbsent(
          tx.date.month,
          () => <String, int>{},
        );
        final key = tx.categoryId ?? 'uncategorized';
        monthMap[key] = (monthMap[key] ?? 0) + tx.amountMinor;
      }
    }

    final catTotals = <String, int>{};
    for (final monthMap in byMonthCategory.values) {
      monthMap.forEach((key, value) {
        catTotals[key] = (catTotals[key] ?? 0) + value;
      });
    }
    final topCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final matrixCats = topCats.take(6).map((e) => e.key).toList();
    final grandTotal = expense.values.fold<int>(0, (sum, value) => sum + value);
    final totalIncome = income.values.fold<int>(0, (sum, value) => sum + value);
    final hasData = grandTotal > 0 || totalIncome > 0;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.yoTitle),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                _YearSwitcher(
                  year: _year,
                  onPrevious: () => setState(() => _year--),
                  onNext: () => setState(() => _year++),
                ),
                AppCard(
                  child: AppStatRow(
                    items: [
                      AppStat(
                        label: AppLocalizations.of(context)!.yoIncome,
                        value: formatMoney(totalIncome),
                        color: colors.green,
                      ),
                      AppStat(
                        label: AppLocalizations.of(context)!.yoExpenses,
                        value: formatMoney(grandTotal),
                        color: colors.red,
                      ),
                      AppStat(
                        label: AppLocalizations.of(context)!.yoTotal,
                        value: formatMoney(totalIncome - grandTotal),
                        color: totalIncome - grandTotal >= 0
                            ? colors.label
                            : colors.red,
                      ),
                    ],
                  ),
                ),
                if (!hasData)
                  EmptyState(
                    title: AppLocalizations.of(context)!.yoNoData(_year),
                    message:
                        AppLocalizations.of(context)!.yoNoDataDesc,
                  )
                else ...[
                  AppSection(
                    title: AppLocalizations.of(context)!.yoMonths,
                    children: [
                      for (var m = 1; m <= 12; m++)
                        AppListTile(
                          title: formatMonthShort(m),
                          subtitle:
                              AppLocalizations.of(context)!.yoMonthLine(
                                formatMoney(expense[m] ?? 0),
                                formatMoney(income[m] ?? 0),
                              ),
                          info: formatMoney(
                            (income[m] ?? 0) - (expense[m] ?? 0),
                          ),
                          showChevron: false,
                        ),
                    ],
                  ),
                  if (matrixCats.isNotEmpty)
                    AppSection(
                      title: AppLocalizations.of(context)!.yoMonthCategory,
                      footer:
                          AppLocalizations.of(context)!.yoMonthCategoryDesc,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: _CategoryMatrix(
                              categories: matrixCats,
                              byMonthCategory: byMonthCategory,
                              expense: expense,
                              grandTotal: grandTotal,
                              nameOf: (key) =>
                                  store.categoryById(key)?.name ??
                                  AppLocalizations.of(context)!.yoNoCategory,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (topCats.isNotEmpty)
                    AppSection(
                      title: AppLocalizations.of(context)!.yoAvgByCategory,
                      children: [
                        for (final entry in topCats.take(12))
                          AppListTile(
                            title:
                                store.categoryById(entry.key)?.name ??
                                AppLocalizations.of(context)!.yoNoCategory,
                            subtitle:
                                '${formatMoney((entry.value / 12).round())} '
                                '${AppLocalizations.of(context)!.yoPerMonth}',
                            icon: CupertinoIcons.tag,
                            iconColor: Color(
                              store.categoryById(entry.key)?.color ??
                                  0xFF8E8E93,
                            ),
                            info: formatMoney(entry.value),
                            showChevron: false,
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _YearSwitcher extends StatelessWidget {
  const _YearSwitcher({
    required this.year,
    required this.onPrevious,
    required this.onNext,
  });

  final int year;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onPrevious,
            child: Icon(
              CupertinoIcons.chevron_left,
              size: 18,
              color: colors.accent,
            ),
          ),
          Expanded(
            child: Text(
              '$year',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppText.headline,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: colors.label,
              ),
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onNext,
            child: Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryMatrix extends StatelessWidget {
  const _CategoryMatrix({
    required this.categories,
    required this.byMonthCategory,
    required this.expense,
    required this.grandTotal,
    required this.nameOf,
  });

  final List<String> categories;
  final Map<int, Map<String, int>> byMonthCategory;
  final Map<int, int> expense;
  final int grandTotal;
  final String Function(String key) nameOf;

  static const double _labelWidth = 66;
  static const double _cellWidth = 76;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget cell(String text, {bool bold = false, double fontSize = 11}) {
      return SizedBox(
        width: _cellWidth,
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            color: bold ? colors.label : colors.secondaryLabel,
          ),
        ),
      );
    }

    Widget headerCell(String text) {
      return SizedBox(
        width: _cellWidth,
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppText.caption,
            fontWeight: FontWeight.w600,
            color: colors.secondaryLabel,
          ),
        ),
      );
    }

    final columnTotals = <String, int>{
      for (final key in categories)
        key: byMonthCategory.values.fold<int>(
          0,
          (sum, monthMap) => sum + (monthMap[key] ?? 0),
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: _labelWidth,
              child: Text(
                AppLocalizations.of(context)!.yoMonth,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
            for (final key in categories) headerCell(nameOf(key)),
            headerCell(AppLocalizations.of(context)!.yoAll),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var m = 1; m <= 12; m++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs + 1),
            child: Row(
              children: [
                SizedBox(
                  width: _labelWidth,
                  child: Text(
                    formatMonthShort(m),
                    style: TextStyle(
                      fontSize: AppText.caption,
                      color: colors.label,
                    ),
                  ),
                ),
                for (final key in categories)
                  cell(
                    formatMoney(byMonthCategory[m]?[key] ?? 0),
                    fontSize: 10,
                  ),
                cell(formatMoney(expense[m] ?? 0), bold: true),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Hairline(),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            SizedBox(
              width: _labelWidth,
              child: Text(
                AppLocalizations.of(context)!.yoTotalRow,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w700,
                  color: colors.label,
                ),
              ),
            ),
            for (final key in categories)
              cell(formatMoney(columnTotals[key] ?? 0), fontSize: 10),
            cell(formatMoney(grandTotal), bold: true),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            SizedBox(
              width: _labelWidth,
              child: Text(
                AppLocalizations.of(context)!.yoAvgPerMonth,
                style: TextStyle(
                  fontSize: AppText.caption,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
            for (final key in categories)
              cell(
                formatMoney(((columnTotals[key] ?? 0) / 12).round()),
                fontSize: 10,
              ),
            cell(formatMoney((grandTotal / 12).round())),
          ],
        ),
      ],
    );
  }
}
