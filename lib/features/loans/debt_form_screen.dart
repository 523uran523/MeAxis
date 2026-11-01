import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/debt.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';

class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({super.key, this.debt});

  final Debt? debt;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _counterpartyController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _type;
  late DateTime? _dueDate;
  String? _accountId;

  @override
  void initState() {
    super.initState();
    final d = widget.debt;
    _titleController = TextEditingController(text: d?.title ?? '');
    _counterpartyController = TextEditingController(
      text: d?.counterparty ?? '',
    );
    _amountController = TextEditingController(
      text: d == null ? '' : (d.remainingMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: d?.note ?? '');
    _type = d?.type ?? 'iOwe';
    _dueDate = d?.dueDate;
    _accountId = d?.accountId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _counterpartyController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.debt == null ? 'Новый долг' : 'Редактировать'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: 'Сохранить',
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Text('Сохранить'),
            onPressed: () => _save(context),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: CupertinoTextField(
                    controller: _titleController,
                    placeholder: 'Название',
                    textInputAction: TextInputAction.done,
                    autofocus: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _counterpartyController,
                    placeholder: 'Контрагент',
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
                  padding: const EdgeInsets.all(8),
                  child: CupertinoSlidingSegmentedControl<String>(
                    groupValue: _type,
                    onValueChanged: (v) {
                      if (v != null) setState(() => _type = v);
                    },
                    children: const {
                      'iOwe': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Я должен'),
                      ),
                      'owedToMe': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Мне должны'),
                      ),
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _amountController,
                    placeholder: 'Сумма',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickAccount,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.creditcard, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_accountLabel(context))),
                        const Icon(CupertinoIcons.chevron_right, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _noteController,
                    placeholder: 'Заметка',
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
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickDate,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.calendar, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          _dueDate == null
                              ? 'Срок (не указан)'
                              : 'Срок: ${formatFullDate(_dueDate!)}',
                        ),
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

  void _pickDate() {
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _dueDate ?? DateTime.now(),
          onDateTimeChanged: (d) => setState(() => _dueDate = d),
        ),
      ),
    );
  }

  String _accountLabel(BuildContext context) {
    final store = context.read<FinanceStore>();
    if (_accountId == null) return 'Счёт (не привязан)';
    final acc = store.accounts.firstWhere(
      (a) => a.id == _accountId,
      orElse: () => store.accounts.isNotEmpty
          ? store.accounts.first
          : Account(
              id: '',
              name: 'Счёт',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
    );
    if (acc.id.isEmpty) return 'Счёт (не привязан)';
    return acc.name;
  }

  Future<void> _pickAccount() async {
    final store = context.read<FinanceStore>();
    final result = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Счёт'),
        actions: [
          CupertinoActionSheetAction(
            child: const Text('Не привязывать'),
            onPressed: () => Navigator.pop(ctx, '__none__'),
          ),
          ...store.activeAccounts.map(
            (a) => CupertinoActionSheetAction(
              child: Text(a.name),
              onPressed: () => Navigator.pop(ctx, a.id),
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          child: const Text('Отмена'),
          onPressed: () => Navigator.pop(ctx, '__cancel__'),
        ),
      ),
    );
    if (result == null || result == '__cancel__') return;
    setState(() => _accountId = result == '__none__' ? null : result);
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: 'Введите сумму');
      return;
    }
    final now = DateTime.now();
    if (widget.debt == null && !await Limits.debt(context)) return;
    if (!mounted) return;
    final debt = Debt(
      id: widget.debt?.id ?? newId(),
      title: title,
      counterparty: _counterpartyController.text.trim(),
      type: _type,
      amountMinor: amount,
      remainingMinor: widget.debt == null
          ? amount
          : widget.debt!.remainingMinor.clamp(0, amount),
      dueDate: _dueDate,
      accountId: _accountId,
      isClosed: widget.debt?.isClosed ?? false,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: widget.debt?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.debt == null) {
      await store.addDebt(debt);
    } else {
      await store.updateDebt(debt);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
