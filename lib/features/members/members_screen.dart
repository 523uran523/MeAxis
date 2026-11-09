import '../../l10n/app_localizations.dart';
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
        middle:  Text(AppLocalizations.of(context)!.navMembers),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.membersAddMember,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(),
            child:  Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:  BoxConstraints(maxWidth: 700),
            child: active.isEmpty && archived.isEmpty
                ? Center(
                    child: EmptyState(
                      title: AppLocalizations.of(context)!.membersNone,
                      message: AppLocalizations.of(context)!.membersNoneDesc,
                      tip: AppLocalizations.of(context)!.membersScopeHint,
                      actions: [
                        PrimaryButton(
                          label: AppLocalizations.of(context)!.membersAddMember,
                          onPressed: () => _openForm(),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding:  EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xxxl,
                    ),
                    children: [
                      if (visible.isEmpty)
                        EmptyState(
                          title: AppLocalizations.of(context)!.membersArchiveEmpty,
                          message: AppLocalizations.of(context)!.membersNoArchived,
                          actions: [
                            PrimaryButton(
                              label: AppLocalizations.of(context)!.membersBackToActive,
                              onPressed: () =>
                                  setState(() => _showArchived = false),
                            ),
                          ],
                        )
                      else
                        AppSection(
                          title: _showArchived
                              ? AppLocalizations.of(context)!.membersArchiveTitle
                              : AppLocalizations.of(context)!.membersFamilyBlock,
                          margin: EdgeInsets.zero,
                          children: [
                            for (final member in visible)
                              AppListTile(
                                title: member.name,
                                subtitle: _showArchived
                                    ? AppLocalizations.of(context)!.membersInArchive
                                    : (member.isChild
                                          ? AppLocalizations.of(context)!.onboardingChildLabel
                                          : AppLocalizations.of(context)!.onboardingAdultLabel),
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
                                      style:  TextStyle(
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
                                        padding:  EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                        ),
                                        minimumSize:  Size(0, 32),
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
                                          AppLocalizations.of(context)!.commonRestore,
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
                                          minimumSize:  Size(32, 32),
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
                         SizedBox(height: AppSpacing.md),
                        SecondaryButton(
                          label: _showArchived
                              ? AppLocalizations.of(context)!.commonHideArchive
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
      AppLocalizations.of(context)!.commonEdit: () => _openForm(member),
      AppLocalizations.of(context)!.commonArchive: () async {
        final ok = await showAppConfirm(
          context,
          title: AppLocalizations.of(context)!.membersWarnArchive,
          message: AppLocalizations.of(context)!.membersWarnBody,
          confirmLabel: AppLocalizations.of(context)!.commonArchive,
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
