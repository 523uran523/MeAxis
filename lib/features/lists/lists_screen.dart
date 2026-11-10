import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/task_list.dart';
import '../../state/lists_store.dart';
import '../licensing/limit_checks.dart';
import 'list_detail_screen.dart';
import '../../l10n/app_localizations.dart';

/// Все списки: продукты, сборы, чек-листы, «хочу купить».
class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key});

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  bool _showArchived = false;

  Future<void> _create(ListsStore store) async {
    if (!await Limits.list(context)) return;
    if (!mounted) return;
    final kind = await showAppActionSheet<ListKind>(
      context,
      title: 'Новый список',
      options: ListKind.values,
      labelOf: (kind) => '${kind.label(context)} — ${kind.description(context)}',
    );
    if (kind == null || !mounted) return;
    final title = await showAppTextInput(
      context,
      title: AppLocalizations.of(context)!.listsNameLabel,
      initial: kind.label(context),
      confirmLabel: AppLocalizations.of(context)!.listsCreateBtn,
    );
    if (title == null || title.trim().isEmpty) return;
    final list = await store.createList(title: title, kind: kind);
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ListDetailScreen(listId: list.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ListsStore>();
    final colors = context.colors;
    final lists = _showArchived ? store.archivedLists : store.lists;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.listsTitle),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.listsCreateList,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _create(store),
            child: const Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: store.lists.isEmpty && store.archivedLists.isEmpty
                ? Center(
                    child: EmptyState(
                      title: AppLocalizations.of(context)!.listsEmpty,
                      message:
                          AppLocalizations.of(context)!.listsEmptyDesc,
                      tip: AppLocalizations.of(context)!.listsEmptyAction,
                      actions: [
                        PrimaryButton(
                          label: AppLocalizations.of(context)!.listsCreateList,
                          onPressed: () => _create(store),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xxxl,
                    ),
                    children: [
                      if (lists.isEmpty)
                        EmptyState(
                          title: AppLocalizations.of(context)!.listsArchiveEmpty,
                          message: AppLocalizations.of(context)!.listsArchiveEmptyDesc,
                          actions: [
                            PrimaryButton(
                              label: AppLocalizations.of(context)!.listsToActive,
                              onPressed: () =>
                                  setState(() => _showArchived = false),
                            ),
                          ],
                        )
                      else
                        AppSection(
                          title: _showArchived ? AppLocalizations.of(context)!.listsArchive : AppLocalizations.of(context)!.listsMyLists,
                          margin: EdgeInsets.zero,
                          children: [
                            for (final list in lists)
                              AppListTile(
                                icon: _iconOf(list.kind),
                                title: list.title,
                                subtitle: _subtitle(context, store, list),
                                onTap: () => Navigator.of(context).push(
                                  CupertinoPageRoute<void>(
                                    builder: (_) =>
                                        ListDetailScreen(listId: list.id),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      if (store.archivedLists.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        SecondaryButton(
                          label: _showArchived
                              ? AppLocalizations.of(context)!.listsHideArchive
                              : 'Показать архив (${store.archivedLists.length})',
                          icon: _showArchived
                              ? CupertinoIcons.chevron_up
                              : CupertinoIcons.archivebox,
                          onPressed: () =>
                              setState(() => _showArchived = !_showArchived),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  String _subtitle(BuildContext context, ListsStore store, TaskList list) {
    final total = store.itemsOf(list.id).length;
    final kindLabel = list.kind.label(context);
    if (total == 0) return '$kindLabel · пусто';
    return '$kindLabel · ${store.doneCountOf(list.id)} из $total';
  }

  IconData _iconOf(ListKind kind) => switch (kind) {
    ListKind.shopping => CupertinoIcons.cart,
    ListKind.packing => CupertinoIcons.bag,
    ListKind.checklist => CupertinoIcons.checkmark_square,
    ListKind.wishlist => CupertinoIcons.gift,
  };
}
