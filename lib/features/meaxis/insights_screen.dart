import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../focus/stats/stats_screen.dart';
import '../reports/reports_screen.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();
    final now = DateTime.now();

    var income = 0;
    var expense = 0;
    final byCategory = <String, int>{};
    for (final tx in finance.transactions) {
      if (tx.date.year != now.year || tx.date.month != now.month) continue;
      if (tx.type == TransactionType.income) income += tx.amountMinor;
      if (tx.type == TransactionType.expense) {
        expense += tx.amountMinor;
        final key = tx.categoryId ?? 'none';
        byCategory[key] = (byCategory[key] ?? 0) + tx.amountMinor;
      }
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCategory = categories.isEmpty ? 1 : categories.first.value;

    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final weekMinutes = focus.sessions
        .where((s) => !s.startedAt.isBefore(weekStart))
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final weekSessions = focus.sessions
        .where((s) => !s.startedAt.isBefore(weekStart))
        .length;
    final topTags = focus.topTags(limit: 4);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Итоги')),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              DateFormat('LLLL yyyy', 'ru').format(now),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: colors.label,
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Деньги за месяц',
                    style: TextStyle(fontSize: 12.5, color: colors.secondaryLabel),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Доходы',
                          value: formatMoney(income),
                          color: colors.green,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Расходы',
                          value: formatMoney(expense),
                          color: colors.red,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Остаток',
                          value: formatMoney(income - expense),
                          color: colors.label,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Куда уходят деньги'),
            if (categories.isEmpty)
              AppCard(
                child: Text(
                  'За этот месяц расходов ещё нет.',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 13.5),
                ),
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < categories.length && i < 5; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _categoryName(
                                          finance,
                                          categories[i].key,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13.5),
                                      ),
                                    ),
                                    Text(
                                      formatMoney(categories[i].value),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    height: 5,
                                    color: colors.cardElevated,
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor:
                                          categories[i].value / maxCategory,
                                      child: Container(color: colors.accent),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 20),
            const SectionLabel('Фокус за 7 дней'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Минуты',
                          value: '$weekMinutes',
                          color: colors.purple,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Сессии',
                          value: '$weekSessions',
                          color: colors.label,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Серия',
                          value: '${focus.streakDays()} дн.',
                          color: colors.orange,
                        ),
                      ),
                    ],
                  ),
                  if (topTags.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final entry in topTags.entries)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.cardElevated,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${entry.key} · ${entry.value} мин',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Отчёты',
                    icon: CupertinoIcons.chart_bar,
                    onPressed: () => Navigator.of(context).push(
                      CupertinoPageRoute(builder: (_) => const ReportsScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SecondaryButton(
                    label: 'Статистика',
                    icon: CupertinoIcons.graph_square,
                    onPressed: () => Navigator.of(context).push(
                      CupertinoPageRoute(builder: (_) => const StatsScreen()),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _categoryName(FinanceStore finance, String id) {
    if (id == 'none') return 'Без категории';
    for (final category in finance.categories) {
      if (category.id == id) return category.name;
    }
    return 'Без категории';
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
