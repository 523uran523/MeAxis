import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../members/member_form_screen.dart';
import '../../state/finance_store.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    final archived = store.archivedMembers;
    final archivedCount = archived.length;
    final visible = _showArchived ? archived : store.members;

    final emptyActive = store.members.isEmpty && archivedCount == 0;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Участники'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const MemberFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: emptyActive
                ? Center(
                    child: EmptyState(
                      title: 'Нет участников',
                      message: 'Добавьте членов семьи',
                      tip: 'Добавьте участников семьи.',
                      actions: [
                        PrimaryButton(
                          label: 'Добавить',
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const MemberFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final m in visible)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            onTap: _showArchived
                                ? null
                                : () => Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>
                                          MemberFormScreen(member: m),
                                      fullscreenDialog: true,
                                    ),
                                  ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Color(m.color),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(m.name)),
                                if (_showArchived || m.deletedAt != null)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.separator,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Архив',
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                if (!_showArchived)
                                  Text(
                                    m.isChild ? 'Ребёнок' : 'Взрослый',
                                    style: TextStyle(
                                      color: colors.secondaryLabel,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (_showArchived)
                                  CupertinoButton(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: const Text('Восстановить'),
                                    onPressed: () async {
                                      await store.restoreMember(m.id);
                                      if (mounted) {
                                        setState(() {
                                          if (store.archivedMembers.isEmpty) {
                                            _showArchived = false;
                                          }
                                        });
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                      if (archivedCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: CupertinoButton(
                            onPressed: () =>
                                setState(() => _showArchived = !_showArchived),
                            child: Text(
                              _showArchived
                                  ? 'Скрыть архив'
                                  : 'Показать архив ($archivedCount)',
                            ),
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
