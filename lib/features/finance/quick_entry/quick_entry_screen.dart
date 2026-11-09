import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meaxis/data/models/transaction.dart';
import 'package:meaxis/data/models/category.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../state/finance_store.dart';
import '../../../state/settings_controller.dart';
import '../../../core/utils/app_utils.dart';
import '../../../l10n/app_localizations.dart';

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
  String? _pendingUndoId;
  Timer? _undoTimer;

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

  String _recentPairLabel(FinanceStore s, ({String? categoryId, String accountId}) pair) {
    final cat = (pair.categoryId != null) ? (s.categoryById(pair.categoryId!)!.name) : 'Без кат.';
    final acc = s.accountById(pair.accountId)!.name;
    return '$cat · $acc';
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    _amountController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  Future<void> _save(FinanceStore store) async {
    final raw = _amountController.text.trimLeft();
    final digits = raw.startsWith('-') || raw.startsWith('+') || raw.startsWith('=')
        ? raw.substring(1)
        : raw;
    final amount = parseMoneyToMinor(digits);
    if (amount <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.quickEntryAmountError);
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
      await showAppAlert(context, title: AppLocalizations.of(context)!.quickEntryAddAccount);
      return;
    }

    final now = DateTime.now();

    final transaction = FinanceTransaction(
      id: newId(),
      type: _type,
      amountMinor: amount,
      accountId: _selectedAccountId!,
      categoryId: _selectedCategoryId,
      // «Кто потратил»: без этого в семейном режиме все операции «ничейные»
      // и разбивка по участникам не работает.
      memberId: context.read<SettingsController>().activeMemberId,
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
    _pendingUndoId = transaction.id;
    _undoTimer?.cancel();
    _undoTimer = Timer(const Duration(seconds: 5), () {
      if (_pendingUndoId == transaction.id) {
        _pendingUndoId = null;
        if (mounted) Navigator.of(context).pop();
      }
    });
    if (mounted) setState(() {});
  }

  Future<void> _undoSave(FinanceStore store) async {
    final id = _pendingUndoId;
    if (id == null) return;
    _pendingUndoId = null;
    _undoTimer?.cancel();
    await store.deleteTransaction(id);
    if (mounted) Navigator.of(context).pop();
  }

  void _onAmountChanged(String text) {
    final t = text.trimLeft();
    final first = t.isEmpty ? '' : t.substring(0, 1);
    final next = switch (first) {
      '-' => TransactionType.expense,
      '+' => TransactionType.income,
      '=' => TransactionType.transfer,
      _ => _type,
    };
    if (next != _type) {
      setState(() {
        _type = next;
        _selectedCategoryId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final accounts = store.activeAccounts.isNotEmpty
        ? store.activeAccounts
        : store.accounts;

    if (_selectedAccountId == null && _prefsLoaded) {
      // Smart defaults: top recent (category, account) pairs for the current type.
      if (_selectedCategoryId == null && _type == TransactionType.expense) {
        for (final pair in store.recentCategoryAccountPairs) {
          if (pair.categoryId == null) continue;
          if (!accounts.any((a) => a.id == pair.accountId)) continue;
          Category? match;
          for (final c in store.categories) {
            if (c.id != pair.categoryId) continue;
            match = c;
            break;
          }
          if (match == null ||
              match.isArchived ||
              match.type != CategoryType.expense) {
            continue;
          }
          _selectedAccountId = pair.accountId;
          _selectedCategoryId = pair.categoryId;
          break;
        }
      }
      if (_selectedAccountId == null &&
          _selectedCategoryId == null) {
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
    }

    // Determine essential category IDs from plan items (mandatory + categoryLimit)
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final essentialCategoryIds = <String>{};
    for (final item in store.planItems) {
      if (item.monthKey != monthKey) continue;
      if (item.kind == 'mandatory' || item.kind == 'categoryLimit') {
        if (item.categoryId != null) {
          essentialCategoryIds.add(item.categoryId!);
        }
      }
    }
    final isSurvival = store.isSurvivalMode;

    final categories = store.categories.where((category) {
      if (category.isArchived) return false;
      if (_type == TransactionType.income) {
        return category.type == CategoryType.income;
      }
      // In survival mode, only show essential categories (linked to mandatory/categoryLimit plan items)
      // plus "Без категории" for uncategorized expenses.
      if (isSurvival && _type == TransactionType.expense) {
        return essentialCategoryIds.contains(category.id);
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
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
            top: AppSpacing.sm,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: AppSpacing.lg),
              if (isSurvival) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.tint(colors.red, 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(color: colors.tint(colors.red, 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.exclamationmark_octagon_fill,
                        size: 16,
                        color: colors.red,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Режим экономии: показаны только обязательные категории',
                          style: TextStyle(
                            fontSize: AppText.footnote,
                            color: colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SectionLabel(AppLocalizations.of(context)!.quickEntryRecentPairs, padding: const EdgeInsets.fromLTRB(4, 0, 4, 8)),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 0,
                children: [
                  for (final pair in store.recentCategoryAccountPairs.take(3))
                    if (!isSurvival || pair.categoryId == null || essentialCategoryIds.contains(pair.categoryId))
                      AppChip(
                        label: _recentPairLabel(store, pair),
                        onTap: () => setState(() {
                          _selectedCategoryId = pair.categoryId;
                          _selectedAccountId = pair.accountId;
                        }),
                      ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.quickEntryTitle,
                      style: TextStyle(
                        fontSize: AppText.title,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: colors.label,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(context).pop(),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 24,
                      color: colors.tertiaryLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppSegmented<TransactionType>(
                values: const [
                  TransactionType.expense,
                  TransactionType.income,
                ],
                selected: _type,
                labelOf: (value) => value.label,
                padding: EdgeInsets.zero,
                onChanged: (value) => setState(() {
                  _type = value;
                  _selectedCategoryId = null;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Text(
                      '₽',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: colors.tertiaryLabel,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: CupertinoTextField(
                        controller: _amountController,
                        focusNode: _amountFocusNode,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                        placeholder: '0',
                        onChanged: _onAmountChanged,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _save(store),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: colors.label,
                        ),
                        placeholderStyle: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: colors.tertiaryLabel,
                        ),
                        padding: EdgeInsets.zero,
                        decoration: const BoxDecoration(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final amount in const [100, 300, 500, 1000, 3000, 5000])
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: AppChip(
                          label: '$amount',
                          onTap: () {
                            _amountController.text = '$amount';
                            _amountFocusNode.requestFocus();
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionLabel(AppLocalizations.of(context)!.quickEntryAccountLabel, padding: const EdgeInsets.fromLTRB(4, 0, 4, 8)),
              if (accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    AppLocalizations.of(context)!.quickEntryNoAccountDesc,
                    style: TextStyle(
                      fontSize: AppText.subhead,
                      color: colors.secondaryLabel,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 0,
                  children: [
                    for (final account in accounts)
                      AppChip(
                        label: account.name,
                        selected: _selectedAccountId == account.id,
                        onTap: () =>
                            setState(() => _selectedAccountId = account.id),
                      ),
                  ],
                ),
              const SizedBox(height: AppSpacing.lg),
              SectionLabel(
                AppLocalizations.of(context)!.quickEntryCategoryLabel,
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 0,
                children: [
                  AppChip(
                    label: AppLocalizations.of(context)!.quickEntryNoCategory,
                    selected: _selectedCategoryId == null,
                    onTap: () => setState(() => _selectedCategoryId = null),
                  ),
                  for (final category in categories)
                    AppChip(
                      label: category.name,
                      color: Color(category.color),
                      selected: _selectedCategoryId == category.id,
                      onTap: () =>
                          setState(() => _selectedCategoryId = category.id),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (_pendingUndoId != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle,
                        size: 17,
                        color: colors.green,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)!.quickEntrySavedUndo,
                          style: TextStyle(
                            fontSize: AppText.footnote,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      SecondaryButton(
                        label: AppLocalizations.of(context)!.quickEntryUndo,
                        icon: CupertinoIcons.arrow_uturn_left,
                        onPressed: () => _undoSave(store),
                      ),
                    ],
                  ),
                ),
              PrimaryButton(
                label: _pendingUndoId != null ? AppLocalizations.of(context)!.quickEntryNext : AppLocalizations.of(context)!.quickEntrySave,
                icon: CupertinoIcons.checkmark,
                onPressed: () => _save(store),
              ),
              const SizedBox(height: AppSpacing.sm),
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
