import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../state/finance_store.dart';
import '../../../state/finance_store_methods.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/data/models/category.dart';
import '../../../core/utils/app_utils.dart';

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({super.key});

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  late TextEditingController _amountController;
  TransactionType _type = TransactionType.expense;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaved = false;
  int _countdownSeconds = 3;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) FocusScope.of(context).requestFocus(FocusNode());
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction(BuildContext context, FinanceStore store) async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty || _selectedCategoryId == null || _selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполни сумму, категорию и счёт')),
      );
      return;
    }

    int? amount;
    try {
      amount = (double.parse(amountText) * 100).round();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Некорректная сумма')),
      );
      return;
    }

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сумма должна быть больше нуля')),
      );
      return;
    }

    final transaction = FinanceTransaction(
      id: newId(),
      type: _type,
      amountMinor: amount,
      categoryId: _selectedCategoryId!,
      accountId: _selectedAccountId!,
      date: _selectedDate,
      note: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await store.addTransaction(transaction);

    setState(() {
      _isSaved = true;
      _countdownSeconds = 3;
    });

    // Undo countdown: 3 секунды
    for (int i = 3; i > 0; i--) {
      if (!mounted || !_isSaved) return;
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          _countdownSeconds = i - 1;
        });
      }
    }

    if (mounted && _isSaved) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    
    // Автовыбор первого счёта
    if (_selectedAccountId == null && store.accounts.isNotEmpty) {
      _selectedAccountId = store.accounts.first.id;
    }
    
    // Автовыбор частой категории
    if (_selectedCategoryId == null) {
      if (_type == TransactionType.income) {
        final incomeCat = store.categories
            .where((c) => c.type == CategoryType.income && !c.isArchived)
            .firstOrNull;
        _selectedCategoryId = incomeCat?.id;
      } else {
        _selectedCategoryId = store.getFrequentCategoryId();
      }
    }

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          top: 20,
          left: 20,
          right: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Заголовок
            Text(
              'Быстрый ввод',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            DropdownButton<TransactionType>(
              value: _type,
              items: TransactionType.values.where((t) => t != TransactionType.transfer).map((t) => DropdownMenuItem(
                value: t,
                child: Text(t == TransactionType.expense ? 'Расход' : 'Доход'),
              )).toList(),
              onChanged: (v) => setState(() {
                if (v != null) {
                  _type = v;
                  _selectedCategoryId = null;
                }
              }),
            ),
            const SizedBox(height: 12),

            const SizedBox(height: 20),

            // КАСАНИЕ 1: Сумма
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Сумма операции',
                hintText: 'Например: 500.50',
                prefixText: '₽ ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),

            // КАСАНИЕ 2: Категория (предложено из истории)
            DropdownButtonFormField<String>(
              initialValue: _selectedCategoryId,
              decoration: InputDecoration(
                labelText: 'Категория',
                hint: const Text('Предложено из истории (+)'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              isExpanded: true,
              items: store.categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat.id,
                  child: Text(cat.name),
                );
              }).toList(),
              onChanged: (value) => setState(() => _selectedCategoryId = value),
            ),
            const SizedBox(height: 12),

            // КАСАНИЕ 2 (альтернатива): Счёт
            DropdownButtonFormField<String>(
              initialValue: _selectedAccountId,
              decoration: InputDecoration(
                labelText: 'Счёт',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              isExpanded: true,
              items: store.accounts.map((acc) {
                return DropdownMenuItem<String>(
                  value: acc.id,
                  child: Text('${acc.name} — ${formatMoney(acc.balanceMinor)}'),
                );
              }).toList(),
              onChanged: (value) => setState(() => _selectedAccountId = value),
            ),
            const SizedBox(height: 20),

            // КАСАНИЕ 3: Кнопки действий
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _saveTransaction(context, store),
                    icon: const Icon(Icons.check),
                    label: const Text('Сохранить'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.blue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
              ],
            ),

            // UNDO индикатор (3 секунды)
            if (_isSaved)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Сохранено. Отмена через $_countdownSeconds сек',
                          style: const TextStyle(color: Colors.green, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _countdownSeconds / 3,
                      color: Colors.green,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

