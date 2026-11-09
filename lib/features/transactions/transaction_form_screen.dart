import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.transaction});

  final FinanceTransaction? transaction;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _tagsController;
  late final FocusNode _amountFocusNode;
  late final FocusNode _noteFocusNode;
  late TransactionType _type;
  late DateTime _date;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String? _memberId;
  String? _receiptPath;

  static const List<String> _lastAccountKeys = <String>[
    'transaction_last_account_id',
    'transaction_form_last_account_id',
    'last_transaction_account_id',
    'transaction_account_id',
    'transactionLastAccountId',
    'transactionFormLastAccountId',
    'last_transaction_account',
    'quick_entry_last_account_id',
    'quick_entry_account_id',
    'last_quick_entry_account_id',
    'quickEntryLastAccountId',
    'quickEntryAccountId',
    'last_account_id',
    'last_used_account_id',
    'lastUsedAccountId',
    'lastAccountId',
  ];

  static const List<String> _lastCategoryKeys = <String>[
    'transaction_last_category_id',
    'transaction_form_last_category_id',
    'last_transaction_category_id',
    'transaction_category_id',
    'transactionLastCategoryId',
    'transactionFormLastCategoryId',
    'last_transaction_category',
    'last_category_id',
    'last_used_category_id',
    'lastUsedCategoryId',
    'lastCategoryId',
  ];

  bool _prefsLoaded = false;
  String? _prefsAccountId;
  String? _prefsCategoryId;

  @override
  void initState() {
    super.initState();
    _amountFocusNode = FocusNode();
    _noteFocusNode = FocusNode();
    final t = widget.transaction;
    _amountController = TextEditingController(
      text: t == null ? '' : (t.amountMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: t?.note ?? '');
    _tagsController = TextEditingController(
      text: t == null ? '' : t.tags.join(', '),
    );
    _type = t?.type ?? TransactionType.expense;
    _date = t?.date ?? DateTime.now();
    _accountId = t?.accountId;
    _toAccountId = t?.toAccountId;
    _categoryId = t?.categoryId;
    _memberId = t?.memberId;
    _receiptPath = t?.receiptPath;

    if (t == null) {
      _loadLastPrefs();
    } else {
      _prefsLoaded = true;
    }
  }

  Future<void> _loadLastPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      String? account;
      for (final key in _lastAccountKeys) {
        final value = prefs.getString(key);
        if (value != null && value.isNotEmpty) {
          account = value;
          break;
        }
      }
      String? category;
      for (final key in _lastCategoryKeys) {
        final value = prefs.getString(key);
        if (value != null && value.isNotEmpty) {
          category = value;
          break;
        }
      }
      setState(() {
        _prefsAccountId = account;
        _prefsCategoryId = category;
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
    _noteController.dispose();
    _tagsController.dispose();
    _amountFocusNode.dispose();
    _noteFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    final isNew = widget.transaction == null;
    if (isNew) {
      if (_accountId != null &&
          !store.activeAccounts.any((a) => a.id == _accountId)) {
        _accountId = null;
      }
      if (_accountId == null) {
        if (_prefsAccountId != null &&
            store.activeAccounts.any((a) => a.id == _prefsAccountId)) {
          _accountId = _prefsAccountId;
        } else if (_prefsLoaded && store.activeAccounts.isNotEmpty) {
          _accountId = store.activeAccounts.first.id;
        }
      }
    } else if (_accountId == null && store.activeAccounts.isNotEmpty) {
      _accountId = store.activeAccounts.first.id;
    }
    if (_toAccountId == null && store.activeAccounts.length > 1) {
      _toAccountId = store.activeAccounts
          .firstWhere(
            (a) => a.id != _accountId,
            orElse: () => store.activeAccounts.first,
          )
          .id;
    }

    final cats = store.categories.where((c) {
      if (c.isArchived) return false;
      if (_type == TransactionType.income) return c.type == CategoryType.income;
      if (_type == TransactionType.expense) {
        return c.type == CategoryType.expense;
      }
      return false;
    }).toList();

    if (isNew) {
      if (_categoryId != null && !cats.any((c) => c.id == _categoryId)) {
        _categoryId = null;
      }
      if (_categoryId == null) {
        if (_prefsCategoryId != null &&
            cats.any((c) => c.id == _prefsCategoryId)) {
          _categoryId = _prefsCategoryId;
        } else if (_prefsLoaded && cats.isNotEmpty) {
          _categoryId = cats.first.id;
        }
      }
    } else if (_categoryId == null && cats.isNotEmpty) {
      _categoryId = cats.first.id;
    }

    final isTransfer = _type == TransactionType.transfer;
    final accounts = store.activeAccounts;
    final members = store.activeMembers;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          widget.transaction == null ? AppLocalizations.of(context)!.tfNewTitle : AppLocalizations.of(context)!.tfEditTitle,
        ),
        backgroundColor: colors.bar,
        border: null,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Text(AppLocalizations.of(context)!.tfCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.tfSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _save(store),
            child: Text(
              AppLocalizations.of(context)!.tfSave,
              style: TextStyle(
                fontSize: AppText.headline,
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: AppSegmented<TransactionType>(
                    values: const [
                      TransactionType.expense,
                      TransactionType.income,
                      TransactionType.transfer,
                    ],
                    selected: _type,
                    labelOf: (value) => value.label,
                    padding: EdgeInsets.zero,
                    onChanged: (value) => setState(() => _type = value),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _amountCard(colors),
                if (_templates(store).isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _templateRow(store),
                ],
                if (store.transactions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  AppListTile(
                    title: AppLocalizations.of(context)!.tfRepeatLast,
                    icon: CupertinoIcons.arrow_counterclockwise,
                    dense: true,
                    onTap: () => _repeatLast(store),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppSection(
                  title: isTransfer ? AppLocalizations.of(context)!.tfFromAccount : AppLocalizations.of(context)!.tfAccount,
                  children: [
                    for (final account in accounts)
                      AppListTile(
                        title: account.name,
                        subtitle: account.type.label,
                        leading: _accountDot(account, colors),
                        showChevron: false,
                        trailing: _accountId == account.id
                            ? Icon(
                                CupertinoIcons.checkmark,
                                size: 17,
                                color: colors.accent,
                              )
                            : null,
                        onTap: () => _selectAccount(store, account.id),
                      ),
                  ],
                ),
                if (isTransfer)
                  AppSection(
                    title: AppLocalizations.of(context)!.tfWhere,
                    children: [
                      for (final account in accounts)
                        AppListTile(
                          title: account.name,
                          subtitle: account.type.label,
                          leading: _accountDot(account, colors),
                          showChevron: false,
                          trailing: _toAccountId == account.id
                              ? Icon(
                                  CupertinoIcons.checkmark,
                                  size: 17,
                                  color: colors.accent,
                                )
                              : null,
                          onTap: () =>
                              setState(() => _toAccountId = account.id),
                        ),
                    ],
                  ),
                if (!isTransfer)
                  AppSection(
                    title: AppLocalizations.of(context)!.tfCategory,
                    compact: true,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 0,
                          children: [
                            for (final category in cats)
                              AppChip(
                                label: category.name,
                                color: Color(category.color),
                                selected: _categoryId == category.id,
                                onTap: () =>
                                    setState(() => _categoryId = category.id),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (!isTransfer && members.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.tfMember,
                    compact: true,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 0,
                          children: [
                            for (final member in members)
                              AppChip(
                                label: member.name,
                                color: Color(member.color),
                                selected: _memberId == member.id,
                                onTap: () =>
                                    setState(() => _memberId = member.id),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                AppSection(
                  title: AppLocalizations.of(context)!.tfDetails,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.tfDate,
                      icon: CupertinoIcons.calendar,
                      trailing: Text(
                        formatFullDate(_date),
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _pickDate,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppField(
                        controller: _noteController,
                        focusNode: _noteFocusNode,
                        label: AppLocalizations.of(context)!.tfNote,
                        icon: CupertinoIcons.text_alignleft,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppField(
                        controller: _tagsController,
                        label: AppLocalizations.of(context)!.tfTagsHint,
                        icon: CupertinoIcons.tag,
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.tfReceipt,
                  children: [
                    AppListTile(
                      title: _receiptPath == null
                          ? AppLocalizations.of(context)!.tfAttachPhoto
                          : AppLocalizations.of(context)!.tfPhotoAttached,
                      subtitle: _receiptPath == null
                          ? AppLocalizations.of(context)!.tfReceiptHint
                          : AppLocalizations.of(context)!.tfTapToReplace,
                      icon: CupertinoIcons.photo,
                      showChevron: false,
                      trailing: _receiptPath == null
                          ? null
                          : Semantics(
                              label: AppLocalizations.of(context)!.tfDeleteReceipt,
                              button: true,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 44),
                                onPressed: _removeReceipt,
                                child: Icon(
                                  CupertinoIcons.trash,
                                  size: 17,
                                  color: colors.red,
                                ),
                              ),
                            ),
                      onTap: _pickReceipt,
                    ),
                    if (_receiptPath != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                          child: Image.file(
                            File(_receiptPath!),
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Text(
                                AppLocalizations.of(context)!.tfPhotoUnavailable,
                                style: TextStyle(
                                  fontSize: AppText.footnote,
                                  color: colors.tertiaryLabel,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SecondaryButton(
                  label: AppLocalizations.of(context)!.tfSplitReceipt,
                  icon: CupertinoIcons.square_split_1x2,
                  onPressed: () => _splitReceipt(store),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountDot(Account account, AppColors colors) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: colors.tint(Color(account.color), 0.14),
        borderRadius: BorderRadius.circular(AppRadius.chip - 1),
      ),
      child: Icon(
        CupertinoIcons.creditcard,
        size: 15,
        color: Color(account.color),
      ),
    );
  }

  Widget _amountCard(AppColors colors) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _type.label.toUpperCase(),
            style: TextStyle(
              fontSize: AppText.caption,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.75,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                  autofocus: widget.transaction == null,
                  placeholder: '0',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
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
        ],
      ),
    );
  }

  Widget _templateRow(FinanceStore store) {
    final templates = _templates(store);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: templates.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final template = templates[index];
          return AppChip(
            label: template.label,
            icon: CupertinoIcons.time,
            onTap: () => _applyTemplate(store, template),
          );
        },
      ),
    );
  }

  List<_TxTemplate> _templates(FinanceStore store) {
    if (_type == TransactionType.transfer) return const <_TxTemplate>[];
    final result = <_TxTemplate>[];
    for (final tx in store.recentTransactionTemplates(type: _type, limit: 4)) {
      final category = store.categoryById(tx.categoryId!);
      if (category == null) continue;
      final note = tx.note?.trim();
      final label = (note != null && note.isNotEmpty)
          ? note
          : category.name.trim();
      if (label.isEmpty) continue;
      result.add(_TxTemplate(label: label, transaction: tx));
    }
    return result;
  }

  void _selectAccount(FinanceStore store, String id) {
    setState(() {
      _accountId = id;
      if (_categoryId == null) {
        final last = store.transactions
            .where((t) => t.accountId == id && t.categoryId != null)
            .firstOrNull;
        _categoryId = last?.categoryId;
      }
    });
  }

  void _repeatLast(FinanceStore store) {
    if (store.transactions.isEmpty) return;
    final last = store.transactions.first;
    setState(() {
      _type = last.type;
      _amountController.text = (last.amountMinor / 100.0).toStringAsFixed(2);
      _accountId = last.accountId;
      _categoryId = last.categoryId;
      _memberId = last.memberId;
      _noteController.text = last.note ?? '';
      _date = DateTime.now();
    });
  }

  void _applyTemplate(FinanceStore store, _TxTemplate template) {
    final tx = template.transaction;
    setState(() {
      if (tx != null) {
        _type = tx.type;
        _accountId = tx.accountId;
        if (tx.categoryId != null && tx.categoryId!.isNotEmpty) {
          _categoryId = tx.categoryId;
        }
        if (_amountController.text.trim().isEmpty && tx.amountMinor > 0) {
          _amountController.text = (tx.amountMinor / 100.0).toStringAsFixed(2);
        }
        _noteController.text = template.label;
      } else {
        _noteController.text = template.label;
      }
    });
    _amountFocusNode.requestFocus();
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _date,
      title: AppLocalizations.of(context)!.tfOpDate,
      maximumDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  void _removeReceipt() {
    if (_receiptPath != null) {
      try {
        File(_receiptPath!).deleteSync();
      } catch (_) {}
    }
    setState(() => _receiptPath = null);
  }

  Future<void> _splitReceipt(FinanceStore store) async {
    final cats = store.categories
        .where(
          (c) =>
              !c.isArchived &&
              (c.type ==
                  (_type == TransactionType.income
                      ? CategoryType.income
                      : CategoryType.expense)),
        )
        .toList();
    if (cats.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.tfNoCategories);
      return;
    }
    final rows = <_SplitRow>[_SplitRow(category: cats.first.id)];
    final result =
        await showCupertinoModalPopup<
          List<({String categoryId, int amountMinor})>
        >(
          context: context,
          barrierColor: context.colors.background,
          builder: (sheetContext) {
            return StatefulBuilder(
              builder: (context, setSheetState) {
                final colors = context.colors;
                return Container(
                  height: MediaQuery.of(context).size.height * 0.72,
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.sheet),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: SheetHandle()),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppLocalizations.of(context)!.tfReceiptSplit,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                  color: colors.label,
                                ),
                              ),
                            ),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                final out =
                                    <({String categoryId, int amountMinor})>[];
                                for (final row in rows) {
                                  final amount = parseMoneyToMinor(
                                    row.amount.text,
                                  );
                                  if (amount > 0) {
                                    out.add((
                                      categoryId: row.category,
                                      amountMinor: amount,
                                    ));
                                  }
                                }
                                Navigator.of(sheetContext).pop(out);
                              },
                              child: Text(
                                AppLocalizations.of(context)!.tfDone,
                                style: TextStyle(
                                  fontSize: AppText.headline,
                                  fontWeight: FontWeight.w600,
                                  color: colors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.lg,
                            ),
                            children: [
                              for (final row in rows)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: AppField(
                                          controller: row.amount,
                                          hint: AppLocalizations.of(context)!.tfAmount,
                                          prefixText: '₽',
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      AppChip(
                                        label: cats
                                            .firstWhere(
                                              (c) => c.id == row.category,
                                            )
                                            .name,
                                        color: Color(
                                          cats
                                              .firstWhere(
                                                (c) => c.id == row.category,
                                              )
                                              .color,
                                        ),
                                        onTap: () async {
                                          final picked =
                                              await showAppActionSheet<String>(
                                                context,
                                                title: AppLocalizations.of(context)!.tfCategory,
                                                options: [
                                                  for (final c in cats) c.id,
                                                ],
                                                selected: row.category,
                                                labelOf: (id) => cats
                                                    .firstWhere(
                                                      (c) => c.id == id,
                                                    )
                                                    .name,
                                              );
                                          if (picked != null) {
                                            setSheetState(
                                              () => row.category = picked,
                                            );
                                          }
                                        },
                                      ),
                                      Semantics(
                                        label: AppLocalizations.of(context)!.tfDeleteRow,
                                        button: true,
                                        child: CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(40, 44),
                                          onPressed: () => setSheetState(
                                            () => rows.remove(row),
                                          ),
                                          child: Icon(
                                            CupertinoIcons.minus_circle,
                                            size: 19,
                                            color: colors.red,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.xs),
                              SecondaryButton(
                                label: AppLocalizations.of(context)!.tfAddRow,
                                icon: CupertinoIcons.add,
                                onPressed: () => setSheetState(
                                  () => rows.add(
                                    _SplitRow(category: cats.first.id),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );

    if (result == null || result.isEmpty) return;
    if (_accountId == null) {
      if (!mounted) return;
      await showAppAlert(context, title: AppLocalizations.of(context)!.tfSelectAccount);
      return;
    }
    final now = DateTime.now();
    for (final line in result) {
      final tx = FinanceTransaction(
        id: newId(),
        type: _type,
        amountMinor: line.amountMinor,
        accountId: _accountId!,
        categoryId: line.categoryId,
        date: _date,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        tags: const ['split'],
        createdAt: now,
        updatedAt: now,
      );
      await store.addTransaction(tx);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    try {
      final baseDir = await getApplicationDocumentsDirectory();
      final receiptDir = Directory(p.join(baseDir.path, 'receipts'));
      if (!receiptDir.existsSync()) receiptDir.createSync(recursive: true);
      final ext = p.extension(picked.path);
      final newPath = p.join(receiptDir.path, '${newId()}$ext');
      await File(picked.path).copy(newPath);
      if (_receiptPath != null) {
        try {
          File(_receiptPath!).deleteSync();
        } catch (_) {}
      }
      setState(() => _receiptPath = newPath);
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: AppLocalizations.of(context)!.tfError, message: e.toString());
      }
    }
  }

  Future<void> _save(FinanceStore store) async {
    FocusScope.of(context).unfocus();
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.tfEnterAmount);
      return;
    }
    if (_accountId == null) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.tfSelectAccount);
      return;
    }
    if (_type == TransactionType.transfer && _toAccountId == _accountId) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.tfSameAccountError,
      );
      return;
    }
    if (_type != TransactionType.transfer && _categoryId == null) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.tfSelectCategory);
      return;
    }
    final now = DateTime.now();
    final tags = _tagsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final tx = FinanceTransaction(
      id: widget.transaction?.id ?? newId(),
      type: _type,
      amountMinor: amount,
      accountId: _accountId!,
      toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      memberId: _memberId,
      date: _date,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      receiptPath: _receiptPath,
      tags: tags.isEmpty ? (widget.transaction?.tags ?? const []) : tags,
      createdAt: widget.transaction?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.transaction == null) {
      await store.addTransaction(tx);
    } else {
      await store.updateTransaction(tx);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_accountId != null) {
        for (final key in _lastAccountKeys) {
          await prefs.setString(key, _accountId!);
        }
      }
      if (_categoryId != null) {
        for (final key in _lastCategoryKeys) {
          await prefs.setString(key, _categoryId!);
        }
      }
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }
}

class _SplitRow {
  _SplitRow({required this.category}) : amount = TextEditingController();
  final TextEditingController amount;
  String category;
}

class _TxTemplate {
  const _TxTemplate({required this.label, this.transaction});
  final String label;
  final FinanceTransaction? transaction;
}
