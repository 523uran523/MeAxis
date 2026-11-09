import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';

/// Сверка баланса: фактическая сумма + дата, одна корректирующая операция.
///
/// Возвращает `true`, если сверка применена. Дата сохраняется в счёте
/// (`reconciledAt`), чтобы в списке было видно «Сверено: …».
Future<bool> showReconcileSheet(
  BuildContext context,
  Account account,
) async =>
    (await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => ReconcileSheet(account: account),
    )) ??
    false;

class ReconcileSheet extends StatefulWidget {
  const ReconcileSheet({super.key, required this.account});

  final Account account;

  @override
  State<ReconcileSheet> createState() => _ReconcileSheetState();
}

class _ReconcileSheetState extends State<ReconcileSheet> {
  late final TextEditingController _controller;
  late DateTime _date;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: (widget.account.balanceMinor / 100.0).toStringAsFixed(2),
    );
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _actualMinor => tryParseMoneyToMinor(_controller.text);

  int? get _diff {
    final actual = _actualMinor;
    if (actual == null) return null;
    return actual - widget.account.balanceMinor;
  }

  Future<void> _apply(FinanceStore store) async {
    final diff = _diff;
    if (diff == null) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.reconcileInvalidAmount,
        message: AppLocalizations.of(context)!.reconcileInvalidAmountMsg,
      );
      return;
    }
    setState(() => _busy = true);
    // Дата сверки: полдень, чтобы «Сверено» покрывало весь выбранный день.
    final reconciledAt = DateTime(_date.year, _date.month, _date.day, 12);
    if (diff != 0) {
      await store.addTransaction(
        FinanceTransaction(
          id: newId(),
          type: diff > 0 ? TransactionType.income : TransactionType.expense,
          amountMinor: diff.abs(),
          accountId: widget.account.id,
          date: reconciledAt,
          note: AppLocalizations.of(context)!.reconcileAdjustNote,
          tags: const ['adjustment'],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    }
    // addTransaction уже сдвинул баланс и обновил updatedAt — берём свежую
    // версию счёта и проставляем только дату сверки.
    final fresh = store.accountById(widget.account.id) ?? widget.account;
    await store.updateAccount(
      fresh.copyWith(reconciledAt: reconciledAt),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final diff = _diff;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.md,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)!.reconcileSheetTitle(
                widget.account.name,
              ),
              style: TextStyle(
                color: colors.label,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppLocalizations.of(context)!.reconcileBookedBalance(
                formatMoney(widget.account.balanceMinor),
              ),
              style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.md),
            AppField(
              controller: _controller,
              hint: AppLocalizations.of(context)!.reconcileActualHint,
              icon: CupertinoIcons.money_dollar,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppListTile(
              title: AppLocalizations.of(context)!.reconcileDateLabel,
              icon: CupertinoIcons.calendar,
              iconColor: colors.secondaryLabel,
              info: formatFullDate(_date),
              onTap: _pickDate,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (diff == null)
              Text(
                AppLocalizations.of(context)!.reconcileEnterActual,
                style: TextStyle(color: colors.tertiaryLabel, fontSize: 13),
              )
            else if (diff == 0)
              Text(
                AppLocalizations.of(context)!.reconcileMatchNote,
                style: TextStyle(color: colors.green, fontSize: 13),
              )
            else
              Text(
                '${AppLocalizations.of(context)!.reconcileAdjustLabel}${diff > 0 ? "+" : "−"}${formatMoney(diff.abs())}',
                style: TextStyle(
                  color: diff > 0 ? colors.green : colors.red,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: diff == 0
                  ? AppLocalizations.of(context)!.reconcileMarkOk
                  : AppLocalizations.of(context)!.commonApply,
              icon: CupertinoIcons.checkmark_circle,
              onPressed: _busy ? null : () => _apply(context.read<FinanceStore>()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _date,
      title: AppLocalizations.of(context)!.reconcileDateLabel,
    );
    if (picked != null) {
      setState(
        () => _date = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }
}
