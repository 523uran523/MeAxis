import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/data/models/category.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../state/finance_store.dart';
import '../../../core/utils/app_utils.dart';

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({super.key});

  /// Opens the quick entry modal over an opaque background so the previous
  /// screen is not visible and the text stays readable.
  static Future<void> show(BuildContext context) {
    Brightness brightness;
    try {
      brightness = CupertinoTheme.brightnessOf(context);
    } catch (_) {
      brightness = Theme.of(context).brightness;
    }
    final colors = AppColors(brightness);
    return showCupertinoModalPopup<void>(
      context: context,
      barrierColor: colors.background,
      barrierDismissible: true,
      builder: (modalContext) => const QuickEntrySheet(),
    );
  }

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  final _amountController = TextEditingController();
  final _amountFocusNode = FocusNode();

  TransactionType _type = TransactionType.expense;
  String? _selectedCategoryId;
  String? _selectedAccountId;

  static String? _rememberedAccountId;

  static const List<String> _lastAccountKeys = <String>[
    'quick_entry_last_account_id',
    'quick_entry_account_id',
    'last_quick_entry_account_id',
    'quickEntryLastAccountId',
    'quickEntryAccountId',
    'last_quick_entry_account',
    'transaction_last_account_id',
    'transaction_form_last_account_id',
    'last_transaction_account_id',
    'transaction_account_id',
    'transactionLastAccountId',
    'transactionFormLastAccountId',
    'last_account_id',
    'last_used_account_id',
    'lastUsedAccountId',
    'lastAccountId',
  ];

  bool _prefsLoaded = false;
  String? _prefsAccountId;

  @override
  void initState() {
    super.initState();
    _loadLastAccount();
  }

  Future<void> _loadLastAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      String? saved;
      for (final key in _lastAccountKeys) {
        final value = prefs.getString(key);
        if (value != null && value.isNotEmpty) {
          saved = value;
          break;
        }
      }
      setState(() {
        _prefsAccountId = saved;
        _prefsLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _prefsLoaded = true);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  Future<void> _save(FinanceStore store) async {
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: 'Введите сумму больше нуля');
      return;
    }

    final accounts = store.activeAccounts;
    if (_selectedAccountId == null) {
      String? saved = _prefsAccountId;
      if (saved == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          for (final key in _lastAccountKeys) {
            final value = prefs.getString(key);
            if (value != null && value.isNotEmpty) {
              saved = value;
              break;
            }
          }
        } catch (_) {}
      }
      if (saved != null && accounts.any((a) => a.id == saved)) {
        _selectedAccountId = saved;
      } else if (_rememberedAccountId != null &&
          accounts.any((a) => a.id == _rememberedAccountId)) {
        _selectedAccountId = _rememberedAccountId;
      } else if (accounts.isNotEmpty) {
        _selectedAccountId = accounts.first.id;
      }
    }
    if (_selectedAccountId == null) {
      await showAppAlert(context, title: 'Добавьте счёт');
      return;
    }

    final now = DateTime.now();

    final transaction = FinanceTransaction(
      id: newId(),
      type: _type,
      amountMinor: amount,
      accountId: _selectedAccountId!,
      categoryId: _selectedCategoryId,
      date: now,
      note: null,
      tags: const [],
      createdAt: now,
      updatedAt: now,
    );

    await store.addTransaction(transaction);

    _rememberedAccountId = _selectedAccountId;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_selectedAccountId != null) {
        for (final key in _lastAccountKeys) {
          await prefs.setString(key, _selectedAccountId!);
        }
      }
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    Brightness brightness;
    try {
      brightness = CupertinoTheme.brightnessOf(context);
    } catch (_) {
      brightness = Theme.of(context).brightness;
    }
    final colors = AppColors(brightness);
    final accounts = store.activeAccounts.isNotEmpty
        ? store.activeAccounts
        : store.accounts;

    if (_selectedAccountId == null && _prefsLoaded) {
      if (_prefsAccountId != null &&
          accounts.any((a) => a.id == _prefsAccountId)) {
        _selectedAccountId = _prefsAccountId;
      } else if (_rememberedAccountId != null &&
          accounts.any((a) => a.id == _rememberedAccountId)) {
        _selectedAccountId = _rememberedAccountId;
      } else if (accounts.isNotEmpty) {
        _selectedAccountId = accounts.first.id;
      }
    }

    final categories = store.categories.where((category) {
      if (category.isArchived) return false;
      if (_type == TransactionType.income) {
        return category.type == CategoryType.income;
      }
      return category.type == CategoryType.expense;
    }).toList();

    if (_selectedCategoryId != null &&
        !categories.any((category) => category.id == _selectedCategoryId)) {
      _selectedCategoryId = null;
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 12,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 16),
              Text(
                'Быстрый ввод',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 12),

              // Clear income/expense toggle.
              CupertinoSlidingSegmentedControl<TransactionType>(
                groupValue: _type,
                onValueChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _type = value;
                    _selectedCategoryId = null;
                  });
                },
                children: const {
                  TransactionType.income: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Text('Доход'),
                  ),
                  TransactionType.expense: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Text('Расход'),
                  ),
                },
              ),
              const SizedBox(height: 16),

              // Amount field.
              AppCard(
                padding: EdgeInsets.zero,
                child: CupertinoTextField(
                  controller: _amountController,
                  focusNode: _amountFocusNode,
                  autofocus: true,

                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  placeholder: 'Сумма',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(store),
                  prefix: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      '₽',
                      style: TextStyle(color: colors.secondaryLabel),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  style: TextStyle(color: colors.label, fontSize: 18),
                  placeholderStyle: TextStyle(color: colors.secondaryLabel),
                  decoration: const BoxDecoration(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [100, 300, 500, 1000, 3000, 5000].map((amount) {
                  return CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      _amountController.text = '$amount';
                      _amountFocusNode.requestFocus();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.cardElevated,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$amount',
                        style: TextStyle(
                          color: colors.label,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Optional account selection.
              SectionLabel('Счёт (необязательно)'),
              if (accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Сначала добавьте счёт в разделе «Финансы».',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.secondaryLabel,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: accounts.map((account) {
                    final selected = _selectedAccountId == account.id;
                    return CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          setState(() => _selectedAccountId = account.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? colors.accent : colors.cardElevated,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          account.name,
                          style: TextStyle(
                            color: selected
                                ? const Color(0xFFFFFFFF)
                                : colors.label,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),

              // Optional category selection.
              SectionLabel('Категория (необязательно)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() => _selectedCategoryId = null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedCategoryId == null
                            ? colors.accent
                            : colors.cardElevated,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Без категории',
                        style: TextStyle(
                          color: _selectedCategoryId == null
                              ? const Color(0xFFFFFFFF)
                              : colors.label,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  ...categories.map((category) {
                    final selected = _selectedCategoryId == category.id;
                    return CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          setState(() => _selectedCategoryId = category.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? colors.accent : colors.cardElevated,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          category.name,
                          style: TextStyle(
                            color: selected
                                ? const Color(0xFFFFFFFF)
                                : colors.label,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),

              const SizedBox(height: 20),

              PrimaryButton(label: 'Сохранить', onPressed: () => _save(store)),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'Отмена',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
