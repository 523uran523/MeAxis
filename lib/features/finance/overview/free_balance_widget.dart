import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/calculators/free_balance_calculator.dart';
import '../../../core/utils/app_utils.dart';
import '../../../state/finance_store.dart';

/// «Свободно до конца месяца» — компактная плитка для главной «Финансов».
class FreeBalanceWidget extends StatefulWidget {
  const FreeBalanceWidget({super.key, this.compact = false});

  final bool compact;

  @override
  State<FreeBalanceWidget> createState() => _FreeBalanceWidgetState();
}

class _FreeBalanceWidgetState extends State<FreeBalanceWidget> {
  int _freeBalance = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _calculateFreeBalance();
  }

  Future<void> _calculateFreeBalance() async {
    final store = context.read<FinanceStore>();
    try {
      final freeBalance = _calculate(store);
      if (!mounted) return;
      setState(() {
        _freeBalance = freeBalance;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error calculating free balance: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _calculate(FinanceStore store) {
    final totalBalance = store.accounts.fold<int>(
      0,
      (sum, account) => sum + account.balanceMinor,
    );
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: _currentMonthKey(),
      planItems: store.planItems,
    );
    return FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );
  }

  void _showDetails(BuildContext context, FinanceStore store) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => FreeBalanceDetailsSheet(store: store),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (_isLoading) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: const Center(child: CupertinoActivityIndicator()),
      );
    }

    if (widget.compact) {
      return AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () => _showDetails(context, context.read<FinanceStore>()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.arrow_down_right_circle,
                  size: 13,
                  color: colors.accent,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.financeFreeBalance,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppText.caption,
                      fontWeight: FontWeight.w500,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              formatMoney(_freeBalance),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: _freeBalance < 0 ? colors.red : colors.label,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 1),
            Text(
              AppLocalizations.of(context)!.freeUntilMonthEnd,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: colors.tertiaryLabel),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => _showDetails(context, context.read<FinanceStore>()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.dashboardFreeUntilEom,
            style: TextStyle(
              fontSize: AppText.subhead,
              fontWeight: FontWeight.w500,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatMoney(_freeBalance),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: _freeBalance < 0 ? colors.red : colors.label,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context)!.freePerDayLeft(
              formatMoney((_freeBalance / _daysLeftInMonth()).round()),
              _daysLeftInMonth(),
            ),
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(
                AppLocalizations.of(context)!.freeBreakdown,
                style: TextStyle(
                  fontSize: AppText.footnote,
                  fontWeight: FontWeight.w600,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 11,
                color: colors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

int _daysLeftInMonth() {
  final now = DateTime.now();
  final last = DateTime(now.year, now.month + 1, 0);
  return last.day - now.day + 1;
}

String _currentMonthKey() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
}

class FreeBalanceDetailsSheet extends StatelessWidget {
  const FreeBalanceDetailsSheet({super.key, required this.store});

  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final totalBalance = store.accounts.fold<int>(
      0,
      (sum, account) => sum + account.balanceMinor,
    );
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: _currentMonthKey(),
      planItems: store.planItems,
    );
    final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: SheetHandle()),
            const SizedBox(height: AppSpacing.lg),
            Text(
              AppLocalizations.of(context)!.freeHowCalculated,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: colors.label,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _DetailRow(
              label: AppLocalizations.of(context)!.freeBalanceOnAccounts,
              value: formatMoney(totalBalance),
            ),
            const SizedBox(height: AppSpacing.sm),
            _DetailRow(
              label: AppLocalizations.of(context)!.freePlannedIncome,
              value: '+${formatMoney(planData.income)}',
              tint: colors.green,
            ),
            const SizedBox(height: AppSpacing.sm),
            _DetailRow(
              label: AppLocalizations.of(context)!.freeMandatoryExpenses,
              value: '-${formatMoney(planData.mandatory)}',
              tint: colors.red,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Hairline(),
            ),
            _DetailRow(
              label: AppLocalizations.of(context)!.dashboardFreeUntilEom,
              value: formatMoney(freeBalance),
              emphasized: true,
              tint: freeBalance < 0 ? colors.red : colors.label,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppLocalizations.of(context)!.freeExplanation,
              style: TextStyle(
                fontSize: AppText.caption,
                height: 1.35,
                color: colors.secondaryLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: AppLocalizations.of(context)!.ftGotIt,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.tint,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: emphasized ? AppText.body : 14,
              fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
              color: emphasized ? colors.label : colors.secondaryLabel,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          value,
          style: TextStyle(
            fontSize: emphasized ? AppText.headline : 14,
            fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
            color: tint ?? colors.label,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
