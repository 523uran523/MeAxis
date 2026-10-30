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
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _titleController = TextEditingController(text: g?.title ?? '');
    _targetController = TextEditingController(
        text: g == null ? '' : (g.targetMinor / 100.0).toStringAsFixed(2));
    _contributionController = TextEditingController(
        text: g == null ? '' : (g.monthlyContributionMinor / 100.0).toStringAsFixed(2));
    _currentController = TextEditingController(
        text: g == null ? '0' : (g.currentMinor / 100.0).toStringAsFixed(2));
    _dueDate = g?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _contributionController.dispose();
    _currentController.dispose();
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
                child: const Text('Удалить', style: TextStyle(color: CupertinoColors.destructiveRed)),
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
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Text('Сохранить'),
              onPressed: () => _save(context),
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _targetController,
                    placeholder: 'Целевая сумма',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _currentController,
                    placeholder: 'Уже накоплено',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _contributionController,
                    placeholder: 'Ежемесячный взнос',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.calendar, size: 18),
                        const SizedBox(width: 8),
                        Text(_dueDate == null
                            ? 'Срок (не указан)'
                            : 'Срок: ${formatFullDate(_dueDate!)}'),
                      ],
                    ),
                    onPressed: _pickDate,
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

  Future<void> _save(BuildContext context) async {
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
      dueDate: _dueDate,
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
