import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/settings_controller.dart';
import '../focus/stats/stats_screen.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import '../licensing/limit_checks.dart';
import '../reports/reports_screen.dart';

enum InsightsPeriod { day, week, month, year }

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  InsightsPeriod _period = InsightsPeriod.month;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();
    final settings = context.watch<SettingsController>();
    final advanced = settings.interfaceMode == AppInterfaceMode.advanced;
    final detailed = settings.interfaceMode != AppInterfaceMode.simple;
    final now = DateTime.now();

    final range = _rangeFor(_period, now);
    final prev = _previousRange(_period, range);

    final sessions = Limits.historyWindow(
      context,
      focus.sessions,
      (s) => s.startedAt,
    );

    final current = _MoneyTotals.from(
      finance.transactions,
      range.start,
      range.end,
    );
    final previous = _MoneyTotals.from(
      finance.transactions,
      prev.start,
      prev.end,
    );

    final currentMinutes = _minutesBetween(sessions, range.start, range.end);
    final currentSessions = _sessionsBetween(sessions, range.start, range.end);
    final prevMinutes = _minutesBetween(sessions, prev.start, prev.end);
    final prevSessions = _sessionsBetween(sessions, prev.start, prev.end);

    final categories = current.byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCategory = categories.isEmpty ? 1 : categories.first.value;

    final buckets = _buckets(_period, range);
    final goals = finance.goals.toList();

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Итоги')),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _rangeLabel(_period, range),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: colors.label,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  onPressed: () => _showPeriodPicker(context),
                  minimumSize: Size(0, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.cardElevated,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _periodLabel(_period),
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.label,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          CupertinoIcons.chevron_down,
                          size: 12,
                          color: colors.secondaryLabel,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Сравнение с прошлым периодом',
              style: TextStyle(fontSize: 12, color: colors.tertiaryLabel),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Деньги',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Доходы',
                          value: formatMoney(current.income),
                          color: colors.green,
                          delta: _delta(current.income, previous.income),
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Расходы',
                          value: formatMoney(current.expense),
                          color: colors.red,
                          delta: _delta(current.expense, previous.expense),
                          invertDelta: true,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Остаток',
                          value: formatMoney(current.income - current.expense),
                          color: colors.label,
                          delta: _delta(
                            current.income - current.expense,
                            previous.income - previous.expense,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _WeeklyReviewCard(
              weekIncomeMinor: _weekTotals(finance.transactions, true),
              weekExpenseMinor: _weekTotals(finance.transactions, false),
              activeTasksCount: _activeTasks(focus),
            ),
            if (detailed) ...[
              const SizedBox(height: 20),
              const SectionLabel('Куда уходят деньги'),
              if (categories.isEmpty)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'За этот период расходов ещё нет.',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
                        label: 'Добавить расход',
                        icon: CupertinoIcons.add,
                        onPressed: () => QuickEntrySheet.show(context),
                      ),
                    ],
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
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: colors.label,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        formatMoney(categories[i].value),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colors.secondaryLabel,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ProgressBar(
                                    value: categories[i].value / maxCategory,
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
            ],
            const SizedBox(height: 20),
            const SectionLabel('Динамика'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Расходы',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors.red,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Фокус',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 96,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final bucket in buckets)
                          Expanded(
                            child: _BucketBars(
                              label: bucket.label,
                              money: current.expenseIn(
                                bucket.start,
                                bucket.end,
                                finance.transactions,
                              ),
                              minutes: _minutesBetween(
                                sessions,
                                bucket.start,
                                bucket.end,
                              ),
                              maxMoney: _bucketMaxMoney(
                                buckets,
                                current,
                                finance.transactions,
                              ),
                              maxMinutes: _bucketMaxMinutes(buckets, sessions),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Продуктивность'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Фокус',
                          value: formatMinutes(currentMinutes),
                          color: colors.accent,
                          delta: _delta(currentMinutes, prevMinutes),
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Сессии',
                          value: '$currentSessions',
                          color: colors.label,
                          delta: _delta(currentSessions, prevSessions),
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          label: 'Задач закрыто',
                          value: '${_completedTasks(focus, range)}',
                          color: colors.green,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Активных',
                          value: '${_activeTasks(focus)}',
                          color: colors.label,
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          label: 'Средний день',
                          value: formatMinutes(
                            _avgPerDay(currentMinutes, range),
                          ),
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (advanced && goals.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionLabel('Цели'),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < goals.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  goals[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: colors.label,
                                  ),
                                ),
                              ),
                              Text(
                                '${formatMoney(goals[i].currentMinor)} / '
                                '${formatMoney(goals[i].targetMinor)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.secondaryLabel,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ProgressBar(
                            value: goals[i].targetMinor == 0
                                ? 0
                                : (goals[i].currentMinor / goals[i].targetMinor)
                                      .clamp(0.0, 1.0),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (detailed) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Отчёты',
                      icon: CupertinoIcons.chart_bar,
                      onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => const ReportsScreen(),
                        ),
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
          ],
        ),
      ),
    );
  }

  int _weekTotals(List<FinanceTransaction> transactions, bool income) {
    final start = DateTime.now().subtract(const Duration(days: 7));
    return transactions
        .where(
          (tx) =>
              !tx.date.isBefore(start) &&
              (income
                  ? tx.type == TransactionType.income
                  : tx.type == TransactionType.expense),
        )
        .fold<int>(0, (sum, tx) => sum + tx.amountMinor);
  }

  void _showPeriodPicker(BuildContext context) {
    var temp = _period;
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: temp.index,
                ),
                onSelectedItemChanged: (i) => temp = InsightsPeriod.values[i],
                children: InsightsPeriod.values
                    .map(
                      (p) => Center(
                        child: Text(
                          _periodLabel(p),
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () {
                  setState(() => _period = temp);
                  Navigator.of(mc).pop();
                },
                child: const Text('Готово'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _periodLabel(InsightsPeriod p) => switch (p) {
    InsightsPeriod.day => 'День',
    InsightsPeriod.week => 'Неделя',
    InsightsPeriod.month => 'Месяц',
    InsightsPeriod.year => 'Год',
  };

  String _categoryName(FinanceStore finance, String id) {
    if (id == 'none') return 'Без категории';
    for (final category in finance.categories) {
      if (category.id == id) return category.name;
    }
    return 'Без категории';
  }

  int _completedTasks(FocusStore focus, _Range range) {
    return focus.tasks
        .where(
          (t) =>
              t.completedAt != null &&
              !t.completedAt!.isBefore(range.start) &&
              t.completedAt!.isBefore(range.end),
        )
        .length;
  }

  int _activeTasks(FocusStore focus) {
    return focus.tasks.where((t) => t.status.name != 'done').length;
  }

  int _avgPerDay(int minutes, _Range range) {
    final days = range.end.difference(range.start).inDays;
    if (days <= 0) return minutes;
    return (minutes / days).round();
  }

  int _bucketMaxMoney(
    List<_Bucket> buckets,
    _MoneyTotals totals,
    List<FinanceTransaction> all,
  ) {
    var max = 1;
    for (final bucket in buckets) {
      final v = totals.expenseIn(bucket.start, bucket.end, all);
      if (v > max) max = v;
    }
    return max;
  }

  int _bucketMaxMinutes(List<_Bucket> buckets, List<dynamic> sessions) {
    var max = 1;
    for (final bucket in buckets) {
      final v = _minutesBetween(sessions, bucket.start, bucket.end);
      if (v > max) max = v;
    }
    return max;
  }
}

// --- period helpers ---

class _Range {
  const _Range(this.start, this.end);
  final DateTime start;
  final DateTime end;
}

_Range _rangeFor(InsightsPeriod period, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  switch (period) {
    case InsightsPeriod.day:
      return _Range(today, today.add(const Duration(days: 1)));
    case InsightsPeriod.week:
      final monday = today.subtract(Duration(days: today.weekday - 1));
      return _Range(monday, monday.add(const Duration(days: 7)));
    case InsightsPeriod.month:
      final start = DateTime(now.year, now.month);
      return _Range(start, DateTime(now.year, now.month + 1));
    case InsightsPeriod.year:
      return _Range(DateTime(now.year), DateTime(now.year + 1));
  }
}

_Range _previousRange(InsightsPeriod period, _Range current) {
  switch (period) {
    case InsightsPeriod.day:
      return _Range(
        current.start.subtract(const Duration(days: 1)),
        current.start,
      );
    case InsightsPeriod.week:
      return _Range(
        current.start.subtract(const Duration(days: 7)),
        current.start,
      );
    case InsightsPeriod.month:
      return _Range(
        DateTime(current.start.year, current.start.month - 1),
        current.start,
      );
    case InsightsPeriod.year:
      return _Range(DateTime(current.start.year - 1), current.start);
  }
}

String _rangeLabel(InsightsPeriod period, _Range range) {
  final locale = 'ru';
  switch (period) {
    case InsightsPeriod.day:
      return DateFormat('d MMMM yyyy', locale).format(range.start);
    case InsightsPeriod.week:
      final end = range.end.subtract(const Duration(days: 1));
      return '${DateFormat('d MMM', locale).format(range.start)} — '
          '${DateFormat('d MMM', locale).format(end)}';
    case InsightsPeriod.month:
      return DateFormat('LLLL yyyy', locale).format(range.start);
    case InsightsPeriod.year:
      return '${range.start.year} год';
  }
}

class _Bucket {
  const _Bucket(this.label, this.start, this.end);
  final String label;
  final DateTime start;
  final DateTime end;
}

List<_Bucket> _buckets(InsightsPeriod period, _Range range) {
  final out = <_Bucket>[];
  switch (period) {
    case InsightsPeriod.day:
      for (var h = 0; h < 24; h += 4) {
        final start = range.start.add(Duration(hours: h));
        out.add(_Bucket('$h', start, start.add(const Duration(hours: 4))));
      }
    case InsightsPeriod.week:
      for (var d = 0; d < 7; d++) {
        final start = range.start.add(Duration(days: d));
        out.add(
          _Bucket(
            DateFormat('E', 'ru').format(start).substring(0, 2),
            start,
            start.add(const Duration(days: 1)),
          ),
        );
      }
    case InsightsPeriod.month:
      final days = range.end.difference(range.start).inDays;
      final step = (days / 6).ceil();
      for (var d = 0; d < days; d += step) {
        final start = range.start.add(Duration(days: d));
        out.add(
          _Bucket('${start.day}', start, start.add(Duration(days: step))),
        );
      }
    case InsightsPeriod.year:
      for (var m = 0; m < 12; m++) {
        final start = DateTime(range.start.year, m + 1);
        out.add(
          _Bucket(
            DateFormat('MMM', 'ru').format(start).substring(0, 1),
            start,
            DateTime(range.start.year, m + 2),
          ),
        );
      }
  }
  return out;
}

int _minutesBetween(List<dynamic> sessions, DateTime start, DateTime end) {
  return sessions
      .where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end))
      .fold<int>(0, (sum, s) => sum + (s.durationMinutes as int));
}

int _sessionsBetween(List<dynamic> sessions, DateTime start, DateTime end) {
  return sessions
      .where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end))
      .length;
}

