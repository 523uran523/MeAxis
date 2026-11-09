import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/task_list.dart';
import '../../state/finance_store.dart';
import '../../state/lists_store.dart';
import '../../l10n/app_localizations.dart';

/// Позиции списка: добавить, отметить, превратить отмеченное в расход.
class ListDetailScreen extends StatefulWidget {
  const ListDetailScreen({super.key, required this.listId});

  final String listId;

  @override
  State<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends State<ListDetailScreen> {
  final _newItem = TextEditingController();

  @override
  void dispose() {
    _newItem.dispose();
    super.dispose();
  }

  Future<void> _add(ListsStore store) async {
    final text = _newItem.text.trim();
    if (text.isEmpty) return;
    _newItem.clear();
    await store.addItem(widget.listId, title: text);
  }

  Future<void> _editItem(ListsStore store, TaskListItem item) async {
    final choice = await showAppActionSheet<String>(
      context,
      title: item.title,
      options: const ['Цена', 'Количество', 'Переименовать', 'Удалить'],
      labelOf: (value) {
        final l10n = AppLocalizations.of(context)!;
        if (value == 'Цена') return l10n.listDetailPrice;
        if (value == 'Количество') return l10n.listDetailQty;
        if (value == 'Переименовать') return l10n.listDetailRename;
        if (value == 'Удалить') return l10n.listDetailDelete;
        return value;
      },
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'Цена':
        final value = await showAppTextInput(
          context,
          title: AppLocalizations.of(context)!.listDetailPriceRub,
          initial: item.amountMinor == null
              ? ''
              : (item.amountMinor! / 100).toStringAsFixed(2),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        );
        if (value == null) return;
        final minor = parseMoneyToMinor(value);
        await store.updateItem(
          item.id,
          qty: item.qty,
          amountMinor: minor > 0 ? minor : null,
          categoryId: item.categoryId,
        );
      case 'Количество':
        final value = await showAppTextInput(
          context,
          title: AppLocalizations.of(context)!.listDetailQty,
          initial: item.qty ?? '',
          hint: AppLocalizations.of(context)!.listDetailUnitExample,
        );
        if (value == null) return;
        await store.updateItem(
          item.id,
          qty: value.trim().isEmpty ? null : value.trim(),
          amountMinor: item.amountMinor,
          categoryId: item.categoryId,
        );
      case 'Переименовать':
        final value = await showAppTextInput(
          context,
          title: AppLocalizations.of(context)!.listDetailNameLabel,
          initial: item.title,
        );
        if (value == null) return;
        await store.updateItem(
          item.id,
          title: value,
          qty: item.qty,
          amountMinor: item.amountMinor,
          categoryId: item.categoryId,
        );
      case 'Удалить':
        await store.deleteItem(item.id);
    }
  }

  Future<void> _convert(ListsStore store) async {
    final finance = context.read<FinanceStore>();
    final accounts = finance.activeAccounts;
    if (accounts.isEmpty) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.listDetailNoAccounts,
        message: AppLocalizations.of(context)!.listDetailNoAccountsDesc,
      );
      return;
    }
    final total = store.doneTotalMinor(widget.listId);
    if (total <= 0) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.listDetailNoAmount,
        message: AppLocalizations.of(context)!.listDetailNoAmountDesc,
      );
      return;
    }
    final account = await showAppActionSheet<Account>(
      context,
      title: AppLocalizations.of(context)!.listDetailCharge(formatMoney(total)),
      options: accounts,
      labelOf: (a) => '${a.name} · ${formatMoney(a.balanceMinor, currency: a.currency)}',
    );
    if (account == null || !mounted) return;
    final categories = finance.categoriesByType(CategoryType.expense);
    Category? category;
    if (categories.isNotEmpty) {
      category = await showAppActionSheet<Category>(
        context,
        title: AppLocalizations.of(context)!.listDetailCategory,
        options: categories,
        labelOf: (c) => c.name,
      );
      if (!mounted) return;
    }
    final spent = await store.convertDoneToTransaction(
      listId: widget.listId,
      accountId: account.id,
      categoryId: category?.id,
    );
    if (!mounted || spent <= 0) return;
    await showAppAlert(
      context,
      title: AppLocalizations.of(context)!.listDetailDone,
      message: AppLocalizations.of(context)!.listDetailExpenseCreated(
        formatMoney(spent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ListsStore>();
    final colors = context.colors;
    final list = store.listById(widget.listId);
    if (list == null) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar: CupertinoNavigationBar(
          middle: Text(AppLocalizations.of(context)!.listDetailList),
          backgroundColor: colors.bar,
        ),
        child: SafeArea(child: Center(child: Text(AppLocalizations.of(context)!.listDetailListDeleted))),
      );
    }
    final items = store.itemsOf(list.id);
    final doneTotal = store.doneTotalMinor(list.id);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(list.title),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _listActions(store, list),
          child: const Icon(CupertinoIcons.ellipsis),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppField(
                    controller: _newItem,
                    hint: AppLocalizations.of(context)!.listDetailAddItem,
                    icon: CupertinoIcons.add_circled,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _add(store),
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(child: Text(AppLocalizations.of(context)!.listDetailEmpty))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            0,
                            AppSpacing.lg,
                            AppSpacing.xxxl,
                          ),
                          children: [
                            AppSection(
                              title: AppLocalizations.of(context)!
                                  .listDetailProgress(
                                    store.doneCountOf(list.id),
                                    items.length,
                                  ),
                              margin: EdgeInsets.zero,
                              children: [
                                for (final item in items)
                                  AppListTile(
                                    title: item.title,
                                    subtitle: item.qty,
                                    info: item.amountMinor == null
                                        ? null
                                        : formatMoney(item.amountMinor!),
                                    leading: Icon(
                                      item.isDone
                                          ? CupertinoIcons.checkmark_circle_fill
                                          : CupertinoIcons.circle,
                                      color: item.isDone
                                          ? colors.accent
                                          : colors.tertiaryLabel,
                                    ),
                                    showChevron: false,
                                    onTap: () => store.toggleItem(item.id),
                                    trailing: CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(32, 32),
                                      onPressed: () => _editItem(store, item),
                                      child: Icon(
                                        CupertinoIcons.ellipsis,
                                        size: 16,
                                        color: colors.tertiaryLabel,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (doneTotal > 0) ...[
                              const SizedBox(height: AppSpacing.md),
                              PrimaryButton(
                                label: AppLocalizations.of(context)!
                                    .listDetailCreateExpense(
                                    formatMoney(doneTotal),
                                  ),
                                icon: CupertinoIcons.creditcard,
                                onPressed: () => _convert(store),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _listActions(ListsStore store, TaskList list) async {
    final l10n = AppLocalizations.of(context)!;
    final actions = <String, Future<void> Function()>{
      l10n.listDetailRename: () async {
        final value = await showAppTextInput(
          context,
          title: l10n.listDetailTitleLabel,
          initial: list.title,
        );
        if (value != null) await store.renameList(list.id, value);
      },
      if (list.archived)
        l10n.listActionUnarchive: () => store.archiveList(list.id, false)
      else
        l10n.listActionArchive: () async {
          await store.archiveList(list.id, true);
          if (mounted) Navigator.of(context).pop();
        },
      l10n.commonDelete: () async {
        final ok = await showAppConfirm(
          context,
          title: l10n.listDeleteQ,
          message: l10n.listDeleteDesc,
          confirmLabel: l10n.commonDelete,
          destructive: true,
        );
        if (!ok) return;
        await store.deleteList(list.id);
        if (mounted) Navigator.of(context).pop();
      },
    };
    final choice = await showAppActionSheet<String>(
      context,
      title: list.title,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }
}
