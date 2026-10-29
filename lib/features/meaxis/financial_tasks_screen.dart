import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../data/models/financial_task.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/financial_task_repository.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../core/utils/app_utils.dart';

class FinancialTasksScreen extends StatefulWidget {
  const FinancialTasksScreen({super.key});

  @override
  State<FinancialTasksScreen> createState() => _FinancialTasksScreenState();
}

class _FinancialTasksScreenState extends State<FinancialTasksScreen> {
  bool _loading = true;
  List<FinancialTask> _items = const [];
  List _focusTasks = const []; // placeholder typed lazily below
  List _accounts = const [];
  List _categories = const [];

  FinancialTaskRepository? _repository;

  Future<void> _ensureRepository() async {
    _repository ??= FinancialTaskRepository(context.read<Database>());
  }

  Future<void> _load() async {
    await _ensureRepository();
    final finance = context.read<FinanceStore>();
    final focus = context.read<FocusStore>();

    final rows = await _repository!.getAll();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _focusTasks = focus.tasks;
      _accounts = finance.activeAccounts;
      _categories = finance.categories.where((c) => c.type == 'expense').toList();
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final result = await Navigator.of(context).push<_AddResult>(
      CupertinoPageRoute(
        builder: (context) => const _AddFinancialTaskPage(),
      ),
    );
    if (result == null) return;

    final now = DateTime.now();
    await _ensureRepository();
    await _repository!.save(
      FinancialTask(
        id: newId(),
        taskId: result.taskId,
        amountMinor: result.amountMinor,
        accountId: result.accountId,
        categoryId: result.categoryId,
        isPaid: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _load();
  }

  Future<void> _togglePaid(FinancialTask task) async {
    if (!task.isPaid) {
      final finance = context.read<FinanceStore>();
      final amount = task.amountMinor;
      String? accountId = task.accountId;
      String? categoryId = task.categoryId;

      // Fallback: use first available account/category when new Task lacks metadata.
      if (accountId == null && finance.activeAccounts.isNotEmpty) {
        accountId = finance.activeAccounts.first.id;
      }
      if (categoryId == null) {
        final cats = finance.categories.where((c) => c.type == 'expense').toList();
        if (cats.isNotEmpty) categoryId = cats.first.id;
      }

      if (accountId != null) {
        final transactionId = newId();
        await finance.addTransaction(
          FinanceTransaction(
            id: transactionId,
            type: TransactionType.expense,
            amountMinor: amount,
            accountId: accountId,
            categoryId: categoryId,
            date: DateTime.now(),
            note: 'Budget task',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );

        await _ensureRepository();
        await _repository!.save(
          task.copyWith(
            isPaid: true,
            transactionId: transactionId,
            accountId: accountId,
            categoryId: categoryId,
            updatedAt: DateTime.now(),
          ),
        );
      } else {
        await _ensureRepository();
        await _repository!.save(
          task.copyWith(isPaid: true, updatedAt: DateTime.now()),
        );
      }
    } else {
      await _ensureRepository();
      await _repository!.save(
        task.copyWith(isPaid: false, transactionId: null, updatedAt: DateTime.now()),
      );
    }
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _taskTitle(FinancialTask task) {
    if (task.taskId == null) return 'Без связанной задачи';
    final focus = context.read<FocusStore>();
    try {
      final found = focus.tasks.firstWhere((t) => t.id == task.taskId);
      return found.title;
    } catch (_) {
      return 'Задача #${task.taskId!.substring(0, 6)}';
    }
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
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CupertinoColors.systemGrey6,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_taskTitle(task)),
                          const SizedBox(height: 4),
                          Text('Сумма: ${formatMoney(task.amountMinor)}'),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(task.isPaid ? 'Оплачено' : 'Не оплачено'),
                              CupertinoSwitch(
                                value: task.isPaid,
                                onChanged: (_) => _togglePaid(task),
                              ),
                            ],
                          ),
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

class _AddResult {
  const _AddResult({
    required this.amountMinor,
    required this.taskId,
    required this.accountId,
    required this.categoryId,
  });

  final int amountMinor;
  final String? taskId;
  final String? accountId;
  final String? categoryId;
}

class _AddFinancialTaskPage extends StatefulWidget {
  const _AddFinancialTaskPage({super.key});

  @override
  State<_AddFinancialTaskPage> createState() => _AddFinancialTaskPageState();
}

class _AddFinancialTaskPageState extends State<_AddFinancialTaskPage> {
  final amountController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  int selectedTaskIndex = 0;
  int selectedAccountIndex = 0;
  int selectedCategoryIndex = 0;
  bool hasTask = false;
  bool hasAccount = true;

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  void _save(BuildContext context) {
    final amountText = amountController.text.trim();
    final amount = parseMoneyToMinor(amountText);
    if (amount <= 0) {
      return;
    }

    final focus = context.read<FocusStore>();
    final finance = context.read<FinanceStore>();

    String? taskId;
    if (hasTask && focus.tasks.isNotEmpty) {
      taskId = focus.tasks[selectedTaskIndex].id;
    }

    String? accountId;
    if (hasAccount && finance.activeAccounts.isNotEmpty) {
      accountId = finance.activeAccounts[selectedAccountIndex].id;
    }

    final categories = finance.categories.where((c) => c.type == 'expense').toList();
    String? categoryId;
    if (hasAccount && categories.isNotEmpty) {
      categoryId = categories[selectedCategoryIndex].id;
    }

    Navigator.pop(
      context,
      _AddResult(
        amountMinor: amount,
        taskId: taskId,
        accountId: accountId,
        categoryId: categoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.read<FocusStore>();
    final finance = context.read<FinanceStore>();
    final tasks = focus.tasks;
    final accounts = finance.activeAccounts;
    final categories = finance.categories.where((c) => c.type == 'expense').toList();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Новая бюджетная задача'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _save(context),
          child: const Text('Сохранить'),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CupertinoFormSection.insetGrouped(
              header: const Text('Сумма'),
              children: [
                CupertinoTextField(
                  controller: amountController,
                  placeholder: 'Сумма, ₽',
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
            CupertinoFormSection.insetGrouped(
              header: const Text('Связать с задачей'),
              children: [
                CupertinoSwitch(
                  value: hasTask,
                  onChanged: (v) => setState(() => hasTask = v),
                ),
                if (hasTask && tasks.isNotEmpty)
                  SizedBox(
                    height: 180,
                    child: CupertinoPicker(
                      itemExtent: 32,
                      onSelectedItemChanged: (i) => selectedTaskIndex = i,
                      children: tasks.map((t) => Text(t.title)).toList(),
                    ),
                  ),
                if (hasTask && tasks.isEmpty)
                  const Text('Нет задач Focus'),
              ],
            ),
            CupertinoFormSection.insetGrouped(
              header: const Text('Счёт'),
              children: [
                CupertinoSwitch(
                  value: hasAccount,
                  onChanged: (v) => setState(() => hasAccount = v),
                ),
                if (hasAccount && accounts.isNotEmpty)
                  SizedBox(
                    height: 180,
                    child: CupertinoPicker(
                      itemExtent: 32,
                      onSelectedItemChanged: (i) => selectedAccountIndex = i,
                      children: accounts.map((a) => Text(a.name)).toList(),
                    ),
                  ),
                if (hasAccount && categories.isNotEmpty)
                  SizedBox(
                    height: 180,
                    child: CupertinoPicker(
                      itemExtent: 32,
                      onSelectedItemChanged: (i) => selectedCategoryIndex = i,
                      children: categories.map((c) => Text(c.name)).toList(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
