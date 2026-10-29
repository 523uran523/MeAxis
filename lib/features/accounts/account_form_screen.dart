import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';
import '../licensing/limit_checks.dart';

class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({super.key, this.account});

  final Account? account;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late AccountType _type;
  late String _currency;

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _nameController = TextEditingController(text: a?.name ?? '');
    _balanceController = TextEditingController(
        text: a == null ? '' : (a.balanceMinor / 100.0).toStringAsFixed(2));
    _type = a?.type ?? AccountType.cash;
    _currency = a?.currency ?? context.read<SettingsController>().defaultCurrency;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isEdit = widget.account != null;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(isEdit ? 'Редактировать счёт' : 'Новый счёт'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Сохранить'),
          onPressed: _save,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: CupertinoTextField(
                controller: _nameController,
                placeholder: 'Название счёта',
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CupertinoSlidingSegmentedControl<AccountType>(
                groupValue: _type,
                onValueChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
                children: const {
                  AccountType.cash: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Text('Наличные')),
                  AccountType.card: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Text('Карта')),
                  AccountType.deposit: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Text('Вклад')),
                  AccountType.savings: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Text('Накоп.')),
                },
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CupertinoTextField(
                controller: _balanceController,
                placeholder: 'Баланс',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                children: [
                  const Text('Валюта'),
                  const Spacer(),
                  Text(_currency,
                      style: TextStyle(color: colors.secondaryLabel)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }

  Future<void> _save() async {
    final store = context.read<FinanceStore>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    if (widget.account == null && !await Limits.account(context)) return;
    if (!mounted) return;
    final balance = parseMoneyToMinor(_balanceController.text);
    final now = DateTime.now();
    if (widget.account == null) {
      final acc = Account(
        id: newId(),
        name: name,
        type: _type,
        currency: _currency,
        balanceMinor: balance,
        color: 0xFF007AFF,
        createdAt: now,
        updatedAt: now,
      );
      await store.addAccount(acc);
    } else {
      final updated = widget.account!.copyWith(
        name: name,
        type: _type,
        currency: _currency,
        balanceMinor: balance,
        updatedAt: now,
      );
      await store.updateAccount(updated);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
