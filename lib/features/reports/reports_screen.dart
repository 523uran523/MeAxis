import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/backup_service.dart';
import '../../data/models/transaction.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../state/finance_store.dart';
import '../budgets/budgets_screen.dart';
import '../transactions/transactions_screen.dart';
import '../licensing/premium_gate.dart';
import '../reports/yearly_overview_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final now = _month;
    final wide = MediaQuery.of(context).size.width >= 900;

    final monthly = store.monthlyTotals(6, endMonth: _month);
    double maxVal = 1;
    for (final e in monthly) {
      if (e.value.income > maxVal) maxVal = e.value.income.toDouble();
      if (e.value.expense > maxVal) maxVal = e.value.expense.toDouble();
    }

    final cats = store.expenseByCategory(now);
    final totalExpense = cats.values.fold<int>(0, (s, v) => s + v);
    final topCats = cats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final leftChildren = <Widget>[
      StatTile(
        label: 'Баланс за месяц',
        value: formatMoney(
          store.incomeForMonth(now) - store.expensesForMonth(now),
        ),
        icon: CupertinoIcons.chart_pie,
        tint: colors.accent,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Доходы',
        value: formatMoney(store.incomeForMonth(now)),
        icon: CupertinoIcons.plus_circle,
        tint: colors.green,
      ),
      const SizedBox(height: 8),
      StatTile(
        label: 'Расходы',
        value: formatMoney(store.expensesForMonth(now)),
        icon: CupertinoIcons.minus_circle,
        tint: colors.red,
      ),
      const SizedBox(height: 16),
      SectionLabel('Доходы и расходы по месяцам'),
      AppCard(
        child: SizedBox(
          height: 180,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: monthly.map((e) {
              final incH = maxVal == 0 ? 0.0 : e.value.income / maxVal;
              final expH = maxVal == 0 ? 0.0 : e.value.expense / maxVal;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Container(
                                height: 150 * incH,
                                decoration: BoxDecoration(
                                  color: colors.green,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Container(
                                height: 150 * expH,
                                decoration: BoxDecoration(
                                  color: colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatMonthShort(e.key.month),
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    ];

    final rightChildren = <Widget>[
      if (totalExpense > 0) ...[
        SectionLabel('Расходы по категориям'),
        AppCard(
          child: SizedBox(
            height: 160,
            child: LayoutBuilder(
              builder: (context, constraints) => CustomPaint(
                size: Size(constraints.maxWidth, 160),
                painter: _PiePainter(
                  slices: topCats.map((e) {
                    final cat = store.categoryById(e.key);
                    return _Slice(
                      value: e.value.toDouble(),
                      color: Color(cat?.color ?? 0xFF8E8E93),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...topCats.map((e) {
          final cat = store.categoryById(e.key);
          final pct = totalExpense == 0 ? 0.0 : e.value / totalExpense;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) =>
                      TransactionsScreen(initialCategoryFilter: e.key),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cat?.name ?? 'Без категории',
                        style: TextStyle(color: colors.label),
                      ),
                      Text(
                        '${formatMoney(e.value)} · ${(pct * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(
                    value: pct,
                    color: Color(cat?.color ?? 0xFF8E8E93),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
      if (store.members.isNotEmpty) ...[
        const SizedBox(height: 16),
        SectionLabel('По участникам'),
        ...store.members.map((m) {
          final memExp = store.transactions
              .where(
                (t) =>
                    t.type == TransactionType.expense &&
                    t.date.year == now.year &&
                    t.date.month == now.month &&
                    t.memberId == m.id,
              )
              .fold<int>(0, (s, t) => s + t.amountMinor);
          final memInc = store.transactions
              .where(
                (t) =>
                    t.type == TransactionType.income &&
                    t.date.year == now.year &&
                    t.date.month == now.month &&
                    t.memberId == m.id,
              )
              .fold<int>(0, (s, t) => s + t.amountMinor);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Color(m.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(m.name)),
                  Text(
                    '-${formatMoney(memExp)}  +${formatMoney(memInc)}',
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    ];

    final narrowChildren = <Widget>[
      ...leftChildren,
      const SizedBox(height: 16),
      ...rightChildren,
    ];

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Отчёты · ${_month.month}.${_month.year}'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_left),
          onPressed: () => _shift(-1),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.chevron_right),
              onPressed: () => _shift(1),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Text('Бюджеты'),
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => const BudgetsScreen(),
                  fullscreenDialog: true,
                ),
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Text('Год'),
              onPressed: () => PremiumGate.push(
                context,
                (_) => const YearlyOverviewScreen(),
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Text('Экспорт CSV (месяц)'),
              onPressed: () async {
                final filtered = store.transactions
                    .where(
                      (t) =>
                          t.date.year == _month.year &&
                          t.date.month == _month.month,
                    )
                    .toList();
                try {
                  final ok = await BackupService.saveTransactionsCsv(
                    filtered,
                    accounts: store.accounts,
                    categories: store.categories,
                  );
                  if (ok && context.mounted) {
                    await showAppAlert(
                      context,
                      title: 'Сохранено',
                      message: 'CSV файл создан',
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    await showAppAlert(
                      context,
                      title: 'Ошибка',
                      message: e.toString(),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: leftChildren,
                    ),
                  ),
                  Container(width: 0.5, color: colors.separator),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: rightChildren,
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: narrowChildren,
              ),
      ),
    );
  }
}

class _Slice {
  _Slice({required this.value, required this.color});
  final double value;
  final Color color;
}

class _PiePainter extends CustomPainter {
  _PiePainter({required this.slices});
  final List<_Slice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    if (total == 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 6;
    double start = -90 * (3.14159265 / 180);
    for (final s in slices) {
      final sweep = (s.value / total) * 2 * 3.14159265;
      final paint = Paint()..color = s.color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) => true;
}
