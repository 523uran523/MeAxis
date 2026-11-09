import '../../l10n/app_localizations.dart';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';
import 'transaction_form_screen.dart';

/// Non-nullable wrapper around an optional identifier so that [AppDropdown]
/// can keep the "all values" entry as its first option.
class _IdOption {
   _IdOption(this.id, this.label);

  final String? id;
  final String label;

  @override
  bool operator ==(Object other) => other is _IdOption && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum _TypeFilter { all, income, expense, transfer }

extension on _TypeFilter {
  String label(BuildContext context) => switch (this) {
    _TypeFilter.all => AppLocalizations.of(context)!.commonEverything,
    _TypeFilter.income => AppLocalizations.of(context)!.financeIncome,
    _TypeFilter.expense => AppLocalizations.of(context)!.dashboardExpenseLabel,
    _TypeFilter.transfer => AppLocalizations.of(context)!.financeTransfer,
  };

  TransactionType? get type => switch (this) {
    _TypeFilter.all => null,
    _TypeFilter.income => TransactionType.income,
    _TypeFilter.expense => TransactionType.expense,
    _TypeFilter.transfer => TransactionType.transfer,
  };
}

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.initialCategoryFilter});

  final String? initialCategoryFilter;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  static const String _uncategorizedFilter = 'uncategorized';

  final TextEditingController _searchController = TextEditingController();
  String? _accountFilter;
  String? _categoryFilter;
  DateTime? _monthFilter;
  String? _tagFilter;
  _TypeFilter _typeFilter = _TypeFilter.all;
  String? _memberFilter;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCategoryFilter;
    if (initial != null && initial.isNotEmpty) _categoryFilter = initial;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _accountFilter != null ||
      _categoryFilter != null ||
      _monthFilter != null ||
      _tagFilter != null ||
      _memberFilter != null ||
      _typeFilter != _TypeFilter.all;

  void _resetFilters() {
    setState(() {
      _accountFilter = null;
      _categoryFilter = null;
      _monthFilter = null;
      _tagFilter = null;
      _memberFilter = null;
      _typeFilter = _TypeFilter.all;
    });
  }

  Future<void> _openForm(FinanceTransaction? transaction) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TransactionFormScreen(transaction: transaction),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _delete(
    FinanceStore store,
    FinanceTransaction transaction,
  ) async {
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.transactionsDeleteOp,
      message: AppLocalizations.of(context)!.historyActionCannotUndo,
      destructive: true,
    );
    if (!ok) return;
    await store.deleteTransaction(transaction.id);
    if (!mounted) return;
    setState(() {
      if (_selectedId == transaction.id) _selectedId = null;
    });
  }

  void _openReceipt(String path) {
    if (!File(path).existsSync()) {
      showAppAlert(
        context,
        title: AppLocalizations.of(context)!.receiptUnavailable,
        message: AppLocalizations.of(context)!.receiptFileMoved,
      );
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute<void>(builder: (_) => _ReceiptViewerScreen(path: path)),
    );
  }

  List<FinanceTransaction> _applyFilters(
    FinanceStore store, {
    DateTime? cutoff,
  }) {
    final query = _searchController.text.trim().toLowerCase();
    final type = _typeFilter.type;

    return store.transactions.where((t) {
      if (cutoff != null && t.date.isBefore(cutoff)) return false;
      if (_accountFilter != null && t.accountId != _accountFilter) {
        return false;
      }
      if (_categoryFilter == _uncategorizedFilter) {
        if (t.categoryId != null && t.categoryId != _uncategorizedFilter) {
          return false;
        }
      } else if (_categoryFilter != null && t.categoryId != _categoryFilter) {
        return false;
      }
      if (_monthFilter != null &&
          (t.date.year != _monthFilter!.year ||
              t.date.month != _monthFilter!.month)) {
        return false;
      }
      if (_tagFilter != null && !t.tags.contains(_tagFilter)) return false;
      if (type != null && t.type != type) return false;
      if (_memberFilter != null && t.memberId != _memberFilter) return false;
      if (query.isNotEmpty) {
        final note = (t.note ?? '').toLowerCase();
        final category = (store.categoryById(t.categoryId ?? '')?.name ?? '')
            .toLowerCase();
        if (!note.contains(query) && !category.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final wide = MediaQuery.of(context).size.width >= 700;
    final cutoff = Limits.historyCutoff(context);
    final filtered = _applyFilters(store, cutoff: cutoff);

    if (filtered.isEmpty) {
      _selectedId = null;
    } else if (_selectedId == null ||
        !filtered.any((t) => t.id == _selectedId)) {
      _selectedId = filtered.first.id;
    }

    final selected = _selectedId == null
        ? null
        : filtered.where((t) => t.id == _selectedId).firstOrNull;

    final list = _TransactionsList(
      transactions: filtered,
      store: store,
      selectedId: wide ? _selectedId : null,
      onTap: (transaction) {
        if (wide) {
          setState(() => _selectedId = transaction.id);
        } else {
          _openForm(transaction);
        }
      },
      onDelete: (transaction) => _delete(store, transaction),
      onOpenReceipt: _openReceipt,
      onAdd: () => _openForm(null),
    );

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.fhOperations),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.addTransactionButton,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(null),
            child:  Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _FilterPanel(
              controller: _searchController,
              onSearchChanged: (_) => setState(() {}),
              type: _typeFilter,
              onTypeChanged: (value) => setState(() => _typeFilter = value),
              accountOptions: [
                 _IdOption(null, AppLocalizations.of(context)!.allAccountsTx),
                for (final account in store.activeAccounts)
                  _IdOption(account.id, account.name),
              ],
              accountSelected: _IdOption(_accountFilter, ''),
              onAccountChanged: (option) =>
                  setState(() => _accountFilter = option.id),
              categoryOptions: [
                 _IdOption(null, AppLocalizations.of(context)!.allCategoriesTx),
                 _IdOption(_uncategorizedFilter, AppLocalizations.of(context)!.withoutCategory),
                for (final category in store.categories.where(
                  (c) => !c.isArchived,
                ))
                  _IdOption(category.id, category.name),
              ],
              categorySelected: _IdOption(_categoryFilter, ''),
              onCategoryChanged: (option) =>
                  setState(() => _categoryFilter = option.id),
              monthOptions: _monthOptions(store),
              monthSelected: _monthFilter == null
                  ?  _IdOption(null, AppLocalizations.of(context)!.commonAllMonths)
                  : _IdOption(_monthKey(_monthFilter!), ''),
              onMonthChanged: (option) => setState(() {
                _monthFilter = option.id == null
                    ? null
                    : _parseMonthKey(option.id!);
              }),
              tagOptions: _tagOptions(store),
              tagSelected: _IdOption(_tagFilter, ''),
              onTagChanged: (option) => setState(() => _tagFilter = option.id),
              memberOptions: [
                 _IdOption(null, AppLocalizations.of(context)!.allMembersTx),
                for (final member in store.activeMembers)
                  _IdOption(member.id, member.name),
              ],
              memberSelected: _IdOption(_memberFilter, ''),
              onMemberChanged: (option) =>
                  setState(() => _memberFilter = option.id),
              hasFilters: _hasFilters,
              onReset: _resetFilters,
            ),
            Expanded(
              child: wide
                  ? Row(
                      children: [
                        Expanded(flex: 3, child: list),
                        Container(width: 0.5, color: colors.separator),
                        Expanded(
                          flex: 2,
                          child: _DetailsPane(
                            transaction: selected,
                            store: store,
                            onEdit: _openForm,
                            onDelete: (transaction) =>
                                _delete(store, transaction),
                            onOpenReceipt: _openReceipt,
                          ),
                        ),
                      ],
                    )
                  : list,
            ),
          ],
        ),
      ),
    );
  }

  List<_IdOption> _monthOptions(FinanceStore store) {
    final months = <String>{};
    for (final transaction in store.transactions) {
      months.add(_monthKey(transaction.date));
    }
    final sorted = months.toList()..sort((a, b) => b.compareTo(a));
    return [
       _IdOption(null, AppLocalizations.of(context)!.commonAllMonths),
      for (final key in sorted) _IdOption(key, _monthLabel(key)),
    ];
  }

  List<_IdOption> _tagOptions(FinanceStore store) {
    final tags =
        store.transactions
            .expand((t) => t.tags)
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return [
       _IdOption(null, AppLocalizations.of(context)!.allTagsTx),
      for (final tag in tags) _IdOption(tag, tag),
    ];
  }

  static String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  static DateTime _parseMonthKey(String key) {
    final parts = key.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  static String _monthLabel(String key) {
    final date = _parseMonthKey(key);
    final month = formatMonthShort(date.month);
    return '${month[0].toUpperCase()}${month.substring(1)} ${date.year}';
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.controller,
    required this.onSearchChanged,
    required this.type,
    required this.onTypeChanged,
    required this.accountOptions,
    required this.accountSelected,
    required this.onAccountChanged,
    required this.categoryOptions,
    required this.categorySelected,
    required this.onCategoryChanged,
    required this.monthOptions,
    required this.monthSelected,
    required this.onMonthChanged,
    required this.tagOptions,
    required this.tagSelected,
    required this.onTagChanged,
    required this.memberOptions,
    required this.memberSelected,
    required this.onMemberChanged,
    required this.hasFilters,
    required this.onReset,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final _TypeFilter type;
  final ValueChanged<_TypeFilter> onTypeChanged;
  final List<_IdOption> accountOptions;
  final _IdOption accountSelected;
  final ValueChanged<_IdOption> onAccountChanged;
  final List<_IdOption> categoryOptions;
  final _IdOption categorySelected;
  final ValueChanged<_IdOption> onCategoryChanged;
  final List<_IdOption> monthOptions;
  final _IdOption monthSelected;
  final ValueChanged<_IdOption> onMonthChanged;
  final List<_IdOption> tagOptions;
  final _IdOption tagSelected;
  final ValueChanged<_IdOption> onTagChanged;
  final List<_IdOption> memberOptions;
  final _IdOption memberSelected;
  final ValueChanged<_IdOption> onMemberChanged;
  final bool hasFilters;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding:  EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: CupertinoSearchTextField(
            controller: controller,
            onChanged: onSearchChanged,
            placeholder: AppLocalizations.of(context)!.transactionsFilterDesc,
          ),
        ),
        AppSegmented<_TypeFilter>(
          values: _TypeFilter.values,
          selected: type,
          labelOf: (value) => value.label(context),
          onChanged: onTypeChanged,
        ),
         SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding:  EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              _dropdown(
                label: AppLocalizations.of(context)!.labelAccount,
                icon: CupertinoIcons.creditcard,
                options: accountOptions,
                selected: accountSelected,
                onChanged: onAccountChanged,
              ),
              _dropdown(
                label: AppLocalizations.of(context)!.labelCategory,
                icon: CupertinoIcons.tag,
                options: categoryOptions,
                selected: categorySelected,
                onChanged: onCategoryChanged,
              ),
              _dropdown(
                label: AppLocalizations.of(context)!.labelMonth,
                icon: CupertinoIcons.calendar,
                options: monthOptions,
                selected: monthSelected,
                onChanged: onMonthChanged,
              ),
              _dropdown(
                label: AppLocalizations.of(context)!.commonTag,
                icon: CupertinoIcons.number,
                options: tagOptions,
                selected: tagSelected,
                onChanged: onTagChanged,
              ),
              _dropdown(
                label: AppLocalizations.of(context)!.navMembers,
                icon: CupertinoIcons.person,
                options: memberOptions,
                selected: memberSelected,
                onChanged: onMemberChanged,
              ),
              if (hasFilters)
                AppChip(
                  label: AppLocalizations.of(context)!.commonReset,
                  icon: CupertinoIcons.xmark,
                  color: context.colors.red,
                  onTap: onReset,
                ),
            ],
          ),
        ),
         SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required IconData icon,
    required List<_IdOption> options,
    required _IdOption selected,
    required ValueChanged<_IdOption> onChanged,
  }) {
    return Padding(
      padding:  EdgeInsets.only(right: AppSpacing.sm),
      child: AppDropdown<_IdOption>(
        label: label,
        icon: icon,
        options: options,
        selected: selected,
        labelOf: (value) => value.label,
        onChanged: onChanged,
        expanded: false,
        compact: true,
      ),
    );
  }
}

