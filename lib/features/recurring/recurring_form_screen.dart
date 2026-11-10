import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/category.dart';
import '../../data/models/recurring_payment.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';
import '../../l10n/app_localizations.dart';

class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({super.key, this.payment});

  final RecurringPayment? payment;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _cancelDaysController;
  late TransactionType _type;
  late PaymentFrequency _frequency;
  late DateTime _nextDue;
  String? _accountId;
  String? _categoryId;
  late bool _autoPost;
  late bool _remind;
  late bool _isActive;
  late RecurringKind _kind;
  DateTime? _trialEndsAt;
  late bool _autoRenew;

  @override
  void initState() {
    super.initState();
    final p = widget.payment;
    _titleController = TextEditingController(
      text: p?.title ?? '',
    );
    _amountController = TextEditingController(
      text: p == null ? '' : (p.amountMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: p?.note ?? '');
    _cancelDaysController = TextEditingController(
      text: p?.cancelBeforeDays?.toString() ?? '',
    );
    _type = p?.type ?? TransactionType.expense;
    _frequency = p?.frequency ?? PaymentFrequency.monthly;
    _nextDue = p?.nextDueDate ?? DateTime.now();
    _accountId = p?.accountId;
    _categoryId = p?.categoryId;
    _autoPost = p?.autoPost ?? (_type == TransactionType.income);
    _remind = p?.remind ?? true;
    _isActive = p?.isActive ?? true;
    _kind = p?.kind ?? RecurringKind.bill;
    _trialEndsAt = p?.trialEndsAt;
    _autoRenew = p?.autoRenew ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _cancelDaysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (_accountId == null && store.activeAccounts.isNotEmpty) {
      _accountId = store.activeAccounts.first.id;
    }

    final cats = store.categories.where((c) {
      if (c.isArchived) return false;
      if (_type == TransactionType.income) return c.type == CategoryType.income;
      return c.type == CategoryType.expense;
    }).toList();
    if (_categoryId == null && cats.isNotEmpty) _categoryId = cats.first.id;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.recurrFormTitle),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.recurrFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.recurrFormSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Text(AppLocalizations.of(context)!.recurrFormSave),
            onPressed: () => _save(store),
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
                AppSection(
                  title: AppLocalizations.of(context)!.recurrFormKindLabel,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<RecurringKind>(
                        values: RecurringKind.values,
                        selected: _kind,
                        labelOf: (k) => k.label(context),
                        onChanged: (v) => setState(() {
                          _kind = v;
                          if (v == RecurringKind.income) {
                            _type = TransactionType.income;
                            _autoPost = true;
                          } else {
                            _type = TransactionType.expense;
                          }
                        }),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.recurrFormNameLabel,
                  icon: CupertinoIcons.textbox,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _amountController,
                  hint: AppLocalizations.of(context)!.recurrFormAmountLabel,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.recurrFormFrequencyLabel,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppChipBar<PaymentFrequency>(
                        values: PaymentFrequency.values,
                        selected: _frequency,
                        labelOf: (f) => f.label(context),
                        onSelected: (f) => setState(() => _frequency = f),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.recurrFormAccountCategory,
                  children: [
                    AppPickerTile<String>(
                      title: AppLocalizations.of(context)!.recurrFormAccountLabel,
                      icon: CupertinoIcons.creditcard,
                      iconColor: colors.secondaryLabel,
                      options: store.activeAccounts.map((a) => a.id).toList(),
                      selected: _accountId,
                      labelOf: (id) =>
                          store.accounts
                              .where((a) => a.id == id)
                              .firstOrNull
                              ?.name ??
                          AppLocalizations.of(context)!.recurrFormAccountLabel,
                      onChanged: (id) => setState(() => _accountId = id),
                    ),
                    if (cats.isNotEmpty)
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.recurrFormCategoryLabel,
                        icon: CupertinoIcons.tag,
                        iconColor: colors.secondaryLabel,
                        options: cats.map((c) => c.id).toList(),
                        selected: _categoryId ?? cats.first.id,
                        labelOf: (id) =>
                            cats.where((c) => c.id == id).firstOrNull?.name ??
                            AppLocalizations.of(context)!.recurrFormCategoryLabel,
                        onChanged: (id) => setState(() => _categoryId = id),
                      ),
                  ],
                ),
                if (_kind == RecurringKind.subscription) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.recurrFormSubscription,
                    footer:
                        'Дедлайн отмены считается от даты списания: '
                        'успейте отменить раньше, иначе спишут сумму.',
                    children: [
                      AppListTile(
                        title: AppLocalizations.of(context)!.recurrFormTrialEnd,
                        icon: CupertinoIcons.hourglass,
                        iconColor: colors.secondaryLabel,
                        info: _trialEndsAt == null
                            ? AppLocalizations.of(context)!.recurrFormNotSpecified
                            : formatFullDate(_trialEndsAt!),
                        onTap: _pickTrialEnd,
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.recurrFormAutoRenew,
                        icon: CupertinoIcons.arrow_2_circlepath,
                        iconColor: colors.secondaryLabel,
                        showChevron: false,
                        trailing: CupertinoSwitch(
                          value: _autoRenew,
                          onChanged: (v) => setState(() => _autoRenew = v),
                        ),
                      ),
                      AppField(
                        controller: _cancelDaysController,
                        label: AppLocalizations.of(context)!.recurrFormRemindCancel,
                        hint: AppLocalizations.of(context)!.recurrFormRemindExample,
                        icon: CupertinoIcons.bell,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                      ),
                    ],
                  ),
                ],
                AppField(
                  controller: _noteController,
                  hint: AppLocalizations.of(context)!.recurrFormNote,
                  icon: CupertinoIcons.pencil,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.recurrFormSettings,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.recurrFormNextCharge,
                      icon: CupertinoIcons.calendar,
                      iconColor: colors.secondaryLabel,
                      info: formatFullDate(_nextDue),
                      onTap: _pickDate,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.recurrFormAutoCredit,
                      icon: CupertinoIcons.arrow_right,
                      iconColor: colors.secondaryLabel,
                      showChevron: false,
                      trailing: CupertinoSwitch(
                        value: _autoPost,
                        onChanged: (v) => setState(() => _autoPost = v),
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.recurrFormReminder,
                      subtitle: _type == TransactionType.expense
                          ? AppLocalizations.of(context)!.recurrFormVerifyPayment
                          : AppLocalizations.of(context)!.recurrFormVerifyCredit,
                      icon: CupertinoIcons.bell,
                      iconColor: colors.secondaryLabel,
                      showChevron: false,
                      trailing: CupertinoSwitch(
                        value: _remind,
                        onChanged: (v) => setState(() => _remind = v),
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.recurrFormPaymentEnabled,
                      icon: CupertinoIcons.checkmark,
                      iconColor: colors.secondaryLabel,
                      showChevron: false,
                      trailing: CupertinoSwitch(
                        value: _isActive,
                        onChanged: (v) => setState(() => _isActive = v),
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

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _nextDue,
      title: AppLocalizations.of(context)!.recurrFormNextCharge,
    );
    if (picked != null) setState(() => _nextDue = picked);
  }

  Future<void> _pickTrialEnd() async {
    final picked = await showAppDatePicker(
      context,
      initial: _trialEndsAt ?? _nextDue,
      title: AppLocalizations.of(context)!.recurrFormTrialEndLabel,
    );
    if (picked != null) setState(() => _trialEndsAt = picked);
  }

  Future<void> _save(FinanceStore store) async {
    FocusScope.of(context).unfocus();
    final typedTitle = _titleController.text.trim();
    final title = typedTitle.isNotEmpty
        ? typedTitle
        : (_kind == RecurringKind.subscription
              ? AppLocalizations.of(context)!.recurrFormSubscription
              : _type == TransactionType.income
              ? AppLocalizations.of(context)!.recurrFormIncomeKind
              : AppLocalizations.of(context)!.recurrFormExpenseKind);
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.recurrFormAmountHint);
      return;
    }
    if (_accountId == null) {
      await showAppAlert(context, title: 'Выберите счёт');
      return;
    }
    final now = DateTime.now();
    if (widget.payment == null && !await Limits.recurring(context)) return;
    if (!mounted) return;
    final isSubscription = _kind == RecurringKind.subscription;
    final payment = RecurringPayment(
      id: widget.payment?.id ?? newId(),
      title: title,
      amountMinor: amount,
      accountId: _accountId!,
      categoryId: _categoryId,
      type: _type,
      frequency: _frequency,
      nextDueDate: _nextDue,
      autoPost: _autoPost,
      remind: _remind,
      isActive: _isActive,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: widget.payment?.createdAt ?? now,
      updatedAt: now,
      kind: _kind,
      trialEndsAt: isSubscription ? _trialEndsAt : null,
      cancelBeforeDays: isSubscription
          ? (int.tryParse(_cancelDaysController.text.trim()) ?? 0) > 0
                ? int.tryParse(_cancelDaysController.text.trim())
                : null
          : null,
      vendorUrl: widget.payment?.vendorUrl,
      autoRenew: isSubscription ? _autoRenew : true,
    );
    if (widget.payment == null) {
      await store.addRecurring(payment);
    } else {
      await store.updateRecurring(payment);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
