import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/loan.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class LoanFormScreen extends StatefulWidget {
  const LoanFormScreen({super.key, this.loan});

  final Loan? loan;

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _principalController;
  late final TextEditingController _rateController;
  late final TextEditingController _termController;
  late String _type;
  late DateTime _startDate;
  String? _accountId;

  @override
  void initState() {
    super.initState();
    final l = widget.loan;
    _titleController = TextEditingController(text: l?.title ?? '');
    _principalController = TextEditingController(
      text: l == null ? '' : (l.principalMinor / 100.0).toStringAsFixed(2),
    );
    _rateController = TextEditingController(
      text: l == null ? '' : l.annualRatePercent.toStringAsFixed(2),
    );
    _termController = TextEditingController(
      text: l == null ? '12' : l.termMonths.toString(),
    );
    _type = l?.loanType ?? 'annuity';
    _startDate = l?.startDate ?? DateTime.now();
    _accountId = l?.accountId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _principalController.dispose();
    _rateController.dispose();
    _termController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.loan == null ? AppLocalizations.of(context)!.loanFormNewTitle : AppLocalizations.of(context)!.loanFormEditTitle),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.loanFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.loanFormSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Text(AppLocalizations.of(context)!.loanFormSave),
            onPressed: () => _save(store),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.loanFormNameLabel,
                  icon: CupertinoIcons.doc_text,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.loanFormPaymentType,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<String>(
                        values: const ['annuity', 'differentiated'],
                        selected: _type,
                        labelOf: (t) => t == 'annuity' ? AppLocalizations.of(context)!.loanFormAnnuity : AppLocalizations.of(context)!.loanFormDifferential,
                        onChanged: (v) => setState(() => _type = v),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _principalController,
                  hint: AppLocalizations.of(context)!.loanFormAmountLabel,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _rateController,
                  hint: AppLocalizations.of(context)!.loanFormRateLabel,
                  icon: CupertinoIcons.percent,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _termController,
                  hint: AppLocalizations.of(context)!.loanFormTermLabel,
                  icon: CupertinoIcons.calendar,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.loanFormConditions,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.loanFormStartLabel,
                      icon: CupertinoIcons.calendar,
                      iconColor: colors.secondaryLabel,
                      info: formatFullDate(_startDate),
                      onTap: _pickDate,
                    ),
                    AppPickerTile<String>(
                      title: AppLocalizations.of(context)!.loanFormAccountLabel,
                      icon: CupertinoIcons.creditcard,
                      iconColor: colors.secondaryLabel,
                      options: _accountOptions(store),
                      selected: _accountId ?? _noAccount,
                      labelOf: (id) => id == _noAccount
                          ? AppLocalizations.of(context)!.loanFormNoAccount
                          : _accountName(store, id),
                      placeholder: 'Счёт (не привязан)',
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

  List<String> _accountOptions(FinanceStore store) => [
    _noAccount,
    for (final account in store.activeAccounts) account.id,
  ];

  String _accountName(FinanceStore store, String id) {
    final matches = store.accounts.where((a) => a.id == id).toList();
    return matches.isEmpty ? AppLocalizations.of(context)!.loanFormAccountLabel : matches.first.name;
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _startDate,
      title: 'Дата начала',
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _save(FinanceStore store) async {
    FocusScope.of(context).unfocus();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final principal = parseMoneyToMinor(_principalController.text);
    if (principal <= 0) {
      await showAppAlert(context, title: 'Введите сумму');
      return;
    }
    final rate =
        double.tryParse(_rateController.text.replaceAll(',', '.')) ?? 0;
    final term = int.tryParse(_termController.text) ?? 0;
    if (term <= 0) {
      await showAppAlert(context, title: 'Введите срок');
      return;
    }
    final now = DateTime.now();
    final loan = Loan(
      id: widget.loan?.id ?? newId(),
      title: title,
      principalMinor: principal,
      annualRatePercent: rate,
      termMonths: term,
      loanType: _type,
      startDate: _startDate,
      accountId: _accountId,
      remainingMinor: widget.loan?.remainingMinor ?? principal,
      createdAt: widget.loan?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.loan == null) {
      await store.addLoan(loan);
    } else {
      await store.updateLoan(loan);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
