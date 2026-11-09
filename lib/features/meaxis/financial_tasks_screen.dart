import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/financial_task.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/financial_task_repository.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../licensing/limit_checks.dart';
import '../../l10n/app_localizations.dart';

class FinancialTasksScreen extends StatefulWidget {
  const FinancialTasksScreen({super.key});

  @override
  State<FinancialTasksScreen> createState() => _FinancialTasksScreenState();
}

class _FinancialTasksScreenState extends State<FinancialTasksScreen> {
  bool _loading = true;
  List<FinancialTask> _items = const [];
  List<Task> _focusTasks = const [];
  List<Account> _accounts = const [];
  List<Category> _categories = const [];

  FinancialTaskRepository? _repository;

  Future<void> _ensureRepository() async {
    _repository ??= FinancialTaskRepository(context.read<Database>());
  }

  Future<void> _load() async {
    await _ensureRepository();
    if (!mounted) return;
    final finance = context.read<FinanceStore>();
    final focus = context.read<FocusStore>();

    final rows = await _repository!.getAll();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _focusTasks = focus.tasks;
      _accounts = finance.activeAccounts;
      _categories = finance.categories
          .where((c) => c.type == CategoryType.expense)
          .toList();
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final result = await Navigator.of(context).push<_AddResult>(
      CupertinoPageRoute(builder: (_) => const _AddFinancialTaskPage()),
    );
    if (result == null || !mounted) return;

    final focus = context.read<FocusStore>();
    String? taskId = result.taskId;
    if (taskId == null && result.newTaskTitle != null) {
      if (!await Limits.task(context)) return;
      if (!mounted) return;
      final created = await focus.createTask(
        title: result.newTaskTitle!,
        priority: TaskPriority.medium,
      );
      taskId = created.id;
    }

    final now = DateTime.now();
    await _ensureRepository();
    await _repository!.save(
      FinancialTask(
        id: newId(),
        taskId: taskId,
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
    final finance = context.read<FinanceStore>();
    final now = DateTime.now();

    if (task.isPaid) {
      // Un-pay: remove the linked transaction so the balance is restored.
      if (task.transactionId != null) {
        await finance.deleteTransaction(task.transactionId!);
      }
      await _ensureRepository();
      await _repository!.save(
        task.copyWith(isPaid: false, transactionId: null, updatedAt: now),
      );
      await _load();
      return;
    }

    var accountId = task.accountId;
    if (accountId == null && finance.activeAccounts.isNotEmpty) {
      accountId = finance.activeAccounts.first.id;
    }
    if (accountId == null) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title:  Text(AppLocalizations.of(context)!.ftNoAccount),
          content:  Text(AppLocalizations.of(context)!.ftCreateAccountFirst),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(),
              child:  Text(AppLocalizations.of(context)!.ftGotIt),
            ),
          ],
        ),
      );
      return;
    }

    var categoryId = task.categoryId;
    if (categoryId == null && _categories.isNotEmpty) {
      categoryId = _categories.first.id;
    }

    final title = _taskTitle(task);
    final transactionId = newId();
    await finance.addTransaction(
      FinanceTransaction(
        id: transactionId,
        type: TransactionType.expense,
        amountMinor: task.amountMinor,
        accountId: accountId,
        categoryId: categoryId,
        date: now,
        note: 'Бюджет задачи: $title',
        tags: const ['budget-task'],
        createdAt: now,
        updatedAt: now,
      ),
    );

    await _ensureRepository();
    await _repository!.save(
      task.copyWith(
        isPaid: true,
        transactionId: transactionId,
        accountId: accountId,
        categoryId: categoryId,
        updatedAt: now,
      ),
    );
    await _load();
  }

  Future<void> _editFinancialTask(FinancialTask task) async {
    if (task.isPaid) {
      if (!mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title:  Text(AppLocalizations.of(context)!.ftCannotEditPaid),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(),
              child:  Text(AppLocalizations.of(context)!.ftGotIt),
            ),
          ],
        ),
      );
      return;
    }
    final result = await Navigator.of(context).push<_AddResult>(
      CupertinoPageRoute(builder: (_) => _AddFinancialTaskPage(initial: task)),
    );
    if (result == null || !mounted) return;
    final now = DateTime.now();
    await _ensureRepository();
    await _repository!.save(
      task.copyWith(
        amountMinor: result.amountMinor,
        accountId: result.accountId,
        categoryId: result.categoryId,
        taskId: result.taskId ?? task.taskId,
        updatedAt: now,
      ),
    );
    await _load();
  }

  Future<void> _delete(FinancialTask task) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:  Text(AppLocalizations.of(context)!.ftDeleteBudgetQ),
        content: Text(AppLocalizations.of(context)!.ftDeleteBudgetDesc(_taskTitle(task))),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child:  Text(AppLocalizations.of(context)!.ftCancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child:  Text(AppLocalizations.of(context)!.ftDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final finance = context.read<FinanceStore>();
    if (task.isPaid && task.transactionId != null) {
      await finance.deleteTransaction(task.transactionId!);
    }
    await _ensureRepository();
    await _repository!.softDelete(task.id);
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _taskTitle(FinancialTask task) {
    if (task.taskId == null) return AppLocalizations.of(context)!.ftNoLinkedTask;
    final focus = context.read<FocusStore>();
    final taskModel = focus.taskById(task.taskId);
    return taskModel?.title ?? AppLocalizations.of(context)!.ftTaskHash(task.taskId!.substring(0, 6));
  }

  String _accountName(FinancialTask task) {
    for (final account in _accounts) {
      if (account.id == task.accountId) return account.name;
    }
    return AppLocalizations.of(context)!.ftAccountNotSelected;
  }

  String _categoryName(FinancialTask task) {
    for (final category in _categories) {
      if (category.id == task.categoryId) return category.name;
    }
    return AppLocalizations.of(context)!.ftNoCategory;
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
        middle:  Text(AppLocalizations.of(context)!.ftTitle),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _addTask,
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.money_dollar_circle,
                        size: 44,
                        color: colors.tertiaryLabel,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppLocalizations.of(context)!.ftEmptyTitle,
                        style: TextStyle(
                          fontSize: 17,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppLocalizations.of(context)!.ftEmptyDesc,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.tertiaryLabel,
                        ),
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: AppLocalizations.of(context)!.ftAddBudget,
                        icon: CupertinoIcons.add,
                        onPressed: _addTask,
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final task = _items[index];
                  final linked = task.taskId == null
                      ? null
                      : _focusTasks
                            .where((t) => t.id == task.taskId)
                            .firstOrNull;
                  final done = linked?.status == TaskStatus.done;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _taskTitle(task),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (done)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.green.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context)!.ftCompleted,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: colors.green,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formatMoney(task.amountMinor),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: task.isPaid ? colors.green : colors.label,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_accountName(task)} · ${_categoryName(task)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.secondaryLabel,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              CupertinoSwitch(
                                value: task.isPaid,
                                onChanged: (_) => _togglePaid(task),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  task.isPaid
                                      ? AppLocalizations.of(context)!.ftPaid
                                      : AppLocalizations.of(context)!.ftUnpaid,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colors.secondaryLabel,
                                  ),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () => _editFinancialTask(task),
                                child: Icon(
                                  CupertinoIcons.pencil,
                                  size: 19,
                                  color: colors.accent,
                                ),
                              ),
                              const SizedBox(width: 4),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () => _delete(task),
                                child: Icon(
                                  CupertinoIcons.trash,
                                  size: 19,
                                  color: colors.red,
                                ),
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
    this.newTaskTitle,
  });

  final int amountMinor;
  final String? taskId;
  final String? accountId;
  final String? categoryId;
  final String? newTaskTitle;
}

