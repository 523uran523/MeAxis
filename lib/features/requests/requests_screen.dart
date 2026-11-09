import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/spending_request.dart';
import '../../state/finance_store.dart';
import '../../state/requests_store.dart';
import '../licensing/limit_checks.dart';
import 'request_sheet.dart';
import '../../l10n/app_localizations.dart';

/// Табы экран запросов.
enum _ReqTab { pending, decided }

/// Экран «Запросы-одобрения» — «мама, можно купить?».
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  _ReqTab _tab = _ReqTab.pending;

  Future<void> _create(RequestsStore store) async {
    if (!await Limits.request(context)) return;
    if (!mounted) return;
    final request = await showCupertinoModalPopup<SpendingRequest?>(
      context: context,
      builder: (sheetContext) => RequestSheet(store: store),
    );
    if (request != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _approve(
    BuildContext ctx,
    SpendingRequest request,
    RequestsStore store,
  ) async {
    String? targetAccountId = request.accountId;
    if (targetAccountId == null) {
      final accounts = context.read<FinanceStore>().activeAccounts;
      if (accounts.isEmpty) return;
      if (accounts.length == 1) {
        targetAccountId = accounts.first.id;
      } else {
        final chosen = await showAppActionSheet<Account>(
          ctx,
          title: 'Счёт',
          options: accounts,
          labelOf: (a) => '${a.name}  ·  ${formatMoney(a.balanceMinor)}',
        );
        if (chosen == null) return;
        targetAccountId = chosen.id;
      }
    }

    final ok = await showAppConfirm(
      ctx,
      title: AppLocalizations.of(context)!.requestsApproveTitle,
      message: '${request.title} — ${formatMoney(request.amountMinor)}',
      confirmLabel: AppLocalizations.of(context)!.requestsApprove,
    );
    if (!ok) return;
    final success = await store.approve(request.id, accountId: targetAccountId);
    if (success && mounted) setState(() {});
  }

  Future<void> _decline(
    BuildContext ctx,
    SpendingRequest request,
    RequestsStore store,
  ) async {
    final ok = await showAppConfirm(
      ctx,
      title: AppLocalizations.of(context)!.requestsRejectTitle,
      message: '${request.title} — ${formatMoney(request.amountMinor)}',
      confirmLabel: AppLocalizations.of(context)!.requestsReject,
      destructive: true,
    );
    if (!ok) return;
    await store.decline(request.id);
    if (mounted) setState(() {});
  }

  Future<void> _cancel(
    BuildContext ctx,
    SpendingRequest request,
    RequestsStore store,
  ) async {
    final ok = await showAppConfirm(
      ctx,
      title: AppLocalizations.of(context)!.requestsCancelTitle,
      message: request.title,
      confirmLabel: AppLocalizations.of(context)!.requestsCancelBtn,
    );
    if (!ok) return;
    await store.cancel(request.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RequestsStore>();
    final colors = context.colors;
    final pending = store.pendingForMe;
    final decided = store.decided;
    final pendingCount = pending.length;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.requestsTitle),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.requestsCreate,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _create(store),
            child: const Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            AppSegmented<_ReqTab>(
              values: _ReqTab.values,
              selected: _tab,
              labelOf: (t) => switch (t) {
                _ReqTab.pending => AppLocalizations.of(context)!.requestsPending,
                _ReqTab.decided => AppLocalizations.of(context)!.requestsDecided,
              },
              onChanged: (t) => setState(() => _tab = t),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
            ),
            Expanded(
              child: _tab == _ReqTab.pending
                  ? pendingCount == 0
                      ? Center(
                          child: EmptyState(
                            title: AppLocalizations.of(context)!.requestsNoPending,
                            message:
                                AppLocalizations.of(context)!.requestsNoPendingDesc,
                            tip: AppLocalizations.of(context)!.requestsChildCanAsk,
                            actions: [
                              PrimaryButton(
                                label: AppLocalizations.of(context)!.requestsCreate,
                                onPressed: () => _create(store),
                              ),
                            ],
                          ),
                        )
                      : ListView(
                          padding: AppSpacing.page,
                          children: [
                            for (final req in pending)
                              _PendingRequestTile(
                                request: req,
                                onApprove: () =>
                                    _approve(context, req, store),
                                onDecline: () =>
                                    _decline(context, req, store),
                                onCancel: () =>
                                    _cancel(context, req, store),
                              ),
                          ],
                        )
                  : decided.isEmpty
                      ? Center(
                          child: Text(
                            AppLocalizations.of(context)!.requestsNoDecided,
                            style: TextStyle(
                              fontSize: AppText.body,
                              color: CupertinoColors.inactiveGray,
                            ),
                          ),
                        )
                      : ListView(
                          padding: AppSpacing.page,
                          children: [
                            for (final req in decided)
                              _DecidedRequestTile(request: req),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Плитка ожидающего запроса.
class _PendingRequestTile extends StatelessWidget {
  const _PendingRequestTile({
    required this.request,
    required this.onApprove,
    required this.onDecline,
    required this.onCancel,
  });

  final SpendingRequest request;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.tint(colors.orange, 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Icon(
                  CupertinoIcons.cart,
                  size: 17,
                  color: colors.orange,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.title,
                      style: TextStyle(
                        fontSize: AppText.subhead,
                        fontWeight: FontWeight.w600,
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(request.amountMinor),
                      style: TextStyle(
                        fontSize: AppText.caption,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.tint(colors.orange, 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'ждёт',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.orange,
                  ),
                ),
              ),
            ],
          ),
          if (request.note != null && request.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              request.note!,
              style: TextStyle(
                fontSize: AppText.footnote,
                color: colors.tertiaryLabel,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: AppLocalizations.of(context)!.requestsApprove,
                  onPressed: onApprove,
                  icon: CupertinoIcons.checkmark,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SecondaryButton(
                  label: AppLocalizations.of(context)!.requestsReject,
                  onPressed: onDecline,
                  destructive: true,
                  icon: CupertinoIcons.xmark,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onCancel,
                child: Icon(
                  CupertinoIcons.clear_thick,
                  size: 18,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Плитка решённого запроса.
class _DecidedRequestTile extends StatelessWidget {
  const _DecidedRequestTile({required this.request});

  final SpendingRequest request;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusColor = switch (request.status) {
      SpendingRequestStatus.approved => colors.green,
      SpendingRequestStatus.declined => colors.red,
      SpendingRequestStatus.cancelled => colors.secondaryLabel,
      _ => colors.secondaryLabel,
    };
    final statusIcon = switch (request.status) {
      SpendingRequestStatus.approved =>
        CupertinoIcons.checkmark_seal,
      SpendingRequestStatus.declined =>
        CupertinoIcons.slash_circle,
      SpendingRequestStatus.cancelled =>
        CupertinoIcons.clear,
      _ => CupertinoIcons.circle,
    };

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.tint(statusColor, 0.12),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Icon(
              statusIcon,
              size: 17,
              color: statusColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.title,
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    fontWeight: FontWeight.w500,
                    color: colors.label,
                    decoration: request.status !=
                            SpendingRequestStatus.approved
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  request.status.label,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(request.amountMinor),
            style: TextStyle(
              fontSize: AppText.subhead,
              fontWeight: FontWeight.w600,
              color: colors.label,
            ),
          ),
        ],
      ),
    );
  }
}
