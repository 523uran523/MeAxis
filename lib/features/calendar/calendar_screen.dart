import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../core/recurring_schedule.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../focus/tasks/task_detail_screen.dart';
import '../recurring/recurring_screen.dart';
import '../loans/debts_screen.dart';
import '../goals/goals_screen.dart';

class FinanceCalendarScreen extends StatefulWidget {
  const FinanceCalendarScreen({super.key});

  @override
  State<FinanceCalendarScreen> createState() => _FinanceCalendarScreenState();
}

class _FinanceCalendarScreenState extends State<FinanceCalendarScreen> {
  late DateTime _month;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();

    // Build events for the month (including all recurring occurrences in this month)
    final events = <DateTime, List<_CalendarEvent>>{};
    final monthStart = DateTime(_month.year, _month.month, 1);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0);

    // Recurring payments: include all occurrences in this month
    for (final payment in finance.recurringPayments) {
      if (!payment.isActive) continue;
      DateTime due = payment.nextDueDate;
      // Find first occurrence in or before this month
      while (due.isBefore(monthStart)) {
        due = shiftRecurringDate(due, payment.frequency);
      }
      // Add all occurrences in this month
      while (!due.isAfter(monthEnd)) {
        final day = _dayKey(due);
        events
            .putIfAbsent(day, () => [])
            .add(
              _CalendarEvent(
                title: payment.title,
                subtitle: payment.type == TransactionType.income
                    ? '+${formatMoney(payment.amountMinor)}'
                    : '-${formatMoney(payment.amountMinor)}',
                amountMinor: payment.amountMinor,
                icon: CupertinoIcons.arrow_2_circlepath,
                color: payment.type == TransactionType.income
                    ? context.colors.green
                    : context.colors.orange,
                isMoney: true,
                recurringPaymentId: payment.id,
              ),
            );
        due = shiftRecurringDate(due, payment.frequency);
      }
    }

    // Plan items: income
    for (final item in finance.planItems) {
      if (item.monthKey != '${_month.year}-${_month.month.toString().padLeft(2, '0')}') continue;
      if (item.kind != 'income') continue;
      // For income plan items without specific date, show on 1st or spread
      final day = DateTime(_month.year, _month.month, 1);
      final key = _dayKey(day);
      events
          .putIfAbsent(key, () => [])
          .add(
            _CalendarEvent(
              title: item.title ?? AppLocalizations.of(context)!.calPlannedIncome,
              subtitle: '+${formatMoney(item.plannedMinor)}',
              amountMinor: item.plannedMinor,
              icon: CupertinoIcons.money_dollar,
              color: context.colors.green,
              isMoney: true,
            ),
          );
    }

    for (final task in focus.tasks) {
      final deadline = task.deadlineAt;
      if (deadline == null) continue;
      final day = _dayKey(deadline);
      events
          .putIfAbsent(day, () => [])
          .add(
            _CalendarEvent(
              title: task.title,
              subtitle: AppLocalizations.of(context)!.calTask,
              amountMinor: 0,
              icon: CupertinoIcons.checkmark_square,
              color: context.colors.accent,
              isMoney: false,
              taskId: task.id,
            ),
          );
    }

    for (final debt in finance.debts) {
      if (debt.remainingMinor <= 0 || debt.dueDate == null) continue;
      final day = _dayKey(debt.dueDate!);
      events
          .putIfAbsent(day, () => [])
          .add(
            _CalendarEvent(
              title: debt.title,
              subtitle: formatMoney(debt.remainingMinor),
              amountMinor: debt.remainingMinor,
              icon: CupertinoIcons.money_dollar,
              color: context.colors.red,
              isMoney: true,
              debtId: debt.id,
            ),
          );
    }
    for (final goal in finance.goals) {
      if (goal.dueDate == null) continue;
      final day = _dayKey(goal.dueDate!);
      events
          .putIfAbsent(day, () => [])
          .add(
            _CalendarEvent(
              title: goal.title,
              subtitle: AppLocalizations.of(context)!.calGoal,
              amountMinor: 0,
              icon: CupertinoIcons.flag,
              color: context.colors.accent,
              isMoney: false,
              goalId: goal.id,
            ),
          );
    }

    // Calculate daily balance forecast for negative day highlighting
    final dailyBalanceForecast = _calculateDailyBalanceForecast(finance, monthStart, monthEnd, events);

    final firstWeekday = _firstWeekday(_month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = <Widget>[];
    // leading empties
    for (var i = 0; i < firstWeekday; i++) {
      cells.add( SizedBox());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final day = DateTime(_month.year, _month.month, d);
      final key = _dayKey(day);
      final hasEvents = events.containsKey(key);
      final isToday = _isToday(day);
      final isSelected = _selectedDay == day;
      final isNegativeForecast = dailyBalanceForecast[key] != null && dailyBalanceForecast[key]! < 0;
      cells.add(
        _DayCell(
          day: d,
          hasEvents: hasEvents,
          isToday: isToday,
          isSelected: isSelected,
          isNegativeForecast: isNegativeForecast,
          onTap: () => setState(() => _selectedDay = day),
        ),
      );
    }
    // fill trailing up to multiple of 7 (max 42)
    while (cells.length < 42) {
      cells.add( SizedBox());
    }

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.calTitle),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _shiftMonth(1),
          child: Icon(CupertinoIcons.chevron_right, size: 18),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding:  EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // month + navigation
            Row(
              children: [
                Semantics(
                  button: true,
                  label: AppLocalizations.of(context)!.calPrevMonth,
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _shiftMonth(-1),
                    child: Icon(
                      CupertinoIcons.chevron_left,
                      color: context.colors.label,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      DateFormat('LLLL yyyy', 'ru').format(_month),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.colors.label,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: AppLocalizations.of(context)!.calNextMonth,
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _shiftMonth(1),
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      color: context.colors.label,
                    ),
                  ),
                ),
              ],
            ),
             SizedBox(height: 12),
            // weekday headers
            Row(
              children:  [AppLocalizations.of(context)!.calMon, AppLocalizations.of(context)!.calTue, AppLocalizations.of(context)!.calWed, AppLocalizations.of(context)!.calThu, AppLocalizations.of(context)!.calFri, AppLocalizations.of(context)!.calSat, AppLocalizations.of(context)!.calSun]
                  .map(
                    (s) => Expanded(
                      child: Center(
                        child: Text(
                          s,
                          style: TextStyle(
                            fontSize: 11,
                            color: null,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
             SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics:  NeverScrollableScrollPhysics(),
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: cells,
            ),
             SizedBox(height: 16),
            SectionLabel(
              _selectedDay == null
                  ? AppLocalizations.of(context)!.calEvents
                  : DateFormat('d MMMM', 'ru').format(_selectedDay!),
            ),
            if (_selectedDay == null)
               Text('')
            else
              (_eventsForDay(_selectedDay!, events).isEmpty)
                  ? AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.calNoEvents,
                            style: TextStyle(
                              color: context.colors.secondaryLabel,
                              fontSize: 13.5,
                            ),
                          ),
                           SizedBox(height: 10),
                          SecondaryButton(
                            label: AppLocalizations.of(context)!.calRecurringPayment,
                            icon: CupertinoIcons.arrow_2_circlepath,
                            onPressed: () => Navigator.of(context).push(
                              CupertinoPageRoute(
                                builder: (_) => RecurringScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        AppCard(
                          padding:  EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Событий: ${_eventsForDay(_selectedDay!, events).length}',
                                  style:  TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                formatMoney(
                                  _eventsForDay(
                                    _selectedDay!,
                                    events,
                                  ).fold<int>(
                                    0,
                                    (sum, e) => sum + e.amountMinor,
                                  ),
                                ),
                                style: TextStyle(
                                  color: context.colors.orange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                         SizedBox(height: 8),
                        for (final e in _eventsForDay(_selectedDay!, events))
                          Padding(
                            padding:  EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              onTap: () {
                                if (e.taskId != null) {
                                  Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>
                                          TaskDetailScreen(taskId: e.taskId!),
                                    ),
                                  );
                                } else if (e.recurringPaymentId != null) {
                                  Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) => RecurringScreen(),
                                    ),
                                  );
                                } else if (e.debtId != null) {
                                  Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>  DebtsScreen(),
                                    ),
                                  );
                                } else if (e.goalId != null) {
                                  Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) => GoalsScreen(),
                                    ),
                                  );
                                }
                              },
                              child: AppCard(
                                padding:  EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Icon(e.icon, color: e.color, size: 20),
                                     SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            e.title,
                                            style:  TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          if (e.subtitle.isNotEmpty)
                                            Text(
                                              e.subtitle,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: context
                                                    .colors
                                                    .secondaryLabel,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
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

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isToday(DateTime day) {
    final now = DateTime.now();
    return day.year == now.year && day.month == now.month && day.day == now.day;
  }

  int _firstWeekday(DateTime month) {
    // JS-like Monday-first: weekday 1 Monday
    final w = DateTime(month.year, month.month, 1).weekday;
    return w - 1; // monday=1 -> 0 leading slots
  }

  List<_CalendarEvent> _eventsForDay(
    DateTime day,
    Map<DateTime, List<_CalendarEvent>> events,
  ) => events[_dayKey(day)] ??  [];

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selectedDay = null;
    });
  }

  /// Calculates daily balance forecast for the month.
  /// Returns a map of day -> forecast balance (negative means overdraft).
  Map<DateTime, int> _calculateDailyBalanceForecast(
    FinanceStore finance,
    DateTime monthStart,
    DateTime monthEnd,
    Map<DateTime, List<_CalendarEvent>> events,
  ) {
    // Start with current total balance
    int runningBalance = finance.totalBalanceMinor;

    // Add past month's income/expense not yet in balance? 
    // Actually, totalBalanceMinor is current actual balance.
    // We need to project forward day by day.

    final forecast = <DateTime, int>{};
    final daysInMonth = monthEnd.day;

    for (var d = 1; d <= daysInMonth; d++) {
      final day = DateTime(monthStart.year, monthStart.month, d);
      final key = _dayKey(day);

      // Apply events for this day
      final dayEvents = events[key];
      if (dayEvents != null) {
        for (final e in dayEvents) {
          if (e.isMoney) {
            runningBalance += e.amountMinor;
          }
        }
      }

      forecast[key] = runningBalance;
    }

    return forecast;
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.hasEvents,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
    this.isNegativeForecast = false,
  });

  final int day;
  final bool hasEvents;
  final bool isToday;
  final bool isSelected;
  final bool isNegativeForecast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = isSelected
        ? colors.accent.withValues(alpha: 0.20)
        : (isToday ? colors.cardElevated : colors.card);
    final fg = isSelected
        ? colors.accent
        : (isNegativeForecast ? colors.red : colors.label);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: isNegativeForecast && !isSelected
              ? Border.all(color: colors.red, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
            if (hasEvents)
              Padding(
                padding:  EdgeInsets.only(top: 2),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isNegativeForecast ? colors.red : colors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (isNegativeForecast && !hasEvents)
              Padding(
                padding:  EdgeInsets.only(top: 2),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CalendarEvent {
   _CalendarEvent({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isMoney,
    this.amountMinor = 0,
    this.taskId,
    this.recurringPaymentId,
    this.debtId,
    this.goalId,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isMoney;
  final int amountMinor;
  final String? taskId;
  final String? recurringPaymentId;
  final String? debtId;
  final String? goalId;
}