class _AddFinancialTaskPage extends StatefulWidget {
  const _AddFinancialTaskPage({this.initial});
  final FinancialTask? initial;
  @override
  State<_AddFinancialTaskPage> createState() => _AddFinancialTaskPageState();
}

class _AddFinancialTaskPageState extends State<_AddFinancialTaskPage> {
  final _amountController = TextEditingController();
  final _newTaskController = TextEditingController();

  String? _selectedTaskId;
  String? _selectedAccountId;
  String? _selectedCategoryId;
  bool _createNewTask = false;
  bool _linkTask = true;

  @override
  void initState() {
    super.initState();
    final focus = context.read<FocusStore>();
    final finance = context.read<FinanceStore>();
    final initial = widget.initial;
    final expenseCategories = finance.categories
        .where((c) => c.type == CategoryType.expense)
        .toList();
    if (initial == null) {
      _selectedTaskId = focus.tasks.firstOrNull?.id;
      _selectedAccountId = finance.activeAccounts.firstOrNull?.id;
      _selectedCategoryId = expenseCategories.firstOrNull?.id;
      _linkTask = true;
      _createNewTask = false;
    } else {
      _selectedTaskId = initial.taskId ?? focus.tasks.firstOrNull?.id;
      _selectedAccountId =
          initial.accountId ?? finance.activeAccounts.firstOrNull?.id;
      _selectedCategoryId =
          initial.categoryId ?? expenseCategories.firstOrNull?.id;
      _linkTask = initial.taskId != null;
      _createNewTask = false;
      _amountController.text = (initial.amountMinor / 100.0).toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _newTaskController.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseMoneyToMinor(_amountController.text.trim());
    if (amount <= 0) {
      showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title:  Text(AppLocalizations.of(context)!.ftAmountMissing),
          content:  Text(AppLocalizations.of(context)!.ftAmountMissingDesc),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(),
              child:  Text(AppLocalizations.of(context)!.ftOk),
            ),
          ],
        ),
      );
      return;
    }

    final newTitle = _newTaskController.text.trim();
    Navigator.pop(
      context,
      _AddResult(
        amountMinor: amount,
        taskId: _linkTask && !_createNewTask ? _selectedTaskId : null,
        accountId: _selectedAccountId,
        categoryId: _selectedCategoryId,
        newTaskTitle: _linkTask && _createNewTask && newTitle.isNotEmpty
            ? newTitle
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final focus = context.read<FocusStore>();
    final finance = context.read<FinanceStore>();
    final tasks = focus.tasks;
    final accounts = finance.activeAccounts;
    final categories = finance.categories
        .where((c) => c.type == CategoryType.expense)
        .toList();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          widget.initial == null ? AppLocalizations.of(context)!.ftNewTitle : AppLocalizations.of(context)!.ftEditTitle,
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _save,
          child:  Text(AppLocalizations.of(context)!.ftSave),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            CupertinoFormSection.insetGrouped(
              header:  Text(AppLocalizations.of(context)!.ftAmountHeader),
              children: [
                CupertinoTextField(
                  controller: _amountController,
                  placeholder: AppLocalizations.of(context)!.ftAmountHint,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  padding: const EdgeInsets.all(12),
                ),
              ],
            ),
            CupertinoFormSection.insetGrouped(
              header:  Text(AppLocalizations.of(context)!.ftTaskHeader),
              children: [
                _SwitchRow(
                  label: AppLocalizations.of(context)!.ftLinkTask,
                  value: _linkTask,
                  onChanged: (v) => setState(() => _linkTask = v),
                ),
                if (_linkTask)
                  _SwitchRow(
                    label: AppLocalizations.of(context)!.ftCreateTask,
                    value: _createNewTask,
                    onChanged: (v) => setState(() => _createNewTask = v),
                  ),
                if (_linkTask && _createNewTask)
                  CupertinoTextField(
                    controller: _newTaskController,
                    placeholder: AppLocalizations.of(context)!.ftTaskNameHint,
                    padding: const EdgeInsets.all(12),
                  ),
                if (_linkTask && !_createNewTask && tasks.isNotEmpty)
                  SizedBox(
                    height: 150,
                    child: CupertinoPicker(
                      itemExtent: 34,
                      scrollController: FixedExtentScrollController(
                        initialItem: tasks
                            .indexWhere((t) => t.id == _selectedTaskId)
                            .clamp(0, tasks.length - 1),
                      ),
                      onSelectedItemChanged: (i) =>
                          _selectedTaskId = tasks[i].id,
                      children: [
                        for (final task in tasks)
                          Center(
                            child: Text(
                              task.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_linkTask && !_createNewTask && tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      AppLocalizations.of(context)!.ftNoTasks,
                      style: TextStyle(color: colors.secondaryLabel),
                    ),
                  ),
              ],
            ),
            CupertinoFormSection.insetGrouped(
              header:  Text(AppLocalizations.of(context)!.ftAccountCategoryHeader),
              children: [
                if (accounts.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: CupertinoPicker(
                      itemExtent: 32,
                      scrollController: FixedExtentScrollController(
                        initialItem: accounts
                            .indexWhere((a) => a.id == _selectedAccountId)
                            .clamp(0, accounts.length - 1),
                      ),
                      onSelectedItemChanged: (i) =>
                          _selectedAccountId = accounts[i].id,
                      children: [
                        for (final account in accounts)
                          Center(child: Text(account.name)),
                      ],
                    ),
                  )
                else
                   Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(AppLocalizations.of(context)!.ftNoActiveAccounts),
                  ),
                if (categories.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: CupertinoPicker(
                      itemExtent: 32,
                      scrollController: FixedExtentScrollController(
                        initialItem: categories
                            .indexWhere((c) => c.id == _selectedCategoryId)
                            .clamp(0, categories.length - 1),
                      ),
                      onSelectedItemChanged: (i) =>
                          _selectedCategoryId = categories[i].id,
                      children: [
                        for (final category in categories)
                          Center(child: Text(category.name)),
                      ],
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

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          CupertinoSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
