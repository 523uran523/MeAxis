import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import 'dart:io';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../transactions/transaction_form_screen.dart';
import '../../state/finance_store.dart';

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
  DateTime? _monthFilter; // null => all
  String? _tagFilter; // null => all
  TransactionType? _typeFilter; // null => all
  String? _memberFilter; // null => all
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

  void _pickAccountFilter(FinanceStore store) {
    final options = <String?>[null, ...store.activeAccounts.map((a) => a.id)];
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: options
                      .indexOf(_accountFilter)
                      .clamp(0, options.length - 1),
                ),
                onSelectedItemChanged: (i) =>
                    setState(() => _accountFilter = options[i]),
                children: [
                  const Center(child: Text('Все счета')),
                  ...store.activeAccounts.map(
                    (a) => Center(child: Text(a.name)),
                  ),
                ],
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

  void _pickCategoryFilter(FinanceStore store) {
    final cats = store.categories.where((c) => !c.isArchived).toList();
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                onSelectedItemChanged: (i) {
                  setState(
                    () => _categoryFilter = i == 0 ? null : cats[i - 1].id,
                  );
                },
                children: [
                  const Center(child: Text('Все категории')),
                  ...cats.map((c) => Center(child: Text(c.name))),
                ],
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

  void _pickMonthFilter() {
    final months = <DateTime>{};
    for (final t in context.read<FinanceStore>().transactions) {
      months.add(DateTime(t.date.year, t.date.month));
    }
    final sorted = months.toList()..sort((a, b) => b.compareTo(a));
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                onSelectedItemChanged: (i) {
                  setState(() => _monthFilter = i == 0 ? null : sorted[i - 1]);
                },
                children: [
                  const Center(child: Text('Все месяцы')),
                  ...sorted.map(
                    (m) => Center(child: Text('${m.month}.${m.year}')),
                  ),
                ],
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

  void _pickTagFilter(FinanceStore store) {
    final tags =
        store.transactions
            .map((t) => t.tags)
            .expand((tagList) => tagList)
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final options = <String?>[null, ...tags];
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: options
                      .indexOf(_tagFilter)
                      .clamp(0, options.length - 1),
                ),
                onSelectedItemChanged: (i) =>
                    setState(() => _tagFilter = options[i]),
                children: [
                  const Center(child: Text('Все теги')),
                  ...tags.map((tag) => Center(child: Text(tag))),
                ],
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

  // ignore: unused_element
  void _pickTypeFilter() {
    final options = <TransactionType?>[
      null,
      TransactionType.income,
      TransactionType.expense,
    ];
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: options
                      .indexOf(_typeFilter)
                      .clamp(0, options.length - 1),
                ),
                onSelectedItemChanged: (i) =>
                    setState(() => _typeFilter = options[i]),
                children: const [
                  Center(child: Text('Всё')),
                  Center(child: Text('Доход')),
                  Center(child: Text('Расход')),
                ],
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

  void _pickMemberFilter(FinanceStore store) {
    final members = store.members.where((m) => m.deletedAt == null).toList();
    final options = <String?>[null, ...members.map((m) => m.id)];
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: options
                      .indexOf(_memberFilter)
                      .clamp(0, options.length - 1),
                ),
                onSelectedItemChanged: (i) =>
                    setState(() => _memberFilter = options[i]),
                children: [
                  const Center(child: Text('Все члены')),
                  ...members.map((m) => Center(child: Text(m.name))),
                ],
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
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final wide = MediaQuery.of(context).size.width >= 700;

    final query = _searchController.text.trim().toLowerCase();
    final filtered = store.transactions.where((t) {
      if (_accountFilter != null && t.accountId != _accountFilter) return false;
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
      if (_tagFilter != null && !t.tags.contains(_tagFilter)) {
        return false;
      }
      if (_typeFilter != null && t.type != _typeFilter) {
        return false;
      }
      if (_memberFilter != null && t.memberId != _memberFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final note = (t.note ?? '').toLowerCase();
        final cat = (store.categoryById(t.categoryId ?? '')?.name ?? '')
            .toLowerCase();
        if (!note.contains(query) && !cat.contains(query)) return false;
      }
      return true;
    }).toList();

    if (filtered.isNotEmpty &&
        (_selectedId == null || !filtered.any((t) => t.id == _selectedId))) {
      _selectedId = filtered.first.id;
    }
    if (filtered.isEmpty) _selectedId = null;

    Future<void> openForm(FinanceTransaction? t) async {
      await Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => TransactionFormScreen(transaction: t),
          fullscreenDialog: true,
        ),
      );
    }

    Future<void> deleteTransaction(FinanceTransaction t) async {
      final ok = await showAppConfirm(
        context,
        title: 'Удалить операцию?',
        message: 'Действие нельзя отменить.',
        destructive: true,
      );
      if (!ok) return;
      await store.deleteTransaction(t.id);
      if (mounted) {
        setState(() {
          if (_selectedId == t.id) _selectedId = null;
        });
      }
    }

    Widget filtersAndSearch() {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: CupertinoSearchTextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: CupertinoSlidingSegmentedControl<int>(
              groupValue: _typeFilter == null
                  ? 0
                  : (_typeFilter == TransactionType.income ? 1 : 2),
              onValueChanged: (v) {
                if (v == null) return;
                setState(() {
                  _typeFilter = v == 0
                      ? null
                      : (v == 1
                            ? TransactionType.income
                            : TransactionType.expense);
                });
              },
              children: const {
                0: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text('Всё'),
                ),
                1: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text('Доход'),
                ),
                2: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text('Расход'),
                ),
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: colors.cardElevated,
              borderRadius: BorderRadius.circular(12),
              onPressed: () => _pickMemberFilter(store),
              child: Text(
                _memberFilter == null
                    ? 'Член семьи'
                    : (store.members
                              .where((m) => m.id == _memberFilter)
                              .map((m) => m.name)
                              .firstOrNull ??
                          'Член семьи'),
                style: TextStyle(fontSize: 12, color: colors.label),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _pickAccountFilter(store),
                    child: Text(
                      _accountFilter == null
                          ? 'Все счета'
                          : store.accountById(_accountFilter!)?.name ?? 'Счёт',
                      style: TextStyle(fontSize: 12, color: colors.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _pickCategoryFilter(store),
                    child: Text(
                      _categoryFilter == null
                          ? 'Все категории'
                          : _categoryFilter == _uncategorizedFilter
                          ? 'Без категории'
                          : (store.categoryById(_categoryFilter!)?.name ??
                                'Категория'),
                      style: TextStyle(fontSize: 12, color: colors.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _pickMonthFilter(),
                    child: Text(
                      _monthFilter == null
                          ? 'Все месяцы'
                          : '${_monthFilter!.month}.${_monthFilter!.year}',
                      style: TextStyle(fontSize: 12, color: colors.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _pickTagFilter(store),
                    child: Text(
                      _tagFilter == null ? 'Все теги' : _tagFilter!,
                      style: TextStyle(fontSize: 12, color: colors.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _typeFilter == null
                        ? 0
                        : (_typeFilter == TransactionType.income ? 1 : 2),
                    onValueChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _typeFilter = v == 0
                            ? null
                            : (v == 1
                                  ? TransactionType.income
                                  : TransactionType.expense);
                      });
                    },
                    children: const {
                      0: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Всё'),
                      ),
                      1: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Доход'),
                      ),
                      2: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Расход'),
                      ),
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _pickMemberFilter(store),
                    child: Text(
                      _memberFilter == null
                          ? 'Все члены'
                          : (store.members
                                    .where((m) => m.id == _memberFilter)
                                    .firstOrNull
                                    ?.name ??
                                'Член семьи'),
                      style: TextStyle(fontSize: 12, color: colors.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    Widget transactionTile(FinanceTransaction t) {
      final cat = store.categoryById(t.categoryId ?? '');
      final acc = store.accountById(t.accountId);
      final isExpense = t.type == TransactionType.expense;
      final isIncome = t.type == TransactionType.income;
      final color = isExpense
          ? context.colors.red
          : (isIncome ? context.colors.green : context.colors.accent);
      final isSelected = t.id == _selectedId;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Dismissible(
          key: Key(t.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: context.colors.red,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(CupertinoIcons.delete, color: Color(0xFFFFFFFF)),
          ),
          confirmDismiss: (_) async {
            return await showAppConfirm(
              context,
              title: 'Удалить операцию?',
              message: 'Действие нельзя отменить.',
              destructive: true,
            );
          },
          onDismissed: (_) => store.deleteTransaction(t.id),
          child: AppCard(
            onTap: () {
              if (wide) {
                setState(() => _selectedId = t.id);
              } else {
                openForm(t);
              }
            },
            child: Container(
              decoration: isSelected && wide
                  ? BoxDecoration(
                      color: context.colors.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    )
                  : null,
              padding: EdgeInsets.zero,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cat?.name ?? t.type.label,
                                style: TextStyle(
                                  color: colors.label,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (t.receiptPath != null)
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () {
                                  final path = t.receiptPath!;
                                  if (!File(path).existsSync()) {
                                    showAppAlert(
                                      context,
                                      title: 'Чек недоступен',
                                      message: 'Файл удалён или перемещён.',
                                    );
                                    return;
                                  }
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>
                                          _ReceiptViewerScreen(path: path),
                                    ),
                                  );
                                },
                                child: Icon(
                                  CupertinoIcons.paperclip,
                                  size: 14,
                                  color: colors.accent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${acc?.name ?? ''} · ${formatFullDate(t.date)}',
                          style: TextStyle(
                            color: colors.secondaryLabel,
                            fontSize: 12,
                          ),
                        ),
                        if (t.note != null)
                          Text(
                            t.note!,
                            style: TextStyle(
                              color: colors.tertiaryLabel,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '${isExpense ? '-' : (isIncome ? '+' : '')}${formatMoney(t.amountMinor)}',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget list() {
      return filtered.isEmpty
          ? Center(
              child: EmptyState(
                title: 'Нет операций',
                message: 'Добавьте первую операцию',
                tip: 'Запись операции занимает пару секунд.',
                actions: [
                  PrimaryButton(
                    label: 'Добавить операцию',
                    onPressed: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const TransactionFormScreen(),
                        fullscreenDialog: true,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (context, i) => transactionTile(filtered[i]),
            );
    }

    FinanceTransaction? selected = _selectedId == null
        ? null
        : store.transactions
              .where((t) => t.id == _selectedId)
              .cast<FinanceTransaction?>()
              .firstOrNull;
    // fallback if not in full store list but in filtered
    selected ??= filtered
        .where((t) => t.id == _selectedId)
        .cast<FinanceTransaction?>()
        .firstOrNull;

    Widget detail() {
      if (selected == null) {
        return const Center(child: Text('Выберите операцию'));
      }
      final t = selected;
      final cat = store.categoryById(t.categoryId ?? '');
      final acc = store.accountById(t.accountId);
      final isExpense = t.type == TransactionType.expense;
      final isIncome = t.type == TransactionType.income;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              cat?.name ?? t.type.label,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text('${acc?.name ?? ''} · ${formatFullDate(t.date)}'),
            if (t.note != null) ...[const SizedBox(height: 8), Text(t.note!)],
            const SizedBox(height: 16),
            Text(
              '${isExpense ? '-' : (isIncome ? '+' : '')}${formatMoney(t.amountMinor)}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                CupertinoButton.filled(
                  child: const Text('Редактировать'),
                  onPressed: () => openForm(t),
                ),
                const SizedBox(width: 12),
                CupertinoButton(
                  child: const Text('Удалить'),
                  onPressed: () => deleteTransaction(t),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Build normalized body for both layouts.
    final body = wide
        ? Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    filtersAndSearch(),
                    Expanded(child: list()),
                  ],
                ),
              ),
              Container(width: 0.5, color: colors.separator),
              Expanded(flex: 2, child: detail()),
            ],
          )
        : Column(
            children: [
              filtersAndSearch(),
              Expanded(child: list()),
            ],
          );

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Операции'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => openForm(null),
        ),
      ),
      child: SafeArea(child: body),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? context.colors.accent
                : context.colors.cardElevated,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFFFFFFF) : context.colors.label,
              fontSize: 13,
            ),
          ),
        ),
      ),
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
        middle: const Text('Чек'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.xmark),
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
                const SizedBox(height: 8),
                Text(
                  'Не удалось открыть чек',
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
