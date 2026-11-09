import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/goal.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';
import '../../l10n/app_localizations.dart';

class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({super.key, this.goal});

  final Goal? goal;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _contributionController;
  late final TextEditingController _currentController;
  late final TextEditingController _noteController;
  DateTime? _dueDate;
  String? _accountId;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _titleController = TextEditingController(text: g?.title ?? '');
    _targetController = TextEditingController(
      text: g == null ? '' : (g.targetMinor / 100.0).toStringAsFixed(2),
    );
    _contributionController = TextEditingController(
      text: g == null
          ? ''
          : (g.monthlyContributionMinor / 100.0).toStringAsFixed(2),
    );
    _currentController = TextEditingController(
      text: g == null ? '0' : (g.currentMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: g?.note ?? '');
    _dueDate = g?.dueDate;
    _accountId = g?.accountId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _contributionController.dispose();
    _currentController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.goal == null ? AppLocalizations.of(context)!.goalFormNewTitle : AppLocalizations.of(context)!.goalFormEditTitle),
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
            if (widget.goal != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  AppLocalizations.of(context)!.goalFormDelete,
                  style: TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final ok = await showAppConfirm(
                    context,
                    title: AppLocalizations.of(context)!.goalFormDeleteQ,
                    message: AppLocalizations.of(context)!.goalFormCannotUndo,
                    destructive: true,
                    confirmLabel: AppLocalizations.of(context)!.goalFormDelete,
                  );
                  if (!ok) return;
                  await store.deleteGoal(widget.goal!.id);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: AppLocalizations.of(context)!.goalFormSave,
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(AppLocalizations.of(context)!.goalFormSave),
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
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.goalFormNameLabel,
                  icon: CupertinoIcons.scope,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _targetController,
                  hint: AppLocalizations.of(context)!.goalFormTargetAmount,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _currentController,
                  hint: AppLocalizations.of(context)!.goalFormAlreadySaved,
                  icon: CupertinoIcons.chart_bar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _contributionController,
                  hint: AppLocalizations.of(context)!.goalFormMonthlyContrib,
                  icon: CupertinoIcons.arrow_down_circle,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.goalFormTermAccount,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.goalFormTerm,
                      icon: CupertinoIcons.calendar,
                      iconColor: colors.secondaryLabel,
                      info: _dueDate == null
                          ? AppLocalizations.of(context)!.goalFormNotSpecified
                          : formatFullDate(_dueDate!),
                      onTap: _pickDate,
                    ),
                    AppPickerTile<String>(
                      title: AppLocalizations.of(context)!.goalFormAccountLabel,
                      icon: CupertinoIcons.creditcard,
                      iconColor: colors.secondaryLabel,
                      options: _accountOptions(context),
                      selected: _accountId ?? _noAccount,
                      labelOf: (id) => id == _noAccount
                          ? AppLocalizations.of(context)!.goalFormNoAccount
                          : _accountName(context, id),
                      placeholder: AppLocalizations.of(context)!.goalFormAccountUnbound,
                      onChanged: (id) => setState(
                        () => _accountId = id == _noAccount ? null : id,
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _noteController,
                  hint: AppLocalizations.of(context)!.goalFormNote,
                  icon: CupertinoIcons.pencil,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _noAccount = '__none__';

  List<String> _accountOptions(BuildContext context) {
    final store = context.read<FinanceStore>();
    return [_noAccount, for (final account in store.activeAccounts) account.id];
  }

  String _accountName(BuildContext context, String id) {
    final store = context.read<FinanceStore>();
    final matches = store.accounts.where((a) => a.id == id).toList();
    return matches.isEmpty ? AppLocalizations.of(context)!.goalFormAccountLabel : matches.first.name;
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initial: _dueDate ?? DateTime.now(),
      title: AppLocalizations.of(context)!.goalFormTermLabel,
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.goalFormNameHint);
      return;
    }
    final target = parseMoneyToMinor(_targetController.text);
    if (target <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.goalFormAmountHint);
      return;
    }
    final now = DateTime.now();
    final goal = Goal(
      id: widget.goal?.id ?? newId(),
      title: title,
      targetMinor: target,
      currentMinor: parseMoneyToMinor(_currentController.text),
      monthlyContributionMinor: parseMoneyToMinor(_contributionController.text),
      accountId: _accountId,
      dueDate: _dueDate,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: widget.goal?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.goal == null && !await Limits.goal(context)) return;
    if (!mounted) return;
    if (widget.goal == null) {
      await store.addGoal(goal);
    } else {
      await store.updateGoal(goal);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
