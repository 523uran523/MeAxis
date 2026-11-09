import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/debt.dart';
import '../../data/models/money_visibility.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';
import '../licensing/limit_checks.dart';
import '../../l10n/app_localizations.dart';

class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({super.key, this.debt});

  final Debt? debt;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _counterpartyController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _type;
  late DateTime? _dueDate;
  String? _accountId;
  String? _counterpartyMemberId;
  String? _ownerMemberId;

  @override
  void initState() {
    super.initState();
    final d = widget.debt;
    _titleController = TextEditingController(text: d?.title ?? '');
    _counterpartyController = TextEditingController(
      text: d?.counterparty ?? '',
    );
    _amountController = TextEditingController(
      text: d == null ? '' : (d.remainingMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: d?.note ?? '');
    _type = d?.type ?? 'iOwe';
    _dueDate = d?.dueDate;
    _accountId = d?.accountId;
    _counterpartyMemberId = d?.counterpartyMemberId;
    _ownerMemberId =
        d?.ownerMemberId ?? context.read<SettingsController>().activeMemberId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _counterpartyController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.debt == null ? AppLocalizations.of(context)!.debtFormNewTitle : AppLocalizations.of(context)!.debtFormEditTitle),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.debtFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.debtFormSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Text(AppLocalizations.of(context)!.debtFormSave),
            onPressed: () => _save(context),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.debtFormNameLabel,
                  icon: CupertinoIcons.arrow_left_right,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _counterpartyController,
                  hint: AppLocalizations.of(context)!.debtFormCounterparty,
                  icon: CupertinoIcons.person_2,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.debtFormDirection,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<String>(
                        values: const ['iOwe', 'owedToMe'],
                        selected: _type,
                        labelOf: (t) => t == 'iOwe' ? AppLocalizations.of(context)!.debtIOwe : AppLocalizations.of(context)!.debtOwedToMe,
                        onChanged: (v) => setState(() => _type = v),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                if (store.isFamilyMode && store.activeMembers.length > 1) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.debtBetweenMembers,
                    footer:
                        'Долг внутри семьи попадёт в сводку «Кто кому должен» '
                        'и закрывается одним расчётом.',
                    children: [
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.debtWhoOwes,
                        icon: CupertinoIcons.person,
                        iconColor: colors.secondaryLabel,
                        options: store.activeMembers.map((m) => m.id).toList(),
                        selected: _ownerMemberId ?? store.activeMembers.first.id,
                        labelOf: (id) => _memberName(store, id),
                        onChanged: (id) => setState(() => _ownerMemberId = id),
                      ),
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.debtToWhom,
                        icon: CupertinoIcons.person_2,
                        iconColor: colors.secondaryLabel,
                        options: <String>[
                          _noMember,
                          ...store.activeMembers
                              .where((m) => m.id != _ownerMemberId)
                              .map((m) => m.id),
                        ],
                        selected: _counterpartyMemberId ?? _noMember,
                        labelOf: (id) => id == _noMember
                            ? AppLocalizations.of(context)!.debtExternal
                            : _memberName(store, id),
                        onChanged: (id) => setState(
                          () => _counterpartyMemberId =
                              id == _noMember ? null : id,
                        ),
                      ),
                    ],
                  ),
                ],
                AppField(
                  controller: _amountController,
                  hint: AppLocalizations.of(context)!.debtAmountLabel,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _noteController,
                  hint: AppLocalizations.of(context)!.debtNoteLabel,
                  icon: CupertinoIcons.pencil,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.debtTermAccount,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.debtTermLabel,
                      icon: CupertinoIcons.calendar,
                      iconColor: colors.secondaryLabel,
                      info: _dueDate == null
                          ? AppLocalizations.of(context)!.debtTermNotSpecified
                          : formatFullDate(_dueDate!),
                      onTap: _pickDate,
                    ),
                    AppPickerTile<String>(
                      title: AppLocalizations.of(context)!.debtAccountLabel,
                      icon: CupertinoIcons.creditcard,
                      iconColor: colors.secondaryLabel,
                      options: _accountOptions(store),
                      selected: _accountId ?? _noAccount,
                      labelOf: (id) => id == _noAccount
                          ? AppLocalizations.of(context)!.debtNoAccount
                          : _accountName(store, id),
                      placeholder: AppLocalizations.of(context)!.debtAccountUnbound,
                      onChanged: (id) => setState(
                        () => _accountId = id == _noAccount ? null : id,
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

  static const _noAccount = '__none__';
  static const _noMember = '__none_member__';

  String _memberName(FinanceStore store, String id) {
    final matches = store.activeMembers.where((m) => m.id == id).toList();
    return matches.isEmpty ? AppLocalizations.of(context)!.debtMemberLabel : matches.first.name;
  }

  List<String> _accountOptions(FinanceStore store) => [
    _noAccount,
    for (final account in store.activeAccounts) account.id,
  ];

  String _accountName(FinanceStore store, String id) {
    final matches = store.accounts.where((a) => a.id == id).toList();
    return matches.isEmpty ? AppLocalizations.of(context)!.debtAccountLabel : matches.first.name;
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _dueDate ?? DateTime.now(),
      title: AppLocalizations.of(context)!.debtTermLabel2,
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.debtNameHint);
      return;
    }
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.debtAmountHint);
      return;
    }
    final now = DateTime.now();
    if (widget.debt == null && !await Limits.debt(context)) return;
    if (!mounted) return;
    final counterpartyMember = _counterpartyMemberId;
    final typedCounterparty = _counterpartyController.text.trim();
    final debt = Debt(
      id: widget.debt?.id ?? newId(),
      title: title,
      counterparty:
          counterpartyMember == null
              ? typedCounterparty
              : (typedCounterparty.isNotEmpty
                  ? typedCounterparty
                  : _memberName(store, counterpartyMember)),
      type: _type,
      amountMinor: amount,
      remainingMinor: widget.debt == null
          ? amount
          : widget.debt!.remainingMinor.clamp(0, amount),
      dueDate: _dueDate,
      accountId: _accountId,
      isClosed: widget.debt?.isClosed ?? false,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: widget.debt?.createdAt ?? now,
      updatedAt: now,
      ownerMemberId: _ownerMemberId,
      counterpartyMemberId: counterpartyMember,
      visibility: counterpartyMember == null
          ? (widget.debt?.visibility ?? MoneyVisibility.shared)
          : MoneyVisibility.shared,
    );
    if (widget.debt == null) {
      await store.addDebt(debt);
    } else {
      await store.updateDebt(debt);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
