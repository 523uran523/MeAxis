import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/transaction.dart';
import '../transactions/transaction_form_screen.dart';
import '../../state/finance_store.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _accountFilter;
  String? _categoryFilter;
  DateTime? _monthFilter; // null => all
  String? _selectedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final wide = MediaQuery.of(context).size.width >= 700;

    final query = _searchController.text.trim().toLowerCase();
    final filtered = store.transactions.where((t) {
      if (_accountFilter != null && t.accountId != _accountFilter) return false;
      if (_categoryFilter != null && t.categoryId != _categoryFilter) return false;
      if (_monthFilter != null &&
          (t.date.year != _monthFilter!.year ||
              t.date.month != _monthFilter!.month)) return false;
      if (query.isNotEmpty) {
        final note = (t.note ?? '').toLowerCase();
        final cat = (store.categoryById(t.categoryId ?? '')?.name ?? '').toLowerCase();
        if (!note.contains(query) && !cat.contains(query)) return false;
      }
      return true;
    }).toList();

    if (filtered.isNotEmpty &&
        (_selectedId == null ||
            !filtered.any((t) => t.id == _selectedId))) {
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
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(
                    'Все счета',
                    _accountFilter == null,
                    () => setState(() => _accountFilter = null)),
                for (final a in store.activeAccounts)
                  _filterChip(
                      a.name,
                      _accountFilter == a.id,
                      () => setState(() => _accountFilter = a.id)),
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
                      color: context.colors.accent.withOpacity(0.08),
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
                              Icon(
                                CupertinoIcons.paperclip,
                                size: 14,
                                color: colors.secondaryLabel,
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
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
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
          ? const Center(child: Text('Нет операций'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (context, i) => transactionTile(filtered[i]),
            );
    }

    FinanceTransaction? selected =
        _selectedId == null ? null : store.transactions.where((t) => t.id == _selectedId).cast<FinanceTransaction?>().firstOrNull;
    // fallback if not in full store list but in filtered
    selected ??= filtered.where((t) => t.id == _selectedId).cast<FinanceTransaction?>().firstOrNull;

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
            if (t.note != null) ...[
              const SizedBox(height: 8),
              Text(t.note!),
            ],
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