class _TransactionsList extends StatelessWidget {
  const _TransactionsList({
    required this.transactions,
    required this.store,
    required this.selectedId,
    required this.onTap,
    required this.onDelete,
    required this.onOpenReceipt,
    required this.onAdd,
  });

  final List<FinanceTransaction> transactions;
  final FinanceStore store;
  final String? selectedId;
  final ValueChanged<FinanceTransaction> onTap;
  final ValueChanged<FinanceTransaction> onDelete;
  final ValueChanged<String> onOpenReceipt;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return Center(
        child: EmptyState(
          title: AppLocalizations.of(context)!.transactionsEmpty,
          message: AppLocalizations.of(context)!.transactionsEmptyDesc,
          tip: AppLocalizations.of(context)!.transactionsRecordingFast,
          actions: [PrimaryButton(label: AppLocalizations.of(context)!.addTransactionButton, onPressed: onAdd)],
        ),
      );
    }

    final rows = <Widget>[];
    String? currentDay;
    for (final transaction in transactions) {
      final day = dayKey(transaction.date);
      if (day != currentDay) {
        currentDay = day;
        rows.add(
          _DayHeader(date: transaction.date, transactions: transactions),
        );
      }
      rows.add(
        _TransactionRow(
          transaction: transaction,
          store: store,
          selected: transaction.id == selectedId,
          onTap: () => onTap(transaction),
          onDelete: () => onDelete(transaction),
          onOpenReceipt: onOpenReceipt,
        ),
      );
    }

    return ListView(
      padding:  EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: rows,
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.transactions});

  final DateTime date;
  final List<FinanceTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final key = dayKey(date);
    final total = transactions
        .where((t) => dayKey(t.date) == key)
        .fold<int>(0, (sum, t) {
          return switch (t.type) {
            TransactionType.income => sum + t.amountMinor,
            TransactionType.expense => sum - t.amountMinor,
            TransactionType.transfer => sum,
          };
        });

    return Padding(
      padding:  EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              formatFullDate(date),
              style: TextStyle(
                fontSize: AppText.caption,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: context.colors.secondaryLabel,
              ),
            ),
          ),
          Text(
            '${total > 0 ? '+' : ''}${formatMoney(total)}',
            style: TextStyle(
              fontSize: AppText.caption,
              fontWeight: FontWeight.w600,
              color: total > 0
                  ? context.colors.green
                  : (total < 0 ? context.colors.red : context.colors.tertiaryLabel),
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.store,
    required this.selected,
    required this.onTap,
    required this.onDelete,
    required this.onOpenReceipt,
  });

  final FinanceTransaction transaction;
  final FinanceStore store;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final ValueChanged<String> onOpenReceipt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = store.categoryById(transaction.categoryId ?? '');
    final account = store.accountById(transaction.accountId);
    final member = store.activeMembers
        .where((m) => m.id == transaction.memberId)
        .firstOrNull;

    final isIncome = transaction.type == TransactionType.income;
    final isTransfer = transaction.type == TransactionType.transfer;
    final tint = isTransfer
        ? colors.accent
        : (isIncome ? colors.green : colors.red);
    final icon = isTransfer
        ? CupertinoIcons.arrow_left_right
        : (isIncome
              ? CupertinoIcons.arrow_down_left
              : CupertinoIcons.arrow_up_right);

    final title = category?.name ?? transaction.type.label;
    final subtitleParts = <String>[
      if (account != null) account.name,
      if (member != null) member.name,
      if (transaction.tags.isNotEmpty) transaction.tags.map((t) => '#$t').join(' '),
    ];

    final amount = formatMoney(transaction.amountMinor);
    final amountText = isTransfer ? amount : '${isIncome ? '+' : '-'}$amount';

    return Padding(
      padding:  EdgeInsets.only(bottom: AppSpacing.sm),
      child: Dismissible(
        key: Key(transaction.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding:  EdgeInsets.only(right: AppSpacing.xl),
          decoration: BoxDecoration(
            color: colors.red,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child:  Icon(CupertinoIcons.delete, color: Color(0xFFFFFFFF)),
        ),
        confirmDismiss: (_) => showAppConfirm(
          context,
          title: AppLocalizations.of(context)!.transactionsDeleteOp,
          message: AppLocalizations.of(context)!.historyActionCannotUndo,
          destructive: true,
        ),
        onDismissed: (_) => onDelete(),
        child: AppCard(
          onTap: onTap,
          padding: EdgeInsets.zero,
          border: selected
              ? Border.all(color: colors.accent.withValues(alpha: 0.5))
              : null,
          child: Container(
            padding:  EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: selected
                ? BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  )
                : null,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.tint(tint, 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: Icon(icon, size: 16, color: tint),
                ),
                 SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppText.body,
                                fontWeight: FontWeight.w500,
                                color: colors.label,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                          if (transaction.receiptPath != null) ...[
                             SizedBox(width: AppSpacing.xs),
                            Semantics(
                              button: true,
                              label: 'Открыть чек',
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize:  Size(24, 24),
                                onPressed: () =>
                                    onOpenReceipt(transaction.receiptPath!),
                                child: Icon(
                                  CupertinoIcons.paperclip,
                                  size: 14,
                                  color: colors.accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (subtitleParts.isNotEmpty) ...[
                         SizedBox(height: 1),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                      if (transaction.note?.trim().isNotEmpty == true) ...[
                         SizedBox(height: 1),
                        Text(
                          transaction.note!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: colors.tertiaryLabel,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                 SizedBox(width: AppSpacing.sm),
                Text(
                  amountText,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w600,
                    color: tint,
                    letterSpacing: -0.2,
                    fontFeatures:  [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsPane extends StatelessWidget {
  const _DetailsPane({
    required this.transaction,
    required this.store,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenReceipt,
  });

  final FinanceTransaction? transaction;
  final FinanceStore store;
  final ValueChanged<FinanceTransaction> onEdit;
  final ValueChanged<FinanceTransaction> onDelete;
  final ValueChanged<String> onOpenReceipt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = transaction;
    if (current == null) {
      return Center(
        child: Padding(
          padding:  EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            AppLocalizations.of(context)!.transactionsSelectOne,
            style: TextStyle(color: colors.secondaryLabel),
          ),
        ),
      );
    }

    final category = store.categoryById(current.categoryId ?? '');
    final account = store.accountById(current.accountId);
    final target = current.toAccountId == null
        ? null
        : store.accountById(current.toAccountId!);
    final member = store.activeMembers
        .where((m) => m.id == current.memberId)
        .firstOrNull;
    final isIncome = current.type == TransactionType.income;
    final isTransfer = current.type == TransactionType.transfer;
    final tint = isTransfer
        ? colors.accent
        : (isIncome ? colors.green : colors.red);

    return SingleChildScrollView(
      padding:  EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            category?.name ?? current.type.label,
            style: TextStyle(
              fontSize: AppText.title,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: colors.label,
            ),
          ),
           SizedBox(height: AppSpacing.xs),
          Text(
            '${isIncome ? '+' : (isTransfer ? '' : '-')}${formatMoney(current.amountMinor)}',
            style: TextStyle(
              fontSize: AppText.largeTitle,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: tint,
              fontFeatures:  [FontFeature.tabularFigures()],
            ),
          ),
           SizedBox(height: AppSpacing.xl),
          AppCard(
            padding:  EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                _DetailRow(
                  label: AppLocalizations.of(context)!.labelDate,
                  value: formatFullDate(current.date),
                ),
                 SizedBox(height: AppSpacing.sm),
                _DetailRow(label: AppLocalizations.of(context)!.commonType, value: current.type.label),
                 SizedBox(height: AppSpacing.sm),
                _DetailRow(
                  label: isTransfer ? AppLocalizations.of(context)!.commonFromAccount : AppLocalizations.of(context)!.labelAccount,
                  value: account?.name ?? '—',
                ),
                if (target != null) ...[
                   SizedBox(height: AppSpacing.sm),
                  _DetailRow(label: AppLocalizations.of(context)!.commonToAccount, value: target.name),
                ],
                if (member != null) ...[
                   SizedBox(height: AppSpacing.sm),
                  _DetailRow(label: AppLocalizations.of(context)!.navMembers, value: member.name),
                ],
                if (current.tags.isNotEmpty) ...[
                   SizedBox(height: AppSpacing.sm),
                  _DetailRow(
                    label: AppLocalizations.of(context)!.commonTags,
                    value: current.tags.map((t) => '#$t').join(', '),
                  ),
                ],
                if (current.note?.trim().isNotEmpty == true) ...[
                   SizedBox(height: AppSpacing.sm),
                  _DetailRow(label: AppLocalizations.of(context)!.commonNote, value: current.note!),
                ],
              ],
            ),
          ),
          if (current.receiptPath != null) ...[
             SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () => onOpenReceipt(current.receiptPath!),
              padding:  EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(CupertinoIcons.paperclip, size: 16, color: colors.accent),
                   SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Открыть чек',
                      style: TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w500,
                        color: colors.accent,
                      ),
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 14,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
            ),
          ],
           SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: AppLocalizations.of(context)!.commonEdit,
            icon: CupertinoIcons.pencil,
            onPressed: () => onEdit(current),
          ),
           SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: AppLocalizations.of(context)!.commonDeleteCap,
            icon: CupertinoIcons.delete,
            destructive: true,
            onPressed: () => onDelete(current),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: TextStyle(fontSize: AppText.subhead, color: colors.secondaryLabel),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: AppText.subhead,
              fontWeight: FontWeight.w500,
              color: colors.label,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptViewerScreen extends StatelessWidget {
  const _ReceiptViewerScreen({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.commonReceipt),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).pop(),
          child:  Icon(CupertinoIcons.xmark),
        ),
      ),
      child: ColoredBox(
        color: colors.background,
        child: Center(
          child: Image.file(
            File(path),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  color: colors.secondaryLabel,
                ),
                 SizedBox(height: AppSpacing.sm),
                Text(
                  AppLocalizations.of(context)!.receiptOpenFailed,
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
