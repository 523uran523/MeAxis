import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../state/finance_store.dart';
import '../accounts/account_form_screen.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/transaction.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String? _selectedId;
  bool _showArchive = false;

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
              message: 'Добавьте первый счёт для учета денег',
              tip: 'Добавьте первый счёт для учёта расходов.',
              actions: [
                PrimaryButton(
                  label: 'Добавить счёт',
                  onPressed: () => Navigator.of(context).push(
                    CupertinoPageRoute(
                      builder: (_) => const AccountFormScreen(),
                      fullscreenDialog: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    _selectedId ??= store.accounts.first.id;
    if (!store.accounts.any((a) => a.id == _selectedId)) {
      _selectedId = store.accounts.first.id;
    }
    final selected = store.accounts.firstWhere((a) => a.id == _selectedId);

    final archivedCount = store.accounts.where((a) => a.isArchived).length;
    final visibleAccounts = _showArchive
        ? store.accounts
        : store.activeAccounts;

    Widget list() {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final a in visibleAccounts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                onTap: () {
                  if (wide) {
                    setState(() => _selectedId = a.id);
                  } else {
                    Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => AccountFormScreen(account: a),
                        fullscreenDialog: true,
                      ),
                    );
                  }
                },
                child: Container(
                  decoration: a.id == _selectedId && wide
                      ? BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        )
                      : null,
                  padding: const EdgeInsets.all(0),
                  child: Row(
                    children: [
                      Icon(
                        _accountIcon(a.icon),
                        size: 18,
                        color: Color(a.color),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(a.name)),
                      if (a.isArchived)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.separator,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Архив',
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        child: const Icon(
                          CupertinoIcons.checkmark_circle,
                          size: 18,
                        ),
                        onPressed: () => _reconcile(context, store, a),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatMoney(a.balanceMinor, currency: a.currency),
                        style: TextStyle(
                          color: colors.label,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (archivedCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: CupertinoButton(
                onPressed: () => setState(() => _showArchive = !_showArchive),
                child: Text(
                  _showArchive
                      ? 'Скрыть архив'
                      : 'Показать архив ($archivedCount)',
                ),
              ),
            ),
        ],
      );
    }

    Future<void> editSelected() async {
      await Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => AccountFormScreen(account: selected),
          fullscreenDialog: true,
        ),
      );
    }

    if (!wide) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar: CupertinoNavigationBar(
          middle: const Text('Счета'),
          backgroundColor: colors.bar,
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Icon(CupertinoIcons.add),
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => const AccountFormScreen(),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        child: SafeArea(child: list()),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Счета'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const AccountFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            SizedBox(width: 360, child: list()),
            Container(width: 0.5, color: colors.separator),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(selected.type.label),
                    const SizedBox(height: 16),
                    StatCardLike(
                      title: 'Баланс',
                      value: formatMoney(
                        selected.balanceMinor,
                        currency: selected.currency,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        CupertinoButton.filled(
                          onPressed: editSelected,
                          child: const Text('Редактировать'),
                        ),
                        const SizedBox(width: 12),
                        CupertinoButton(
                          child: const Text('Сверка баланса'),
                          onPressed: () => _reconcile(context, store, selected),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _reconcile(
  BuildContext context,
  FinanceStore store,
  Account account,
) async {
  final controller = TextEditingController(
    text: (account.balanceMinor / 100.0).toStringAsFixed(2),
  );
  final actualText = await showCupertinoDialog<String>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: const Text('Сверка баланса'),
      content: CupertinoTextField(
        controller: controller,
        placeholder: 'Фактический баланс',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        CupertinoDialogAction(
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          child: const Text('Применить'),
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
        ),
      ],
    ),
  );
  controller.dispose();
  if (actualText == null) return;
  final actualMinor = tryParseMoneyToMinor(actualText);
  if (actualMinor == null) {
    if (!context.mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Неверная сумма'),
        content: const Text('Введите число, например 1250,50.'),
        actions: [
          CupertinoDialogAction(
            child: const Text('Понятно'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
    return;
  }
  final diff = actualMinor - account.balanceMinor;
  if (diff == 0) {
    if (!context.mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Сверка не нужна'),
        content: const Text('Фактический баланс совпадает с учтённым.'),
        actions: [
          CupertinoDialogAction(
            child: const Text('Ок'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
    return;
  }
  final now = DateTime.now();
  final tx = FinanceTransaction(
    id: newId(),
    type: diff > 0 ? TransactionType.income : TransactionType.expense,
    amountMinor: diff.abs(),
    accountId: account.id,
    categoryId: null,
    date: now,
    note: 'Корректировка баланса',
    tags: const ['adjustment'],
    createdAt: now,
    updatedAt: now,
  );
  await store.addTransaction(tx);
}

// Local placeholder to avoid depending on missing UI widget.
class StatCardLike extends StatelessWidget {
  const StatCardLike({super.key, required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: colors.secondaryLabel)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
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
