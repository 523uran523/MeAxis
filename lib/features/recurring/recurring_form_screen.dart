import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/category.dart';
import '../../data/models/recurring_payment.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';

class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({super.key, this.payment});

  final RecurringPayment? payment;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  late PaymentFrequency _frequency;
  late DateTime _nextDue;
  String? _accountId;
  String? _categoryId;
  late bool _autoPost;
  late bool _remind;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final p = widget.payment;
    _titleController = TextEditingController(text: p?.title ?? '');
    _amountController = TextEditingController(
      text: p == null ? '' : (p.amountMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: p?.note ?? '');
    _type = p?.type ?? TransactionType.expense;
    _frequency = p?.frequency ?? PaymentFrequency.monthly;
    _nextDue = p?.nextDueDate ?? DateTime.now();
    _accountId = p?.accountId;
    _categoryId = p?.categoryId;
    _autoPost = p?.autoPost ?? (_type == TransactionType.income);
    _remind = p?.remind ?? true;
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (_accountId == null && store.activeAccounts.isNotEmpty) {
      _accountId = store.activeAccounts.first.id;
    }

    final cats = store.categories.where((c) {
      if (c.isArchived) return false;
      if (_type == TransactionType.income) return c.type == CategoryType.income;
      return c.type == CategoryType.expense;
    }).toList();
    if (_categoryId == null && cats.isNotEmpty) _categoryId = cats.first.id;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Регулярные платежи'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Сохранить'),
          onPressed: () => _save(store),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: CupertinoTextField(
                controller: _titleController,
                placeholder: 'Название (ЗП, Ипотека, ...)',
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
              child: CupertinoSlidingSegmentedControl<TransactionType>(
                groupValue: _type,
                onValueChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _type = v;
                      _autoPost = v == TransactionType.income;
                    });
                  }
                },
                children: const {
                  TransactionType.income: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Доход'),
                  ),
                  TransactionType.expense: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Расход'),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            SectionLabel('Частота'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PaymentFrequency.values.map((f) {
                final sel = _frequency == f;
                return CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() => _frequency = f),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? context.colors.accent
                          : context.colors.cardElevated,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      f.label,
                      style: TextStyle(
                        color: sel
                            ? const Color(0xFFFFFFFF)
                            : context.colors.label,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            SectionLabel('Счёт'),
            _chipRow(
              store.activeAccounts,
              _accountId,
              (a) => a.name,
              (id) => setState(() => _accountId = id),
            ),
            const SizedBox(height: 12),
            SectionLabel('Категория'),
            _chipRow(
              cats,
              _categoryId,
              (c) => c.name,
              (id) => setState(() => _categoryId = id),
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
                      'Дата следующего списания: ${formatFullDate(_nextDue)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Автозачисление'),
                  CupertinoSwitch(
                    value: _autoPost,
                    onChanged: (v) => setState(() => _autoPost = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Напоминание'),
                  CupertinoSwitch(
                    value: _remind,
                    onChanged: (v) => setState(() => _remind = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Оплата включена'),
                  CupertinoSwitch(
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CupertinoTextField(
                controller: _noteController,
                placeholder: 'Заметка',
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipRow<T>(
    List<T> items,
    String? selectedId,
    String Function(T) labelOf,
    void Function(String) onSelect,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final id = (item as dynamic).id as String;
        final selected = selectedId == id;
        return CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => onSelect(id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? context.colors.accent
                  : context.colors.cardElevated,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              labelOf(item),
              style: TextStyle(
                color: selected
                    ? const Color(0xFFFFFFFF)
                    : context.colors.label,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _pickDate() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _nextDue,
          onDateTimeChanged: (d) => setState(() => _nextDue = d),
        ),
      ),
    );
  }

  Future<void> _save(FinanceStore store) async {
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
    if (_accountId == null) {
      await showAppAlert(context, title: 'Выберите счёт');
      return;
    }
    final now = DateTime.now();
    if (widget.payment == null && !await Limits.recurring(context)) return;
    if (!mounted) return;
    final payment = RecurringPayment(
      id: widget.payment?.id ?? newId(),
      title: title,
      amountMinor: amount,
      accountId: _accountId!,
      categoryId: _categoryId,
      type: _type,
      frequency: _frequency,
      nextDueDate: _nextDue,
      autoPost: _autoPost,
      remind: _remind,
      isActive: _isActive,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: widget.payment?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.payment == null) {
      await store.addRecurring(payment);
    } else {
      await store.updateRecurring(payment);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
