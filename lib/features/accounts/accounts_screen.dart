import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../state/finance_store.dart';
import '../accounts/account_form_screen.dart';
import '../accounts/reconcile_sheet.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String? _selectedId;
  bool _showArchive = false;

  Future<void> _openForm([Account? account]) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => AccountFormScreen(account: account),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final wide = MediaQuery.of(context).size.width >= 700;

    if (store.accounts.isEmpty) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar:  CupertinoNavigationBar(middle: Text(AppLocalizations.of(context)!.fhAccounts)),
        child: SafeArea(
          child: Center(
            child: EmptyState(
              title: AppLocalizations.of(context)!.accountsEmpty,
              message: AppLocalizations.of(context)!.accountsAddFirst,
              tip: AppLocalizations.of(context)!.accountsNeededForOps,
              actions: [
                PrimaryButton(
                  label: AppLocalizations.of(context)!.accountsAddAccount,
                  onPressed: () => _openForm(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final visible = _showArchive ? store.accounts : store.activeAccounts;
    if (visible.isNotEmpty) {
      if (_selectedId == null || !visible.any((a) => a.id == _selectedId)) {
        _selectedId = visible.first.id;
      }
    } else {
      _selectedId = null;
    }
    final selected = _selectedId == null
        ? null
        : visible.where((a) => a.id == _selectedId).firstOrNull;

    final archivedCount = store.accounts.where((a) => a.isArchived).length;
    final total = store.totalBalanceMinor;

    Widget list() {
      return ListView(
        padding:  EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        children: [
          _TotalBalanceCard(
            totalMinor: total,
            accounts: store.activeAccounts.length,
          ),
           SizedBox(height: AppSpacing.xl),
          if (visible.isEmpty)
            EmptyState(
              title: AppLocalizations.of(context)!.accountsAllArchived,
              message: AppLocalizations.of(context)!.accountsShowArchiveOrAdd,
              actions: [
                PrimaryButton(
                  label: AppLocalizations.of(context)!.accountsShowArchive,
                  onPressed: () => setState(() => _showArchive = true),
                ),
              ],
            )
          else
            AppSection(
              title: _showArchive ? AppLocalizations.of(context)!.accountsAllAccounts : AppLocalizations.of(context)!.accountsMine,
              margin: EdgeInsets.zero,
              children: [
                for (final account in visible)
                  AppListTile(
                    title: account.name,
                    subtitle: account.isArchived
                        ? AppLocalizations.of(context)!.membersInArchive
                        : _accountSubtitle(account),
                    icon: _accountIcon(account.icon),
                    iconColor: Color(account.color),
                    showChevron: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (account.reconciledAt != null)
                          Padding(
                            padding:  EdgeInsets.only(right: AppSpacing.xs),
                            child: Icon(
                              CupertinoIcons.checkmark_circle,
                              size: 14,
                              color: colors.green,
                            ),
                          ),
                        Text(
                          formatMoney(
                            account.balanceMinor,
                            currency: account.currency,
                          ),
                          style: TextStyle(
                            fontSize: AppText.body,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: colors.label,
                            fontFeatures:  [FontFeature.tabularFigures()],
                          ),
                        ),
                         SizedBox(width: AppSpacing.xs),
                        Semantics(
                          button: true,
                          label: 'Действия со счётом ${account.name}',
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize:  Size(32, 32),
                            onPressed: () => _showAccountActions(
                              store,
                              account,
                              wide: wide,
                            ),
                            child: Icon(
                              CupertinoIcons.ellipsis,
                              size: 16,
                              color: colors.tertiaryLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      if (wide) {
                        setState(() => _selectedId = account.id);
                      } else {
                        _openForm(account);
                      }
                    },
                  ),
              ],
            ),
          if (archivedCount > 0) ...[
             SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: _showArchive
                  ? AppLocalizations.of(context)!.commonHideArchive
                  : 'Показать архив ($archivedCount)',
              icon: _showArchive
                  ? CupertinoIcons.chevron_up
                  : CupertinoIcons.archivebox,
              onPressed: () => setState(() => _showArchive = !_showArchive),
            ),
          ],
        ],
      );
    }

    final body = wide
        ? Row(
            children: [
              SizedBox(width: 380, child: list()),
              Container(width: 0.5, color: colors.separator),
              Expanded(
                child: _AccountDetails(
                  account: selected,
                  onEdit: _openForm,
                  onReconcile: (account) => showReconcileSheet(context, account),
                ),
              ),
            ],
          )
        : list();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.fhAccounts),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.accountsAddAccount,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(),
            child:  Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(child: body),
    );
  }

  Future<void> _showAccountActions(
    FinanceStore store,
    Account account, {
    required bool wide,
  }) async {
    final actions = <String, Future<void> Function()>{
      AppLocalizations.of(context)!.commonEdit: () async {
        if (wide) setState(() => _selectedId = account.id);
        await _openForm(account);
      },
      AppLocalizations.of(context)!.reconcileBalance: () => showReconcileSheet(context, account),
      if (account.isArchived)
        AppLocalizations.of(context)!.commonRestore: () => store.archiveAccount(account.id, false)
      else
        AppLocalizations.of(context)!.commonArchive: () => store.archiveAccount(account.id, true),
    };

    final labels = actions.keys.toList();
    final choice = await showAppActionSheet<String>(
      context,
      title: account.name,
      options: labels,
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({required this.totalMinor, required this.accounts});

  final int totalMinor;
  final int accounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding:  EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.dashboardOnAccounts,
            style: TextStyle(
              fontSize: AppText.footnote,
              fontWeight: FontWeight.w500,
              color: colors.secondaryLabel,
            ),
          ),
           SizedBox(height: AppSpacing.xxs),
          Text(
            formatMoney(totalMinor),
            style: TextStyle(
              fontSize: AppText.largeTitle,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: colors.label,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: AppSpacing.xxs),
          Text(
            '$accounts ${pluralRu(accounts, ['счёт', 'счёта', 'счетов'])}',
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.tertiaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountDetails extends StatelessWidget {
  const _AccountDetails({
    required this.account,
    required this.onEdit,
    required this.onReconcile,
  });

  final Account? account;
  final ValueChanged<Account> onEdit;
  final ValueChanged<Account> onReconcile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = account;
    if (current == null) {
      return Center(
        child: Padding(
          padding:  EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'Выберите счёт',
            style: TextStyle(color: colors.secondaryLabel),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding:  EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _accountIcon(current.icon),
                size: 22,
                color: Color(current.color),
              ),
               SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  current.name,
                  style: TextStyle(
                    fontSize: AppText.title,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: colors.label,
                  ),
                ),
              ),
              if (current.isArchived)  Pill(AppLocalizations.of(context)!.membersInArchive),
            ],
          ),
           SizedBox(height: AppSpacing.xxs),
          Text(
            current.type.label,
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.secondaryLabel,
            ),
          ),
          if (current.reconciledAt != null) ...[
             SizedBox(height: AppSpacing.xs),
            Text(
              'Сверено: ${formatFullDate(current.reconciledAt!)}',
              style: TextStyle(
                fontSize: AppText.footnote,
                color: colors.green,
              ),
            ),
          ],
           SizedBox(height: AppSpacing.xl),
          AppCard(
            padding:  EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.financeBalance,
                  style: TextStyle(
                    fontSize: AppText.footnote,
                    color: colors.secondaryLabel,
                  ),
                ),
                 SizedBox(height: AppSpacing.xxs),
                Text(
                  formatMoney(
                    current.balanceMinor,
                    currency: current.currency,
                  ),
                  style: TextStyle(
                    fontSize: AppText.largeTitle,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: colors.label,
                    fontFeatures:  [FontFeature.tabularFigures()],
                  ),
                ),
                 SizedBox(height: AppSpacing.xs),
                Text(
                  current.currency,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
              ],
            ),
          ),
           SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: AppLocalizations.of(context)!.commonEdit,
            icon: CupertinoIcons.pencil,
            onPressed: () => onEdit(current),
          ),
           SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: AppLocalizations.of(context)!.reconcileBalance,
            icon: CupertinoIcons.checkmark_circle,
            onPressed: () => onReconcile(current),
          ),
        ],
      ),
    );
  }
}

IconData _accountIcon(int code) {
  switch (code) {
    case 0xf8e3:
      return CupertinoIcons.house_alt;
    case 0xf48c:
      return CupertinoIcons.tag;
    case 0xf8e9:
      return CupertinoIcons.money_dollar;
    case 0xf5b0:
      return CupertinoIcons.calendar;
    case 0xf5c7:
      return CupertinoIcons.chart_pie;
    case 0xf8ca:
      return CupertinoIcons.compass;
    case 0xf647:
      return CupertinoIcons.ellipsis_circle;
    default:
      return CupertinoIcons.creditcard;
  }
}

String _accountSubtitle(Account account) {
  final parts = <String>[account.type.label];
  if (account.reconciledAt != null) {
    parts.add('Сверено: ${formatDay(account.reconciledAt!)}');
  }
  return parts.join(' · ');
}
