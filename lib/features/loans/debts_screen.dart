import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/calculators/settle_up_calculator.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/debt.dart';
import '../loans/debt_form_screen.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.debtsTitle),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const DebtFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: store.debts.isEmpty
                ? Center(
                    child: EmptyState(
                      title: AppLocalizations.of(context)!.debtsEmpty,
                      message: AppLocalizations.of(context)!.debtsAddDesc,
                      tip: AppLocalizations.of(context)!.debtsPartialNote,
                      actions: [
                        PrimaryButton(
                          label: AppLocalizations.of(context)!.debtsCreate,
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const DebtFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _SettleUpSection(store: store),
                      for (final d in store.debts)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _DebtCard(debt: d, store: store),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// «Кто кому должен»: сальдо внутренних долгов семьи и минимальные расчёты.
class _SettleUpSection extends StatelessWidget {
  const _SettleUpSection({required this.store});

  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final internal = store.debts.where(SettleUpCalculator.isInternal);
    if (internal.isEmpty || store.activeMembers.length < 2) {
      return const SizedBox.shrink();
    }
    final nets = SettleUpCalculator.nets(internal);
    final transfers = SettleUpCalculator.minimalTransfers(nets);
    String nameOf(String id) =>
        store.activeMembers.where((m) => m.id == id).firstOrNull?.name ??
        AppLocalizations.of(context)!.debtsMember;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSection(
        title: AppLocalizations.of(context)!.debtsWhoOwesWhom,
        margin: EdgeInsets.zero,
        footer: transfers.isEmpty
            ? AppLocalizations.of(context)!.debtsAllSettled
            : AppLocalizations.of(context)!.debtSettleFooter(
                  transfers.length,
                  pluralRu(
                    transfers.length,
                    [
                      AppLocalizations.of(context)!.debtsTransferSingle,
                      AppLocalizations.of(context)!.debtsTransferFew,
                      AppLocalizations.of(context)!.debtsTransferMany,
                    ],
                  ),
                ),
        children: [
          if (transfers.isEmpty)
            AppListTile(
              title: AppLocalizations.of(context)!.debtsSettled,
              showChevron: false,
            )
          else
            for (final transfer in transfers)
              AppListTile(
                icon: CupertinoIcons.arrow_right_circle,
                iconColor: colors.orange,
                title:
                    '${nameOf(transfer.fromMemberId)} → '
                    '${nameOf(transfer.toMemberId)}',
                subtitle: AppLocalizations.of(context)!.debtsTransferCloses,
                info: formatMoney(transfer.amountMinor),
                onTap: () => _settle(context, transfer),
              ),
        ],
      ),
    );
  }

  Future<void> _settle(
    BuildContext context,
    SettleTransfer transfer,
  ) async {
    final account = store.activeAccounts.firstOrNull;
    if (account == null) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.debtSettleNoAccount,
        message: AppLocalizations.of(context)!.debtSettleNoAccountMsg,
      );
      return;
    }
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.debtSettleConfirmTitle,
      message: AppLocalizations.of(context)!.debtSettleConfirmMsg(account.name),
      confirmLabel: AppLocalizations.of(context)!.debtSettleAction,
    );
    if (!ok || !context.mounted) return;
    await store.settleUp(
      fromMemberId: transfer.fromMemberId,
      toMemberId: transfer.toMemberId,
      amountMinor: transfer.amountMinor,
      accountId: account.id,
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard({required this.debt, required this.store});

  final Debt debt;
  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final d = debt;
    final isIOwe = d.type == 'iOwe';
    return AppCard(
      onTap: () => Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => DebtFormScreen(debt: d),
          fullscreenDialog: true,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.title,
                  style: TextStyle(
                    color: colors.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${d.counterparty} · '
                  '${isIOwe ? AppLocalizations.of(context)!.debtIOwe : AppLocalizations.of(context)!.debtOwedToMe}',
                  style: TextStyle(
                    color: colors.secondaryLabel,
                    fontSize: 12,
                  ),
                ),
                Builder(
                  builder: (ctx) {
                    final parts = <String>[];
                    if (d.accountId != null) {
                      final accs = store.accounts
                          .where((a) => a.id == d.accountId)
                          .toList();
                      if (accs.isNotEmpty) {
                        parts.add(accs.first.name);
                      }
                    }
                    if (d.note != null && d.note!.trim().isNotEmpty) {
                      parts.add(d.note!.trim());
                    }
                    if (parts.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      parts.join(' · '),
                      style: TextStyle(
                        color: colors.secondaryLabel,
                        fontSize: 11,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ],
            ),
          ),
          Text(
            formatMoney(d.remainingMinor),
            style: TextStyle(
              color: isIOwe ? colors.red : colors.green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          if (!d.isClosed)
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.money_dollar, size: 18),
              onPressed: () => _payDebt(context, store, d),
            ),
          if (d.isClosed)
            Icon(
              CupertinoIcons.check_mark_circled,
              color: colors.green,
              size: 18,
            ),
        ],
      ),
    );
  }
}

Future<void> _payDebt(
  BuildContext context,
  FinanceStore store,
  Debt debt,
) async {
  final controller = TextEditingController();
  final text = await showCupertinoDialog<String>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: Text(AppLocalizations.of(dialogContext)!.debtPartialPayTitle),
      content: CupertinoTextField(
        controller: controller,
        placeholder: AppLocalizations.of(dialogContext)!.debtAmountLabel,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        CupertinoDialogAction(
          child: Text(AppLocalizations.of(dialogContext)!.commonCancel),
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          child: Text(AppLocalizations.of(dialogContext)!.commonApply),
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
        ),
      ],
    ),
  );
  controller.dispose();
  if (text == null) return;
  final amount = parseMoneyToMinor(text);
  if (amount <= 0) return;
  await store.payDebt(debt, amount);
  if (context.mounted) {
    await showAppAlert(
      context,
      title: AppLocalizations.of(context)!.commonFinish,
      message: AppLocalizations.of(context)!
          .debtReducedMsg(formatMoney(amount)),
    );
  }
}
