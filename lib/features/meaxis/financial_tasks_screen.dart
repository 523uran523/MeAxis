import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../data/models/financial_task.dart';
import '../../data/repositories/financial_task_repository.dart';
import '../../core/utils/app_utils.dart';

class FinancialTasksScreen extends StatefulWidget {
  const FinancialTasksScreen({super.key});

  @override
  State<FinancialTasksScreen> createState() => _FinancialTasksScreenState();
}

class _FinancialTasksScreenState extends State<FinancialTasksScreen> {
  bool _loading = true;
  List<FinancialTask> _items = const [];
  FinancialTaskRepository? _repository;

  Future<void> _ensureRepository() async {
    _repository ??= FinancialTaskRepository(context.read<Database>());
  }

  Future<void> _load() async {
    await _ensureRepository();
    final rows = await _repository!.getAll();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final amountController = TextEditingController();
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Задача с бюджетом'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: amountController,
              placeholder: 'Сумма, ₽',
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
      ),
    );

    if (ok != true) return;
    final amount = parseMoneyToMinor(amountController.text.trim());
    if (amount <= 0) return;

    final now = DateTime.now();
    await _ensureRepository();
    await _repository!.save(
      FinancialTask(
        id: newId(),
        amountMinor: amount,
        isPaid: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _load();
  }

  Future<void> _togglePaid(FinancialTask task) async {
    await _ensureRepository();
    await _repository!.save(
      task.copyWith(isPaid: !task.isPaid, updatedAt: DateTime.now()),
    );
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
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
        middle: const Text('Бюджет задач'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _addTask,
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: _items.isEmpty
            ? const Center(child: Text('Нет задач с бюджетом'))
            : ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final task = _items[index];
                  return CupertinoListTile(
                    title: Text('Сумма: ${formatMoney(task.amountMinor)}'),
                    trailing: CupertinoSwitch(
                      value: task.isPaid,
                      onChanged: (_) => _togglePaid(task),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
