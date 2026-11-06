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
        navigationBar: const CupertinoNavigationBar(middle: Text('Счета')),
        child: SafeArea(
          child: Center(
            child: EmptyState(
              title: 'Нет счетов',
              message: 'Добавьте первый счёт, чтобы учитывать деньги.',
              tip: 'Счёт нужен для операций и расчёта свободного остатка.',
              actions: [
                PrimaryButton(
                  label: 'Добавить счёт',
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
        padding: const EdgeInsets.fromLTRB(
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
          const SizedBox(height: AppSpacing.xl),
          if (visible.isEmpty)
            EmptyState(
              title: 'Все счета в архиве',
              message: 'Показать архив или добавьте новый счёт.',
              actions: [
                PrimaryButton(
                  label: 'Показать архив',
                  onPressed: () => setState(() => _showArchive = true),
                ),
              ],
            )
          else
            AppSection(
              title: _showArchive ? 'Все счета' : 'Мои счета',
              margin: EdgeInsets.zero,
              children: [
                for (final account in visible)
                  AppListTile(
                    title: account.name,
                    subtitle: account.isArchived
                        ? 'В архиве'
                        : _accountSubtitle(account),
                    icon: _accountIcon(account.icon),
                    iconColor: Color(account.color),
                    showChevron: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (account.reconciledAt != null)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.xs),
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
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Semantics(
                          button: true,
                          label: 'Действия со счётом ${account.name}',
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(32, 32),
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
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: _showArchive
                  ? 'Скрыть архив'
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
        middle: const Text('Счета'),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: 'Добавить счёт',
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(),
            child: const Icon(CupertinoIcons.add),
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
      'Редактировать': () async {
        if (wide) setState(() => _selectedId = account.id);
        await _openForm(account);
      },
      'Сверка баланса': () => showReconcileSheet(context, account),
      if (account.isArchived)
        'Восстановить': () => store.archiveAccount(account.id, false)
      else
        'В архив': () => store.archiveAccount(account.id, true),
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'На счетах',
            style: TextStyle(
              fontSize: AppText.footnote,
              fontWeight: FontWeight.w500,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            formatMoney(totalMinor),
            style: TextStyle(
              fontSize: AppText.largeTitle,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: colors.label,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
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
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'Выберите счёт',
            style: TextStyle(color: colors.secondaryLabel),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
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
              const SizedBox(width: AppSpacing.sm),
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
              if (current.isArchived) const Pill('В архиве'),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            current.type.label,
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.secondaryLabel,
            ),
          ),
          if (current.reconciledAt != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Сверено: ${formatFullDate(current.reconciledAt!)}',
              style: TextStyle(
                fontSize: AppText.footnote,
                color: colors.green,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Баланс',
                  style: TextStyle(
                    fontSize: AppText.footnote,
                    color: colors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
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
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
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
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Редактировать',
            icon: CupertinoIcons.pencil,
            onPressed: () => onEdit(current),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Сверка баланса',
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
