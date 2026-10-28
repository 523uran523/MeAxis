import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../data/models/unified_goal.dart';
import '../../data/repositories/unified_goal_repository.dart';
import '../../core/utils/app_utils.dart';

class UnifiedGoalsScreen extends StatefulWidget {
  const UnifiedGoalsScreen({super.key});

  @override
  State<UnifiedGoalsScreen> createState() => _UnifiedGoalsScreenState();
}

class _UnifiedGoalsScreenState extends State<UnifiedGoalsScreen> {
  bool _loading = true;
  List<UnifiedGoal> _goals = const [];

  UnifiedGoalRepository? _repository;
  UnifiedGoalRepository get repository => _repository ??= UnifiedGoalRepository(context.read<Database>());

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

  Future<void> _addGoal() async {
    final titleController = TextEditingController();
    String type = 'financial';
    final targetController = TextEditingController();
    DateTime? deadline;

    final result = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) {
        return CupertinoAlertDialog(
          title: const Text('Новая цель'),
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
                placeholder: 'Сумма (если финансы)',
                keyboardType: TextInputType.number,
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
              child: const Text('Создать'),
            ),
          ],
        );
      },
    );

    if (result != true) return;
    if (titleController.text.trim().isEmpty) return;

    final now = DateTime.now();
    final amountText = targetController.text.trim();
    int? target;
    if (amountText.isNotEmpty) {
      target = parseMoneyToMinor(amountText);
    }

    await repository.save(
      UnifiedGoal(
        id: newId(),
        title: titleController.text.trim(),
        type: target == null ? 'task' : type,
        targetAmountMinor: target,
        currentAmountMinor: 0,
        deadline: deadline,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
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
          onPressed: _addGoal,
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: ListView.builder(
          itemCount: _goals.length,
          itemBuilder: (context, index) {
            final goal = _goals[index];
            final target = goal.targetAmountMinor;
            final progress = (target != null && target > 0)
                ? (goal.currentAmountMinor / target).clamp(0.0, 1.0)
                : null;
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.systemGrey6,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
                    ),
                    const SizedBox(height: 4),
                    Text('${goal.type} • day count: ${goal.taskCountCurrent}/${goal.taskCountTarget ?? 0}'),
                    if (target != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: CupertinoColors.systemGrey4,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: FractionallySizedBox(
                          widthFactor: progress ?? 0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: CupertinoColors.activeBlue,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${formatMoney(goal.currentAmountMinor)} / ${formatMoney(target)}'),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
