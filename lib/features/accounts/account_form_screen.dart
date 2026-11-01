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
  bool _archived = false;
  int _color = 0xFF007AFF;
  late int _icon;

  static const _icons = <IconData>[
    CupertinoIcons.creditcard,
    CupertinoIcons.house_alt,
    CupertinoIcons.tag,
    CupertinoIcons.money_dollar,
    CupertinoIcons.calendar,
    CupertinoIcons.chart_pie,
    CupertinoIcons.compass,
    CupertinoIcons.ellipsis_circle,
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _nameController = TextEditingController(text: a?.name ?? '');
    _balanceController = TextEditingController(
      text: a == null ? '' : (a.balanceMinor / 100.0).toStringAsFixed(2),
    );
    _type = a?.type ?? AccountType.cash;
    _currency =
        a?.currency ?? context.read<SettingsController>().defaultCurrency;
    _archived = a?.isArchived ?? false;
    _color = a?.color ?? 0xFF007AFF;
    _icon = a?.icon ?? 0xF30C;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _pickCurrency() {
    const currencies = ['RUB', 'USD', 'EUR'];
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 260,
        color: context.colors.card,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 30,
                scrollController: FixedExtentScrollController(
                  initialItem: currencies
                      .indexOf(_currency)
                      .clamp(0, currencies.length - 1),
                ),
                onSelectedItemChanged: (i) =>
                    setState(() => _currency = currencies[i]),
                children: currencies
                    .map(
                      (c) => Center(
                        child: Text(c, style: const TextStyle(fontSize: 15)),
                      ),
                    )
                    .toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () => Navigator.of(mc).pop(),
                child: const Text('Готово'),
              ),
            ),
          ],
        ),
      ),
    );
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.account != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  _archived ? 'Восстановить' : 'Архивировать',
                  style: TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final ok = await showAppConfirm(
                    context,
                    title: _archived
                        ? 'Восстановить счёт?'
                        : 'Архивировать счёт?',
                    message: _archived
                        ? 'Счёт вернётся в списки.'
                        : 'Он скроется из списков, но останется в истории.',
                    destructive: !_archived,
                    confirmLabel: _archived ? 'Восстановить' : 'Архивировать',
                  );
                  if (!ok) return;
                  await store.archiveAccount(widget.account!.id, !_archived);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: 'Сохранить',
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _save,
                child: const Text('Сохранить'),
              ),
            ),
          ],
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
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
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
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text('Наличные'),
                      ),
                      AccountType.card: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text('Карта'),
                      ),
                      AccountType.deposit: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text('Вклад'),
                      ),
                      AccountType.savings: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text('Накоп.'),
                      ),
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        const [
                              0xFF007AFF,
                              0xFF34C759,
                              0xFFFF9500,
                              0xFFAF52DE,
                              0xFFFF3B30,
                              0xFF8E8E93,
                            ]
                            .map(
                              (c) => GestureDetector(
                                onTap: () => setState(() => _color = c),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Color(c),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _color == c
                                          ? colors.label
                                          : colors.separator,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _icons.map((ic) {
                      return GestureDetector(
                        onTap: () => setState(() => _icon = ic.codePoint),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _icon == ic.codePoint
                                  ? colors.label
                                  : colors.separator,
                              width: 2,
                            ),
                          ),
                          child: Icon(ic, size: 20, color: colors.label),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _balanceController,
                    placeholder: 'Баланс',
                    textInputAction: TextInputAction.done,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    onPressed: _pickCurrency,
                    child: Row(
                      children: [
                        const Text('Валюта'),
                        const Spacer(),
                        Text(
                          _currency,
                          style: TextStyle(color: colors.secondaryLabel),
                        ),
                        const SizedBox(width: 6),
                        const Icon(CupertinoIcons.chevron_down, size: 12),
                      ],
                    ),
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
        color: _color,
        icon: _icon,
        balanceMinor: balance,
        createdAt: now,
        updatedAt: now,
      );
      await store.addAccount(acc);
    } else {
      final updated = widget.account!.copyWith(
        name: name,
        type: _type,
        currency: _currency,
        color: _color,
        icon: _icon,
        balanceMinor: balance,
        updatedAt: now,
      );
      await store.updateAccount(updated);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
