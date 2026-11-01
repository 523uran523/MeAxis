import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/unified_goal.dart';
import '../../data/repositories/unified_goal_repository.dart';

class UnifiedGoalsScreen extends StatefulWidget {
  const UnifiedGoalsScreen({super.key});

  @override
  State<UnifiedGoalsScreen> createState() => _UnifiedGoalsScreenState();
}

class _UnifiedGoalsScreenState extends State<UnifiedGoalsScreen> {
  bool _loading = true;
  List<UnifiedGoal> _goals = const [];

  UnifiedGoalRepository? _repository;
  UnifiedGoalRepository get repository =>
      _repository ??= UnifiedGoalRepository(context.read<Database>());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await repository.getAll();
    if (!mounted) return;
    setState(() {
      _goals = rows;
      _loading = false;
    });
  }

  Future<void> _editGoal([UnifiedGoal? goal]) async {
    final titleController = TextEditingController(text: goal?.title ?? '');
    final targetController = TextEditingController(
      text: goal == null || goal.targetAmountMinor == null
          ? ''
          : (goal.targetAmountMinor! / 100.0).toStringAsFixed(2),
    );
    final currentController = TextEditingController(
      text: goal == null
          ? '0'
          : (goal.currentAmountMinor / 100.0).toStringAsFixed(2),
    );
    final taskTargetController = TextEditingController(
      text: '${goal?.taskCountTarget ?? 0}',
    );
    final noteController = TextEditingController(text: goal?.notes ?? '');
    String type = goal?.type ?? 'financial';
    DateTime? deadline = goal?.deadline;

    final result = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) {
        return CupertinoAlertDialog(
          title: Text(goal == null ? 'Новая цель' : 'Редактировать цель'),
          content: Column(
            children: [
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: titleController,
                placeholder: 'Название',
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: targetController,
                placeholder: 'Целевая сумма (0 — без суммы)',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: currentController,
                placeholder: 'Текущая сумма',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: taskTargetController,
                placeholder: 'Цель по числу задач',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: noteController,
                placeholder: 'Заметка',
              ),
            ],
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    if (result != true) return;
    if (titleController.text.trim().isEmpty) return;
    final now = DateTime.now();
    final target = targetController.text.trim().isEmpty
        ? null
        : parseMoneyToMinor(targetController.text);
    final current = parseMoneyToMinor(currentController.text);
    final taskTarget = int.tryParse(taskTargetController.text.trim()) ?? 0;

    await repository.save(
      UnifiedGoal(
        id: goal?.id ?? newId(),
        title: titleController.text.trim(),
        type: type,
        targetAmountMinor: target,
        currentAmountMinor: current,
        taskCountTarget: taskTarget,
        taskCountCurrent: goal?.taskCountCurrent ?? 0,
        autoContributionMinor: goal?.autoContributionMinor ?? 0,
        notes: noteController.text.trim().isEmpty
            ? null
            : noteController.text.trim(),
        deadline: deadline,
        createdAt: goal?.createdAt ?? now,
        updatedAt: now,
        completedAt: goal?.completedAt,
        deletedAt: goal?.deletedAt,
      ),
    );
    await _load();
  }

  Future<void> _delete(UnifiedGoal goal) async {
    final ok = await showAppConfirm(
      context,
      title: 'Удалить цель?',
      message: 'Действие нельзя отменить.',
      destructive: true,
      confirmLabel: 'Удалить',
    );
    if (!ok) return;
    await repository.softDelete(goal.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_loading) {
      return const CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Цели MeAxis'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _editGoal(),
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: _goals.isEmpty
            ? Center(
                child: EmptyState(
                  title: 'Нет целей',
                  message: 'Создайте первую объединённую цель',
                  actions: [
                    PrimaryButton(
                      label: 'Создать цель',
                      onPressed: () => _editGoal(),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: _goals.length,
                itemBuilder: (context, index) {
                  final goal = _goals[index];
                  final target = goal.targetAmountMinor;
                  final progress = (target != null && target > 0)
                      ? (goal.currentAmountMinor / target).clamp(0.0, 1.0)
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Dismissible(
                      key: Key(goal.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: colors.red,
                        child: const Icon(
                          CupertinoIcons.delete,
                          color: CupertinoColors.white,
                        ),
                      ),
                      confirmDismiss: (_) async {
                        final ok = await showAppConfirm(
                          context,
                          title: 'Удалить цель?',
                          message: 'Действие нельзя отменить.',
                          destructive: true,
                          confirmLabel: 'Удалить',
                        );
                        return ok;
                      },
                      onDismissed: (_) => repository.softDelete(goal.id),
                      child: GestureDetector(
                        onTap: () => _editGoal(goal),
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Тип: ${goal.type} · Задачи: ${goal.taskCountCurrent}/${goal.taskCountTarget ?? 0}',
                                style: TextStyle(
                                  color: colors.secondaryLabel,
                                  fontSize: 12,
                                ),
                              ),
                              if (target != null) ...[
                                const SizedBox(height: 8),
                                ProgressBar(value: progress.toDouble()),
                                const SizedBox(height: 4),
                                Text(
                                  '${formatMoney(goal.currentAmountMinor)} / ${formatMoney(target)}',
                                  style: TextStyle(
                                    color: colors.secondaryLabel,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              if (goal.notes != null &&
                                  goal.notes!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  goal.notes!,
                                  style: TextStyle(
                                    color: colors.secondaryLabel,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
