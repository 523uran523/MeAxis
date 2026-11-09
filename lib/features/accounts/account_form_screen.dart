import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/money_visibility.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';
import '../licensing/limit_checks.dart';
import '../../l10n/app_localizations.dart';

class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({super.key, this.account});

  final Account? account;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late AccountType _type;
  late String _currency;
  bool _archived = false;
  int _color = 0xFF007AFF;
  late int _icon;
  String? _ownerMemberId;
  MoneyVisibility _visibility = MoneyVisibility.shared;

  static const _sharedOwnerValue = '__shared__';

  static const _icons = <IconData>[
    CupertinoIcons.creditcard,
    CupertinoIcons.house_alt,
    CupertinoIcons.tag,
    CupertinoIcons.money_dollar,
    CupertinoIcons.calendar,
    CupertinoIcons.chart_pie,
    CupertinoIcons.compass,
    CupertinoIcons.ellipsis_circle,
  ];

  static const _colors = [
    0xFF007AFF,
    0xFF34C759,
    0xFFFF9500,
    0xFFAF52DE,
    0xFFFF3B30,
    0xFF8E8E93,
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _nameController = TextEditingController(text: a?.name ?? '');
    _balanceController = TextEditingController(
      text: a == null ? '' : (a.balanceMinor / 100.0).toStringAsFixed(2),
    );
    _type = a?.type ?? AccountType.cash;
    _currency =
        a?.currency ?? context.read<SettingsController>().defaultCurrency;
    _archived = a?.isArchived ?? false;
    _color = a?.color ?? 0xFF007AFF;
    _icon = a?.icon ?? 0xF30C;
    _ownerMemberId = a?.ownerMemberId;
    _visibility = a?.visibility ?? MoneyVisibility.shared;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isEdit = widget.account != null;
    final store = context.watch<FinanceStore>();
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(isEdit ? AppLocalizations.of(context)!.accountFormEditTitle : AppLocalizations.of(context)!.accountFormNewTitle),
        backgroundColor: colors.bar,
        border: null,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.goalFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.account != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  _archived ? AppLocalizations.of(context)!.accountFormRestore : AppLocalizations.of(context)!.accountFormArchive,
                  style: const TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final ok = await showAppConfirm(
                    context,
                    title: _archived
                        ? AppLocalizations.of(context)!.accountFormRestoreQ
                        : AppLocalizations.of(context)!.accountFormArchiveQ,
                    message: _archived
                        ? AppLocalizations.of(context)!.accountFormWillReturn
                        : AppLocalizations.of(context)!.accountFormWillHide,
                    destructive: !_archived,
                    confirmLabel: _archived ? AppLocalizations.of(context)!.accountFormRestore : AppLocalizations.of(context)!.accountFormArchive,
                  );
                  if (!ok) return;
                  await store.archiveAccount(widget.account!.id, !_archived);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: AppLocalizations.of(context)!.goalFormSave,
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _save,
                child: Text(AppLocalizations.of(context)!.goalFormSave),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _nameController,
                  hint: AppLocalizations.of(context)!.accountFormNameLabel,
                  icon: CupertinoIcons.creditcard,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.accountFormTypeLabel,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<AccountType>(
                        values: AccountType.values,
                        selected: _type,
                        labelOf: (t) => t == AccountType.cash
                            ? AppLocalizations.of(context)!.accountTypeCash
                            : t == AccountType.card
                            ? AppLocalizations.of(context)!.accountTypeCard
                            : t == AccountType.deposit
                            ? AppLocalizations.of(context)!.accountTypeDeposit
                            : AppLocalizations.of(context)!.accountTypeSavings,
                        onChanged: (v) => setState(() => _type = v),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.accountFormColor,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final c in _colors)
                            _PaletteDot(
                              color: Color(c),
                              selected: _color == c,
                              onTap: () => setState(() => _color = c),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.accountFormIcon,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final ic in _icons)
                            _IconChoice(
                              icon: ic,
                              selected: _icon == ic.codePoint,
                              onTap: () => setState(() => _icon = ic.codePoint),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _balanceController,
                  hint: AppLocalizations.of(context)!.accountFormBalance,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickCurrency,
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.globe,
                          size: 18,
                          color: colors.secondaryLabel,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: Text(AppLocalizations.of(context)!.accountFormCurrency)),
                        Text(
                          _currency,
                          style: TextStyle(color: colors.secondaryLabel),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          CupertinoIcons.chevron_down,
                          size: 12,
                          color: colors.tertiaryLabel,
                        ),
                      ],
                    ),
                  ),
                ),
                if (store.isFamilyMode && store.activeMembers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.accountFormWhoseLabel,
                    footer:
                        'Личный счёт не попадает в семейный котёл. «Скрытый» '
                        'не показывается в семейных отчётах.',
                    children: [
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.accountFormOwner,
                        icon: CupertinoIcons.person,
                        iconColor: colors.secondaryLabel,
                        options: <String>[
                          _sharedOwnerValue,
                          ...store.activeMembers.map((m) => m.id),
                        ],
                        selected: _ownerMemberId ?? _sharedOwnerValue,
                        labelOf: (id) => id == _sharedOwnerValue
                            ? AppLocalizations.of(context)!.accountFormShared
                            : store.activeMembers
                                      .where((m) => m.id == id)
                                      .firstOrNull
                                      ?.name ??
                                  AppLocalizations.of(context)!.accountFormMember,
                        onChanged: (id) => setState(() {
                          _ownerMemberId = id == _sharedOwnerValue ? null : id;
                          _visibility = _ownerMemberId == null
                              ? MoneyVisibility.shared
                              : MoneyVisibility.personal;
                        }),
                      ),
                      if (_ownerMemberId != null)
                        AppPickerTile<MoneyVisibility>(
                          title: AppLocalizations.of(context)!.accountFormVisibility,
                          icon: CupertinoIcons.eye,
                          iconColor: colors.secondaryLabel,
                          options: const [
                            MoneyVisibility.personal,
                            MoneyVisibility.hidden,
                          ],
                          selected: _visibility,
                          labelOf: (value) => value.label,
                          onChanged: (value) =>
                              setState(() => _visibility = value),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickCurrency() async {
    const currencies = ['RUB', 'USD', 'EUR'];
    final result = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.accountFormCurrency,
      options: currencies,
      selected: _currency,
      labelOf: (c) => c,
    );
    if (result != null) setState(() => _currency = result);
  }

  Future<void> _save() async {
    final store = context.read<FinanceStore>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.accountFormNameHint);
      return;
    }
    if (widget.account == null && !await Limits.account(context)) return;
    if (!mounted) return;
    final balance = parseMoneyToMinor(_balanceController.text);
    final now = DateTime.now();
    if (widget.account == null) {
      final acc = Account(
        id: newId(),
        name: name,
        type: _type,
        currency: _currency,
        color: _color,
        icon: _icon,
        balanceMinor: balance,
        ownerMemberId: _ownerMemberId,
        visibility: _visibility,
        createdAt: now,
        updatedAt: now,
      );
      await store.addAccount(acc);
    } else {
      final updated = widget.account!.copyWith(
        name: name,
        type: _type,
        currency: _currency,
        color: _color,
        icon: _icon,
        balanceMinor: balance,
        ownerMemberId: _ownerMemberId,
        visibility: _visibility,
        updatedAt: now,
      );
      await store.updateAccount(updated);
    }
    if (mounted) Navigator.of(context).pop();
  }
}

class _PaletteDot extends StatelessWidget {
  const _PaletteDot({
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
      label: AppLocalizations.of(context)!.accountFormColor,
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

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.accountFormIcon,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 0),
        onPressed: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: selected ? colors.tint(colors.accent, 0.12) : colors.card,
            borderRadius: BorderRadius.circular(AppRadius.control - 2),
            border: Border.all(
              color: selected ? colors.accent : colors.separator,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: selected ? colors.accent : colors.label,
          ),
        ),
      ),
    );
  }
}
