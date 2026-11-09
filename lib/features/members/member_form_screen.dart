import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/member.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class MemberFormScreen extends StatefulWidget {
  const MemberFormScreen({super.key, this.member});

  final Member? member;

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  late final TextEditingController _nameController;
  late String _role;
  late int _color;

  static const _colors = [
    0xFF007AFF,
    0xFF34C759,
    0xFFFF9500,
    0xFFAF52DE,
    0xFFFF2D55,
    0xFF5856D6,
    0xFF8E8E93,
  ];

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    _nameController = TextEditingController(text: m?.name ?? '');
    _role = m?.role ?? 'adult';
    _color = m?.color ?? _colors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          widget.member == null ? AppLocalizations.of(context)!.memberFormNewTitle : AppLocalizations.of(context)!.memberFormEditTitle,
        ),
        backgroundColor: colors.bar,
        border: null,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.memberFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.member != null &&
                !(widget.member!.isChild || _isChildRestricted(context)))
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  AppLocalizations.of(context)!.memberFormDelete,
                  style: TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final ok = await showAppConfirm(
                    context,
                    title: AppLocalizations.of(context)!.memberFormDeleteQ,
                    message: AppLocalizations.of(context)!.memberFormCannotUndo,
                    destructive: true,
                    confirmLabel: AppLocalizations.of(context)!.memberFormDelete,
                  );
                  if (!ok) return;
                  await store.deleteMember(widget.member!.id);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: AppLocalizations.of(context)!.memberFormSave,
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(AppLocalizations.of(context)!.memberFormSave),
                onPressed: () => _save(context),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _nameController,
                  hint: AppLocalizations.of(context)!.memberFormNameLabel,
                  icon: CupertinoIcons.person,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.memberFormRoleLabel,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<String>(
                        values: const ['adult', 'child'],
                        selected: _role,
                        labelOf: (r) => r == 'adult' ? AppLocalizations.of(context)!.memberRoleAdult : AppLocalizations.of(context)!.memberRoleChild,
                        onChanged: (v) => setState(() => _role = v),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.memberFormColor,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final c in _colors)
                            _ColorDot(
                              color: Color(c),
                              selected: _color == c,
                              onTap: () => setState(() => _color = c),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.memberFormNameHint);
      return;
    }
    final now = DateTime.now();
    final member = Member(
      id: widget.member?.id ?? newId(),
      name: name,
      role: _role,
      color: _color,
      createdAt: widget.member?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.member == null) {
      await store.addMember(member);
    } else {
      await store.updateMember(member);
    }
    if (mounted) Navigator.of(context).pop();
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.memberFormColor,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 0),
        onPressed: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.label : colors.separator,
              width: 2,
            ),
          ),
          child: selected
              ? const Icon(
                  CupertinoIcons.checkmark,
                  size: 16,
                  color: Color(0xFFFFFFFF),
                )
              : null,
        ),
      ),
    );
  }
}

bool _isChildRestricted(BuildContext context) {
  try {
    final store = context.read<FinanceStore>();
    final active = store.members.where((m) => m.deletedAt == null).toList();
    if (active.isEmpty) return false;
    return active.every((m) => m.isChild);
  } catch (_) {
    return false;
  }
}
