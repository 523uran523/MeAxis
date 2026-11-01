import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/goal.dart';
import '../../state/finance_store.dart';
import '../licensing/limit_checks.dart';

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
        middle: Text(widget.goal == null ? 'Новая цель' : 'Редактировать'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.goal != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: const Text(
                  'Удалить',
                  style: TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final ok = await showAppConfirm(
                    context,
                    title: 'Удалить цель?',
                    message: 'Действие нельзя отменить.',
                    destructive: true,
                    confirmLabel: 'Удалить',
                  );
                  if (!ok) return;
                  await store.deleteGoal(widget.goal!.id);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: 'Сохранить',
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                child: const Text('Сохранить'),
                onPressed: () => _save(context),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: CupertinoTextField(
                    controller: _titleController,
                    placeholder: 'Название цели',
                    textInputAction: TextInputAction.done,
                    autofocus: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _targetController,
                    placeholder: 'Целевая сумма',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _currentController,
                    placeholder: 'Уже накоплено',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _contributionController,
                    placeholder: 'Ежемесячный взнос',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickAccount,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.creditcard, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_accountLabel(context))),
                        const Icon(CupertinoIcons.chevron_right, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _noteController,
                    placeholder: 'Заметка',
                    textInputAction: TextInputAction.done,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickDate,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.calendar, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          _dueDate == null
                              ? 'Срок (не указан)'
                              : 'Срок: ${formatFullDate(_dueDate!)}',
                        ),
                      ],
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

  void _pickDate() {
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _dueDate ?? DateTime.now(),
          onDateTimeChanged: (d) => setState(() => _dueDate = d),
        ),
      ),
    );
  }

  String _accountLabel(BuildContext context) {
    final store = context.read<FinanceStore>();
    if (_accountId == null) return 'Счёт (не привязан)';
    final matches = store.accounts.where((a) => a.id == _accountId).toList();
    if (matches.isEmpty) return 'Счёт';
    return matches.first.name;
  }

  Future<void> _pickAccount() async {
    final store = context.read<FinanceStore>();
    final result = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Счёт'),
        actions: [
          CupertinoActionSheetAction(
            child: const Text('Не привязывать'),
            onPressed: () => Navigator.pop(ctx, '__none__'),
          ),
          ...store.activeAccounts.map(
            (a) => CupertinoActionSheetAction(
              child: Text(a.name),
              onPressed: () => Navigator.pop(ctx, a.id),
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          child: const Text('Отмена'),
          onPressed: () => Navigator.pop(ctx, '__cancel__'),
        ),
      ),
    );
    if (result == null || result == '__cancel__') return;
    setState(() => _accountId = result == '__none__' ? null : result);
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final target = parseMoneyToMinor(_targetController.text);
    if (target <= 0) {
      await showAppAlert(context, title: 'Введите целевую сумму');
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
