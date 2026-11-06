import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/member.dart';
import '../../state/finance_store.dart';
import '../members/member_detail_screen.dart';
import '../members/member_form_screen.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  bool _showArchived = false;

  Future<void> _openForm([Member? member]) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => MemberFormScreen(member: member),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    final archived = store.archivedMembers;
    final active = store.members.where((m) => m.deletedAt == null).toList();
    final visible = _showArchived ? archived : active;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Участники'),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: 'Добавить участника',
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(),
            child: const Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: active.isEmpty && archived.isEmpty
                ? Center(
                    child: EmptyState(
                      title: 'Нет участников',
                      message: 'Добавьте членов семьи, чтобы разделять расходы.',
                      tip: 'Участника можно указать в любой операции.',
                      actions: [
                        PrimaryButton(
                          label: 'Добавить участника',
                          onPressed: () => _openForm(),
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
                      if (visible.isEmpty)
                        EmptyState(
                          title: 'Архив пуст',
                          message: 'Архивных участников нет.',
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
                          title: _showArchived
                              ? 'Архив участников'
                              : 'Участники семьи',
                          margin: EdgeInsets.zero,
                          children: [
                            for (final member in visible)
                              AppListTile(
                                title: member.name,
                                subtitle: _showArchived
                                    ? 'В архиве'
                                    : (member.isChild
                                          ? 'Ребёнок'
                                          : 'Взрослый'),
                                leading: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Color(member.color),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      member.name.characters.first
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFFFFFFF),
                                      ),
                                    ),
                                  ),
                                ),
                                showChevron: false,
                                trailing: _showArchived
                                    ? CupertinoButton(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        onPressed: () async {
                                          await store.restoreMember(
                                            member.id,
                                          );
                                          if (!mounted) return;
                                          setState(() {
                                            if (store
                                                .archivedMembers
                                                .isEmpty) {
                                              _showArchived = false;
                                            }
                                          });
                                        },
                                        child: Text(
                                          'Вернуть',
                                          style: TextStyle(
                                            fontSize: AppText.footnote,
                                            fontWeight: FontWeight.w600,
                                            color: colors.accent,
                                          ),
                                        ),
                                      )
                                    : Semantics(
                                        button: true,
                                        label:
                                            'Действия с участником ${member.name}',
                                        child: CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(32, 32),
                                          onPressed: () => _showActions(
                                            store,
                                            member,
                                          ),
                                          child: Icon(
                                            CupertinoIcons.ellipsis,
                                            size: 16,
                                            color: colors.tertiaryLabel,
                                          ),
                                        ),
                                      ),
                                onTap: _showArchived
                                    ? null
                                    : () => Navigator.of(context).push(
                                        CupertinoPageRoute<void>(
                                          builder: (_) => MemberDetailScreen(
                                            memberId: member.id,
                                          ),
                                        ),
                                      ),
                              ),
                          ],
                        ),
                      if (archived.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        SecondaryButton(
                          label: _showArchived
                              ? 'Скрыть архив'
                              : 'Показать архив (${archived.length})',
                          icon: _showArchived
                              ? CupertinoIcons.chevron_up
                              : CupertinoIcons.archivebox,
                          onPressed: () => setState(
                            () => _showArchived = !_showArchived,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _showActions(FinanceStore store, Member member) async {
    final actions = <String, Future<void> Function()>{
      'Редактировать': () => _openForm(member),
      'В архив': () async {
        final ok = await showAppConfirm(
          context,
          title: 'Убрать участника в архив?',
          message: 'История операций сохранится, участника можно вернуть.',
          confirmLabel: 'В архив',
          destructive: true,
        );
        if (!ok) return;
        await store.deleteMember(member.id);
      },
    };

    final choice = await showAppActionSheet<String>(
      context,
      title: member.name,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }
}
