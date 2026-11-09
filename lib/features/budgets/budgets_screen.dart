import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../budgets/budget_form_screen.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final key = '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

    final bs = store.budgets.where((b) {
      final period = const {'month', 'week', 'year'}.contains(b.period)
          ? b.period
          : 'month';
      if (period == 'year') {
        final year = int.tryParse(b.periodKey.trim());
        return year == _month.year;
      }
      if (period == 'week') {
        final parts = b.periodKey.split('-');
        if (parts.length >= 3) {
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final d = int.tryParse(parts[2]);
          if (y != null && m != null && d != null) {
            final date = DateTime(y, m, d);
            if (date.year == y && date.month == m && date.day == d) {
              final monday = DateTime(
                date.year,
                date.month,
                date.day,
              ).subtract(Duration(days: date.weekday - DateTime.monday));
              final weekEnd = monday.add(const Duration(days: 7));
              final monthStart = DateTime(_month.year, _month.month, 1);
              final monthEnd = DateTime(_month.year, _month.month + 1, 1);
              return monday.isBefore(monthEnd) && weekEnd.isAfter(monthStart);
            }
          }
        }
        return false;
      }
      // month
      if (b.periodKey.length < 7) return false;
      return b.periodKey.substring(0, 7) == key;
    }).toList();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Бюджеты · ${_month.month}.${_month.year}'),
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
              child: const Icon(CupertinoIcons.add),
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => const BudgetFormScreen(),
                  fullscreenDialog: true,
                ),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: bs.isEmpty
            ? Center(
                child: EmptyState(
                  title: AppLocalizations.of(context)!.budgetsEmpty,
                  message: AppLocalizations.of(context)!.budgetsAddLimitDesc,
                  tip: AppLocalizations.of(context)!.budgetsSetLimitDesc,
                  actions: [
                    PrimaryButton(
                      label: AppLocalizations.of(context)!.budgetsCreate,
                      onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => const BudgetFormScreen(),
                          fullscreenDialog: true,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: bs.length,
                itemBuilder: (context, i) {
                  final b = bs[i];
                  final spent = store.spentForBudget(b);
                  final pct = b.limitAmountMinor == 0
                      ? 0.0
                      : spent / b.limitAmountMinor;
                  final over = spent > b.limitAmountMinor;
                  final cat = b.categoryId == null
                      ? null
                      : store.categoryById(b.categoryId!);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => BudgetFormScreen(budget: b),
                          fullscreenDialog: true,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        cat?.name ?? AppLocalizations.of(context)!.budgetsTotal,
                                        style: TextStyle(
                                          color: colors.label,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (over) ...[
                                      const SizedBox(width: 8),
                                      Pill(
                                        '${(pct * 100).toStringAsFixed(0)}%',
                                        color: colors.red,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!_isChildRestricted(context))
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  child: Icon(
                                    CupertinoIcons.delete,
                                    size: 18,
                                    color: colors.red,
                                  ),
                                  onPressed: () async {
                                    final ok = await showAppConfirm(
                                      context,
                                      title: AppLocalizations.of(context)!.budgetsDeleteQ,
                                      message: AppLocalizations.of(context)!.budgetsCannotUndo,
                                      destructive: true,
                                    );
                                    if (ok) await store.deleteBudget(b.id);
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatMoney(spent)} / ${formatMoney(b.limitAmountMinor)}',
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ProgressBar(
                            value: pct.clamp(0.0, 1.0),
                            color: over ? colors.red : colors.accent,
                            semanticLabel:
                                'Использовано бюджета ${cat?.name ?? AppLocalizations.of(context)!.budgetsTotal}',
                          ),
                          if (over)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Перерасход: ${formatMoney(spent - b.limitAmountMinor)}',
                                style: TextStyle(
                                  color: colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

bool _isChildRestricted(BuildContext context) {
  try {
    final store = context.read<FinanceStore>();
    final active = store.members.where((m) => m.deletedAt == null).toList();
    if (active.isEmpty) return false;
    return active.every((m) => m.isChild);
  } catch (_) {
    return false;
  }
}
