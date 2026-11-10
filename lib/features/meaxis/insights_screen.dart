import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/dashboard/financial_health_card.dart';
import '../../core/dashboard/financial_health_widget.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/focus_session.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/settings_controller.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import '../focus/stats/stats_screen.dart';
import '../licensing/limit_checks.dart';
import '../reports/reports_screen.dart';
import '../transactions/transactions_screen.dart';
import 'unified_goals_screen.dart';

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

    final sessions = Limits.historyWindow<FocusSession>(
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
    final activeTasks = _activeTasks(focus);
    final hasData = current.transactions.isNotEmpty || currentSessions > 0;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.insightsTitle),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints:  BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                Text(
                  _rangeLabel(context, _period, range),
                  style: TextStyle(
                    fontSize: AppText.title,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: colors.label,
                  ),
                ),
                 SizedBox(height: AppSpacing.xxs),
                Text(
                  AppLocalizations.of(context)!.insightsComparePeriod,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
                 SizedBox(height: AppSpacing.md),
                AppSegmented<InsightsPeriod>(
                  values: InsightsPeriod.values,
                  selected: _period,
                  labelOf: _periodLabel,
                  onChanged: (value) => setState(() => _period = value),
                  padding: EdgeInsets.zero,
                ),
                 SizedBox(height: AppSpacing.lg),
                FinancialHealthCard(snapshot: calculateFinancialHealth(finance, now)),
                 SizedBox(height: AppSpacing.lg),
                if (!hasData)
                  EmptyState(
                    title: AppLocalizations.of(context)!.insightsNoData,
                    message:
                        AppLocalizations.of(context)!.insightsAddOpOrRunFocus +
                            AppLocalizations.of(context)!.insightsSumsTrendProgress,
                    actions: [
                      SecondaryButton(
                        label: AppLocalizations.of(context)!.insightsAddOp,
                        icon: CupertinoIcons.add,
                        onPressed: () => QuickEntrySheet.show(context),
                      ),
                    ],
                  )
                else ...[
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _Metric(
                            label: AppLocalizations.of(context)!.insightsIncome,
                            value: formatMoney(current.income),
                            color: colors.green,
                            delta: _delta(current.income, previous.income),
                          ),
                        ),
                        Expanded(
                          child: _Metric(
                            label: AppLocalizations.of(context)!.insightsExpense,
                            value: formatMoney(current.expense),
                            color: colors.red,
                            delta: _delta(current.expense, previous.expense),
                            invertDelta: true,
                          ),
                        ),
                        Expanded(
                          child: _Metric(
                            label: AppLocalizations.of(context)!.insightsBalance,
                            value: formatMoney(
                              current.income - current.expense,
                            ),
                            color: colors.label,
                            delta: _delta(
                              current.income - current.expense,
                              previous.income - previous.expense,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSection(
                    title: AppLocalizations.of(context)!.insightsLast7Days,
                    children: [
                      Padding(
                        padding:  EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: AppStatRow(
                          items: [
                            AppStat(
                              label: AppLocalizations.of(context)!.insightsIncome,
                              value:
                                  '+${formatMoney(_weekTotals(finance.transactions, true))}',
                              color: colors.green,
                            ),
                            AppStat(
                              label: AppLocalizations.of(context)!.insightsExpense,
                              value:
                                  '−${formatMoney(_weekTotals(finance.transactions, false))}',
                              color: colors.red,
                            ),
                            AppStat(
                              label: AppLocalizations.of(context)!.insightsInProgress,
                              value:
                                  '$activeTasks ${pluralRu(activeTasks, [AppLocalizations.of(context)!.insightsTask, AppLocalizations.of(context)!.insightsTasks2, AppLocalizations.of(context)!.insightsTasksMany])}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (detailed)
                    AppSection(
                      title: AppLocalizations.of(context)!.insightsWhereMoneyGoes,
                      trailing: Pill(
                        formatMoney(current.expense),
                        color: colors.red,
                      ),
                      children: categories.isEmpty
                          ? [
                              Padding(
                                padding:  EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)!.insightsNoExpensePeriod,
                                      style: TextStyle(
                                        fontSize: AppText.subhead,
                                        color: colors.secondaryLabel,
                                      ),
                                    ),
                                     SizedBox(height: AppSpacing.md),
                                    SecondaryButton(
                                      label: AppLocalizations.of(context)!.insightsAddExpense,
                                      icon: CupertinoIcons.add,
                                      onPressed: () =>
                                          QuickEntrySheet.show(context),
                                    ),
                                  ],
                                ),
                              ),
                            ]
                          : [
                              for (
                                var i = 0;
                                i < categories.length && i < 5;
                                i++
                              )
                                _CategoryRow(
                                  name: _categoryName(
                                    finance,
                                    categories[i].key,
                                  ),
                                  color: _categoryColor(
                                    finance,
                                    categories[i].key,
                                  ),
                                  amount: categories[i].value,
                                  ratio: categories[i].value / maxCategory,
                                  onTap: () => _push(
                                    context,
                                    TransactionsScreen(
                                      initialCategoryFilter: categories[i].key,
                                    ),
                                  ),
                                ),
                            ],
                    ),
                  AppSection(
                    title: AppLocalizations.of(context)!.insightsTrend,
                    children: [
                      _DynamicsCard(
                        buckets: buckets,
                        totals: current,
                        transactions: finance.transactions,
                        sessions: sessions,
                      ),
                    ],
                  ),
                  AppSection(
                    title: AppLocalizations.of(context)!.insightsProductivity,
                    children: [
                      Padding(
                        padding:  EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.dashboardFocus,
                                    value: formatMinutes(context, currentMinutes),
                                    color: colors.accent,
                                    delta: _delta(currentMinutes, prevMinutes),
                                  ),
                                ),
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.insightsSessions,
                                    value: '$currentSessions',
                                    color: colors.label,
                                    delta: _delta(
                                      currentSessions,
                                      prevSessions,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.insightsStreak,
                                    value:
                                        '${focus.streakDays()} ${AppLocalizations.of(context)!.insightsFocusDays}',
                                    color: colors.orange,
                                  ),
                                ),
                              ],
                            ),
                             SizedBox(height: AppSpacing.lg),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.insightsTasksClosed,
                                    value: '${_completedTasks(focus, range)}',
                                    color: colors.green,
                                  ),
                                ),
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.insightsActive,
                                    value: '$activeTasks',
                                    color: colors.label,
                                  ),
                                ),
                                Expanded(
                                  child: _Metric(
                                    label: AppLocalizations.of(context)!.insightsAvgDay,
                                    value: formatMinutes(
                                      context,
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
                    ],
                  ),
                  if (advanced && goals.isNotEmpty)
                    AppSection(
                      title: AppLocalizations.of(context)!.insightsGoals,
                      trailing: CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize:  Size(0, 32),
                        onPressed: () =>
                            _push(context,  UnifiedGoalsScreen()),
                        child: Text(
                          AppLocalizations.of(context)!.all,
                          style: TextStyle(
                            fontSize: AppText.subhead,
                            color: colors.accent,
                          ),
                        ),
                      ),
                      children: [
                        for (final goal in goals.take(4))
                          _GoalRow(
                            title: goal.title,
                            currentMinor: goal.currentMinor,
                            targetMinor: goal.targetMinor,
                            progress: goal.progress,
                            onTap: () =>
                                _push(context,  UnifiedGoalsScreen()),
                          ),
                      ],
                    ),
                  if (detailed)
                    AppSection(
                      title: AppLocalizations.of(context)!.insightsMoreDetail,
                      children: [
                        AppListTile(
                          title: AppLocalizations.of(context)!.insightsReports,
                          subtitle: AppLocalizations.of(context)!.insightsReportsSub,
                          icon: CupertinoIcons.chart_bar,
                          onTap: () => _push(context,  ReportsScreen()),
                        ),
                        AppListTile(
                          title: AppLocalizations.of(context)!.insightsFocusStats,
                          subtitle: AppLocalizations.of(context)!.insightsFocusStatsSub,
                          icon: CupertinoIcons.graph_square,
                          onTap: () => _push(context,  StatsScreen()),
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

  void _push(BuildContext context, Widget screen) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(CupertinoPageRoute<void>(builder: (_) => screen));
  }

  int _weekTotals(List<FinanceTransaction> transactions, bool income) {
    final start = DateTime.now().subtract( Duration(days: 7));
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

  String _periodLabel(InsightsPeriod p) {
    final l10n = AppLocalizations.of(context)!;
    return switch (p) {
      InsightsPeriod.day => l10n.insightsPeriodDay,
      InsightsPeriod.week => l10n.insightsPeriodWeek,
      InsightsPeriod.month => l10n.insightsPeriodMonth,
      InsightsPeriod.year => l10n.insightsPeriodYear,
    };
  }

  String _categoryName(FinanceStore finance, String id) {
    final l10n = AppLocalizations.of(context)!;
    if (id == 'none') return l10n.withoutCategory;
    return finance.categoryById(id)?.name ?? l10n.withoutCategory;
  }

  Color _categoryColor(FinanceStore finance, String id) {
    final category = finance.categoryById(id);
    return category == null
        ? context.colors.tertiaryLabel
        : Color(category.color);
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
    return focus.tasks.where((t) => t.status != TaskStatus.done).length;
  }

  int _avgPerDay(int minutes, _Range range) {
    final days = range.end.difference(range.start).inDays;
    if (days <= 0) return minutes;
    return (minutes / days).round();
  }
}

// --- period helpers ---

class _Range {
   _Range(this.start, this.end);
  final DateTime start;
  final DateTime end;
}

_Range _rangeFor(InsightsPeriod period, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  switch (period) {
    case InsightsPeriod.day:
      return _Range(today, today.add( Duration(days: 1)));
    case InsightsPeriod.week:
      final monday = today.subtract(Duration(days: today.weekday - 1));
      return _Range(monday, monday.add( Duration(days: 7)));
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
        current.start.subtract( Duration(days: 1)),
        current.start,
      );
    case InsightsPeriod.week:
      return _Range(
        current.start.subtract( Duration(days: 7)),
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

String _rangeLabel(BuildContext context, InsightsPeriod period, _Range range) {
  final locale = Localizations.localeOf(context).toString();
  final l10n = AppLocalizations.of(context)!;
  switch (period) {
    case InsightsPeriod.day:
      return DateFormat('d MMMM yyyy', locale).format(range.start);
    case InsightsPeriod.week:
      final end = range.end.subtract( Duration(days: 1));
      return '${DateFormat('d MMM', locale).format(range.start)} — '
          '${DateFormat('d MMM', locale).format(end)}';
    case InsightsPeriod.month:
      final label = DateFormat('LLLL yyyy', locale).format(range.start);
      return '${label[0].toUpperCase()}${label.substring(1)}';
    case InsightsPeriod.year:
      return l10n.insightsYearLabel(range.start.year);
  }
}

class _Bucket {
   _Bucket(this.label, this.start, this.end);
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
        out.add(_Bucket('$h', start, start.add( Duration(hours: 4))));
      }
    case InsightsPeriod.week:
      for (var d = 0; d < 7; d++) {
        final start = range.start.add(Duration(days: d));
        out.add(
          _Bucket(
            DateFormat('E', 'ru').format(start).substring(0, 2),
            start,
            start.add( Duration(days: 1)),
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

int _minutesBetween(List<FocusSession> sessions, DateTime start, DateTime end) {
  return sessions
      .where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end))
      .fold<int>(0, (sum, s) => sum + s.durationMinutes);
}

int _sessionsBetween(
  List<FocusSession> sessions,
  DateTime start,
  DateTime end,
) {
  return sessions
      .where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end))
      .length;
}

int _bucketMaxMoney(
  List<_Bucket> buckets,
  _MoneyTotals totals,
  List<FinanceTransaction> all,
) {
  var max = 1;
  for (final bucket in buckets) {
    final value = totals.expenseIn(bucket.start, bucket.end, all);
    if (value > max) max = value;
  }
  return max;
}

int _bucketMaxMinutes(List<_Bucket> buckets, List<FocusSession> sessions) {
  var max = 1;
  for (final bucket in buckets) {
    final value = _minutesBetween(sessions, bucket.start, bucket.end);
    if (value > max) max = value;
  }
  return max;
}

double? _delta(num current, num previous) {
  if (previous == 0) return current == 0 ? 0 : null;
  return (current - previous) / previous;
}

class _MoneyTotals {
   _MoneyTotals({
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

// --- widgets ---

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.delta, this.invert = false});

  final double? delta;
  final bool invert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (delta == null) {
      return Pill(AppLocalizations.of(context)!.insightsNew, color: colors.accent);
    }
    if (delta == 0) return Pill('0%', color: colors.tertiaryLabel);
    final positive = delta! > 0;
    final good = invert ? !positive : positive;
    return Pill(
      '${positive ? '+' : ''}${(delta! * 100).round()}%',
      color: good ? colors.green : colors.red,
      icon: positive ? CupertinoIcons.arrow_up : CupertinoIcons.arrow_down,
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
    return Semantics(
      label: '$label, $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: AppText.caption,
              color: colors.secondaryLabel,
            ),
          ),
           SizedBox(height: AppSpacing.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: color,
            ),
          ),
          if (delta != null) ...[
             SizedBox(height: AppSpacing.xs),
            _DeltaBadge(delta: delta, invert: invertDelta),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.color,
    required this.amount,
    required this.ratio,
    required this.onTap,
  });

  final String name;
  final Color color;
  final int amount;
  final double ratio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$name, ${formatMoney(amount)}',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: Padding(
          padding:  EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                   SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.subhead,
                        color: colors.label,
                      ),
                    ),
                  ),
                   SizedBox(width: AppSpacing.sm),
                  Text(
                    formatMoney(amount),
                    style: TextStyle(
                      fontSize: AppText.subhead,
                      fontWeight: FontWeight.w600,
                      color: colors.secondaryLabel,
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 12,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
               SizedBox(height: 6),
              ProgressBar(value: ratio, height: 4, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.title,
    required this.currentMinor,
    required this.targetMinor,
    required this.progress,
    required this.onTap,
  });

  final String title;
  final int currentMinor;
  final int targetMinor;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label:
          AppLocalizations.of(context)!.insightsGoalProgress(
            title,
            formatMoney(currentMinor),
            formatMoney(targetMinor),
          ),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: Padding(
          padding:  EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.subhead,
                        color: colors.label,
                      ),
                    ),
                  ),
                   SizedBox(width: AppSpacing.sm),
                  Text(
                    '${formatMoney(currentMinor)} / ${formatMoney(targetMinor)}',
                    style: TextStyle(
                      fontSize: AppText.caption,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
               SizedBox(height: 6),
              ProgressBar(
                value: progress,
                height: 4,
                color: progress >= 1 ? colors.green : colors.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicsCard extends StatelessWidget {
  const _DynamicsCard({
    required this.buckets,
    required this.totals,
    required this.transactions,
    required this.sessions,
  });

  final List<_Bucket> buckets;
  final _MoneyTotals totals;
  final List<FinanceTransaction> transactions;
  final List<FocusSession> sessions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxMoney = _bucketMaxMoney(buckets, totals, transactions);
    final maxMinutes = _bucketMaxMinutes(buckets, sessions);

    return Padding(
      padding:  EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LegendDot(color: colors.red, label: AppLocalizations.of(context)!.insightsExpense),
               SizedBox(width: AppSpacing.md),
              _LegendDot(color: colors.accent, label: AppLocalizations.of(context)!.dashboardFocus),
            ],
          ),
           SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 104,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final bucket in buckets)
                  Expanded(
                    child: _BucketBars(
                      label: bucket.label,
                      money: totals.expenseIn(
                        bucket.start,
                        bucket.end,
                        transactions,
                      ),
                      minutes: _minutesBetween(
                        sessions,
                        bucket.start,
                        bucket.end,
                      ),
                      maxMoney: maxMoney,
                      maxMinutes: maxMinutes,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
         SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: AppText.caption,
            color: colors.secondaryLabel,
          ),
        ),
      ],
    );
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
               SizedBox(width: 2),
              _Bar(
                value: minutes.toDouble(),
                max: maxMinutes.toDouble(),
                color: colors.accent,
              ),
            ],
          ),
        ),
         SizedBox(height: AppSpacing.xs + 2),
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
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Container(
      width: 6,
      height: ratio <= 0 ? 2 : 66 * ratio,
      decoration: BoxDecoration(
        color: ratio <= 0 ? context.colors.cardElevated : color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
