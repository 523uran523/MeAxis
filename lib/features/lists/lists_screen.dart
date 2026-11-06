import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/task_list.dart';
import '../../state/lists_store.dart';
import '../licensing/limit_checks.dart';
import 'list_detail_screen.dart';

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
      labelOf: (kind) => '${kind.label} — ${kind.description}',
    );
    if (kind == null || !mounted) return;
    final title = await showAppTextInput(
      context,
      title: 'Название списка',
      initial: kind.label,
      confirmLabel: 'Создать',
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
        middle: const Text('Списки'),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: 'Создать список',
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
                      title: 'Списков пока нет',
                      message:
                          'Продукты, сборы в поездку, «хочу купить» — всё в одном месте.',
                      tip: 'Отмеченные покупки можно превратить в одну операцию.',
                      actions: [
                        PrimaryButton(
                          label: 'Создать список',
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
                          title: 'Архив пуст',
                          message: 'Архивных списков нет.',
                          actions: [
                            PrimaryButton(
                              label: 'К активным',
                              onPressed: () =>
                                  setState(() => _showArchived = false),
                            ),
                          ],
                        )
                      else
                        AppSection(
                          title: _showArchived ? 'Архив' : 'Мои списки',
                          margin: EdgeInsets.zero,
                          children: [
                            for (final list in lists)
                              AppListTile(
                                icon: _iconOf(list.kind),
                                title: list.title,
                                subtitle: _subtitle(store, list),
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
                              ? 'Скрыть архив'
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

  String _subtitle(ListsStore store, TaskList list) {
    final total = store.itemsOf(list.id).length;
    if (total == 0) return '${list.kind.label} · пусто';
    return '${list.kind.label} · ${store.doneCountOf(list.id)} из $total';
  }

  IconData _iconOf(ListKind kind) => switch (kind) {
    ListKind.shopping => CupertinoIcons.cart,
    ListKind.packing => CupertinoIcons.bag,
    ListKind.checklist => CupertinoIcons.checkmark_square,
    ListKind.wishlist => CupertinoIcons.gift,
  };
}