double? _delta(num current, num previous) {
  if (previous == 0) return current == 0 ? 0 : null;
  return (current - previous) / previous;
}

class _MoneyTotals {
  const _MoneyTotals({
    required this.income,
    required this.expense,
    required this.byCategory,
    required this.transactions,
  });

  final int income;
  final int expense;
  final Map<String, int> byCategory;
  final List<FinanceTransaction> transactions;

  factory _MoneyTotals.from(
    List<FinanceTransaction> all,
    DateTime start,
    DateTime end,
  ) {
    var income = 0;
    var expense = 0;
    final byCategory = <String, int>{};
    final list = <FinanceTransaction>[];
    for (final tx in all) {
      if (tx.date.isBefore(start) || !tx.date.isBefore(end)) continue;
      list.add(tx);
      if (tx.type == TransactionType.income) income += tx.amountMinor;
      if (tx.type == TransactionType.expense) {
        expense += tx.amountMinor;
        final key = tx.categoryId ?? 'none';
        byCategory[key] = (byCategory[key] ?? 0) + tx.amountMinor;
      }
    }
    return _MoneyTotals(
      income: income,
      expense: expense,
      byCategory: byCategory,
      transactions: list,
    );
  }

  int expenseIn(DateTime start, DateTime end, List<FinanceTransaction> all) {
    var sum = 0;
    for (final tx in all) {
      if (tx.type != TransactionType.expense) continue;
      if (tx.date.isBefore(start) || !tx.date.isBefore(end)) continue;
      sum += tx.amountMinor;
    }
    return sum;
  }
}

class _BucketBars extends StatelessWidget {
  const _BucketBars({
    required this.label,
    required this.money,
    required this.minutes,
    required this.maxMoney,
    required this.maxMinutes,
  });

  final String label;
  final int money;
  final int minutes;
  final int maxMoney;
  final int maxMinutes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Bar(
                value: money.toDouble(),
                max: maxMoney.toDouble(),
                color: colors.red,
              ),
              const SizedBox(width: 2),
              _Bar(
                value: minutes.toDouble(),
                max: maxMinutes.toDouble(),
                color: colors.accent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(fontSize: 9.5, color: colors.tertiaryLabel),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.max, required this.color});

  final double value;
  final double max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.02, 1.0);
    return Container(
      width: 5,
      height: 60 * ratio,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
    this.delta,
    this.invertDelta = false,
  });

  final String label;
  final String value;
  final Color color;
  final double? delta;
  final bool invertDelta;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    String? deltaText;
    Color? deltaColor;
    if (delta != null) {
      final pct = (delta! * 100).round();
      deltaText = '${pct > 0 ? '+' : ''}$pct%';
      final positive = delta! >= 0;
      final good = invertDelta ? !positive : positive;
      deltaColor = delta == 0
          ? colors.tertiaryLabel
          : (good ? colors.green : colors.red);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        if (deltaText != null) ...[
          const SizedBox(height: 2),
          Text(deltaText, style: TextStyle(fontSize: 10.5, color: deltaColor)),
        ],
      ],
    );
  }
}

class _WeeklyReviewCard extends StatelessWidget {
  const _WeeklyReviewCard({
    required this.weekIncomeMinor,
    required this.weekExpenseMinor,
    required this.activeTasksCount,
  });

  final int weekIncomeMinor;
  final int weekExpenseMinor;
  final int activeTasksCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Обзор недели',
            style: TextStyle(fontWeight: FontWeight.w600, color: colors.label),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _weekStat(
                  context,
                  'Доходы',
                  '+${formatMoney(weekIncomeMinor)}',
                  colors.green,
                ),
              ),
              Expanded(
                child: _weekStat(
                  context,
                  'Расходы',
                  '-${formatMoney(weekExpenseMinor)}',
                  colors.red,
                ),
              ),
              Expanded(
                child: _weekStat(
                  context,
                  'Активные',
                  '$activeTasksCount задач',
                  colors.label,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weekStat(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
