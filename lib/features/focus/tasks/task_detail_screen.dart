import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/category.dart';
import '../../../data/models/financial_task.dart';
import '../../../data/models/member.dart';
import '../../../data/models/subtask.dart';
import '../../../data/models/task.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/financial_task_repository.dart';
import '../../../state/finance_store.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import '../../../../l10n/app_localizations.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subtaskController = TextEditingController();
  final _tagInputController = TextEditingController();
  Timer? _titleDebounce;
  Timer? _descriptionDebounce;
  List<String> _tagIds = [];
  FinancialTask? _budget;
  FinancialTaskRepository? _budgetRepo;
  bool _budgetBusy = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    _titleController.text = task.title;
    _descriptionController.text = task.description;
    _tagIds = await store.tagIdsForTask(task.id);
    _budgetRepo ??= FinancialTaskRepository(context.read<Database>());
    _budget = await _budgetRepo!.findForTask(task.id);
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _titleDebounce?.cancel();
    _descriptionDebounce?.cancel();
    _titleController.dispose();
    _descriptionController.dispose();
    _subtaskController.dispose();
    _tagInputController.dispose();
    super.dispose();
  }

  Task? get _task => context.read<FocusStore>().taskById(widget.taskId);

  Future<void> _update(Task Function(Task task) change) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(change(task));
    if (mounted) setState(() {});
  }

  Future<void> _saveTitle(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    await _update((task) => task.copyWith(title: trimmed));
  }

  Future<void> _saveDescription(String value) async {
    await _update((task) => task.copyWith(description: value));
  }

  Future<void> _saveAndClose() async {
    FocusScope.of(context).unfocus();
    final title = _titleController.text.trim();
    await _saveTitle(title.isEmpty ? AppLocalizations.of(context)!.tdNewTask : title);
    await _saveDescription(_descriptionController.text);
    if (mounted) Navigator.of(context).pop();
  }

  /// Compact sheet used for every short text input of the screen.
  Future<String?> _showTextSheet({
    required String title,
    String initial = '',
    String? hint,
    String? prefixText,
    TextInputType? keyboardType,
    String? confirmLabel,
  }) {
    return showAppTextInput(
      context,
      title: title,
      initial: initial,
      hint: hint,
      prefixText: prefixText,
      keyboardType: keyboardType,
      confirmLabel: confirmLabel ?? AppLocalizations.of(context)!.tdDone,
    );
  }

  Future<void> _showPriorityPicker() async {
    final task = _task;
    if (task == null) return;
    final result = await showAppActionSheet<TaskPriority>(
      context,
      title: AppLocalizations.of(context)!.tdTaskPriority,
      options: TaskPriority.values,
      labelOf: (value) => value.label(context),
      selected: task.priority,
    );
    if (result == null) return;
    await _update((task) => task.copyWith(priority: result));
  }

  Future<void> _showStatusPicker() async {
    final task = _task;
    if (task == null) return;
    final result = await showAppActionSheet<TaskStatus>(
      context,
      title: AppLocalizations.of(context)!.tdTaskStatus,
      options: TaskStatus.values,
      labelOf: (value) => value.label(context),
      selected: task.status,
    );
    if (result == null || result == task.status) return;
    final store = context.read<FocusStore>();
    await store.moveTaskStatus(task.id, result);
    if (mounted) setState(() {});
  }

  Future<void> _pickProject() async {
    final store = context.read<FocusStore>();
    final task = _task;
    if (task == null) return;
    final projects = store.projects;
    final selected = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdTaskProject,
      options: ['none', ...projects.map((p) => p.id), 'new'],
      labelOf: (value) => switch (value) {
        'none' => AppLocalizations.of(context)!.tdNoProject,
        'new' => AppLocalizations.of(context)!.tdNewProject,
        _ => projects.firstWhere((p) => p.id == value).name,
      },
      selected: task.projectId,
    );
    if (selected == null) return;
    if (selected == 'none') {
      await _update((task) => task.copyWith(projectId: null));
      return;
    }
    if (selected == 'new') {
      if (!mounted) return;
      final name = await _showTextSheet(
        title: AppLocalizations.of(context)!.tdNewProject,
        hint: AppLocalizations.of(context)!.tdNewProjectHint,
        confirmLabel: AppLocalizations.of(context)!.tdCreate,
      );
      if (name == null || name.isEmpty) return;
      if (!mounted) return;
      if (!await Limits.project(context)) return;
      if (!mounted) return;
      final project = await store.createProject(name);
      await _update((task) => task.copyWith(projectId: project.id));
      return;
    }
    await _update((task) => task.copyWith(projectId: selected));
  }

  Future<void> _pickMember() async {
    final members = context
        .read<FinanceStore>()
        .members
        .where((m) => m.deletedAt == null)
        .toList();
    final task = _task;
    if (task == null) return;
    final selected = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdTaskAssignee,
      options: ['none', ...members.map((m) => m.id)],
      labelOf: (value) => value == 'none'
          ? AppLocalizations.of(context)!.tdNoAssignee
          : members.firstWhere((m) => m.id == value).name,
      selected: task.memberId,
    );
    if (selected == null) return;
    await _update(
      (task) => task.copyWith(memberId: selected == 'none' ? null : selected),
    );
  }

  /// Сводка участников события для строки «Участники».
  String _membersLabel() {
    final members = context
        .read<FinanceStore>()
        .members
        .where((m) => m.deletedAt == null)
        .toList();
    final ids = context.read<FocusStore>().taskMemberIdsForTask(widget.taskId);
    if (ids.isEmpty) return AppLocalizations.of(context)!.tdParticipantsSummary;
    final names = <String>[
      for (final member in members)
        if (ids.contains(member.id)) member.name,
    ];
    return names.isEmpty ? AppLocalizations.of(context)!.tdParticipantsSummary : names.join(', ');
  }

  /// Выбор участников события: чек-лист с подтверждением.
  Future<void> _pickMembers() async {
    final members = context
        .read<FinanceStore>()
        .members
        .where((m) => m.deletedAt == null)
        .toList();
    if (members.isEmpty) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.tdNoParticipants,
        message: AppLocalizations.of(context)!.tdAddPeopleFirst,
      );
      return;
    }
    final store = context.read<FocusStore>();
    final selected = <String>{
      ...store.taskMemberIdsForTask(widget.taskId),
    };
    final result = await showCupertinoModalPopup<Set<String>>(
      context: context,
      builder: (sheetContext) => _MembersPickerSheet(
        members: members,
        initial: selected,
      ),
    );
    if (result == null) return;
    await store.setTaskMembers(widget.taskId, result.toList());
    if (mounted) setState(() {});
  }

  Future<void> _pickDeadline() async {
    final task = _task;
    if (task == null) return;
    final now = DateTime.now();
    final hasDeadline = task.deadlineAt != null;
    final choice = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdDeadlineTitle,
      options: ['today', 'tomorrow', 'week', 'custom', if (hasDeadline) 'clear'],
      labelOf: (value) => switch (value) {
        'today' => AppLocalizations.of(context)!.tdToday,
        'tomorrow' => AppLocalizations.of(context)!.tdTomorrow,
        'week' => AppLocalizations.of(context)!.tdWeek,
        'clear' => AppLocalizations.of(context)!.tdClearDeadline,
        _ => AppLocalizations.of(context)!.tdPickDateTime,
      },
      selected: null,
    );
    if (choice == null) return;

    if (choice == 'clear') {
      await _update((task) => task.copyWith(deadlineAt: null));
      return;
    }

    DateTime? picked;
    if (choice == 'today') {
      picked = DateTime(now.year, now.month, now.day, 19);
    } else if (choice == 'tomorrow') {
      final day = now.add(const Duration(days: 1));
      picked = DateTime(day.year, day.month, day.day, 19);
    } else if (choice == 'week') {
      final day = now.add(const Duration(days: 7));
      picked = DateTime(day.year, day.month, day.day, 19);
    } else {
      if (!mounted) return;
      picked = await showAppDatePicker(
        context,
        title: AppLocalizations.of(context)!.tdDeadlineTitle,
        initial: task.deadlineAt ?? now.add(const Duration(days: 1)),
        mode: CupertinoDatePickerMode.dateAndTime,
      );
    }
    if (picked == null) return;
    await _update((task) => task.copyWith(deadlineAt: picked));
  }

  Future<void> _editDuration() async {
    final task = _task;
    if (task == null) return;
    final result = await _showTextSheet(
      title: AppLocalizations.of(context)!.tdDuration,
      initial: task.durationMinutes?.toString() ?? '',
      hint: AppLocalizations.of(context)!.tdDurationHint,
      keyboardType: TextInputType.number,
    );
    if (result == null) return;
    if (result.isEmpty) {
      await _update((task) => task.copyWith(durationMinutes: null));
      return;
    }
    final value = int.tryParse(result);
    if (value == null) return;
    await _update((task) => task.copyWith(durationMinutes: value));
  }

  Future<void> _changeRepeat() async {
    final task = _task;
    if (task == null) return;
    final store = context.read<FocusStore>();

    final preset = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdRepeatSection,
      options: const [
        'none',
        'daily',
        'weekly',
        'monthly',
        'yearly',
        'weekdays',
        'custom',
      ],
      labelOf: (value) => switch (value) {
        'none' => AppLocalizations.of(context)!.tdNone,
        'daily' => AppLocalizations.of(context)!.tdDaily,
        'weekly' => AppLocalizations.of(context)!.tdWeekly,
        'monthly' => AppLocalizations.of(context)!.tdMonthly,
        'yearly' => AppLocalizations.of(context)!.tdYearly,
        'weekdays' => AppLocalizations.of(context)!.tdWeekdays,
        _ => AppLocalizations.of(context)!.tdEveryNDays,
      },
      selected: task.repeat?.type.name,
    );
    if (preset == null) return;

    RepeatRule? rule;
    if (preset == 'none') {
      rule = null;
    } else if (preset == 'custom') {
      if (!mounted) return;
      final raw = await _showTextSheet(
        title: AppLocalizations.of(context)!.tdEveryNDays,
        initial: (task.repeat?.interval ?? 1).toString(),
        hint: AppLocalizations.of(context)!.tdDaysHint,
        keyboardType: TextInputType.number,
      );
      if (raw == null) return;
      final value = int.tryParse(raw);
      if (value == null || value < 1) return;
      rule = RepeatRule(type: RepeatType.everyNDays, interval: value);
    } else {
      final type = RepeatType.values.firstWhere((t) => t.name == preset);
      rule = RepeatRule(
        type: type,
        weekdays: type == RepeatType.weekdays
            ? const [1, 2, 3, 4, 5]
            : const [],
      );
    }

    if (rule != null) {
      if (!mounted) return;
      final trigger = await showAppActionSheet<RepeatTrigger>(
        context,
        title: AppLocalizations.of(context)!.tdRepeatMode,
        options: RepeatTrigger.values,
        labelOf: (value) => switch (value) {
          RepeatTrigger.schedule => AppLocalizations.of(context)!.tdBySchedule,
          RepeatTrigger.afterCompletion => AppLocalizations.of(context)!.tdAfterCompletion,
        },
        selected: rule.trigger,
      );
      if (trigger == null) return;
      rule = rule.copyWith(trigger: trigger);

      if (!mounted) return;
      final ending = await showAppActionSheet<String>(
        context,
        title: AppLocalizations.of(context)!.tdEnd,
        options: const ['never', 'date', 'count'],
        labelOf: (value) => switch (value) {
          'date' => AppLocalizations.of(context)!.tdEndDate,
          'count' => AppLocalizations.of(context)!.tdEndCount,
          _ => AppLocalizations.of(context)!.tdNever,
        },
        selected: 'never',
      );
      if (ending == null) return;

      if (ending == 'date') {
        if (!mounted) return;
        final base =
            task.deadlineAt ?? DateTime.now().add(const Duration(days: 30));
        final date = await showAppDatePicker(
          context,
          title: AppLocalizations.of(context)!.tdRepeatUntil,
          initial: base,
        );
        if (date == null) return;
        rule = rule.copyWith(endAt: date);
      } else if (ending == 'count') {
        if (!mounted) return;
        final raw = await _showTextSheet(
          title: AppLocalizations.of(context)!.tdRepeatCount,
          initial: (rule.endCount ?? 10).toString(),
          hint: AppLocalizations.of(context)!.tdCountHint,
          keyboardType: TextInputType.number,
        );
        if (raw == null) return;
        final value = int.tryParse(raw);
        if (value == null || value < 1) return;
        rule = rule.copyWith(endCount: value);
      }
    }

    await store.updateTask(task.copyWith(repeat: rule));
    if (mounted) setState(() {});
  }

  Future<void> _addReminder() async {
    final task = _task;
    if (task == null) return;
    final store = context.read<FocusStore>();
    final deadline = task.deadlineAt;
    final presets = <String>[
      if (deadline != null) ...[
        'at',
        '5',
        '15',
        '30',
        '60',
        '1440',
      ],
      'custom',
    ];
    final preset = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdReminder,
      options: presets,
      labelOf: (value) => switch (value) {
        'at' => AppLocalizations.of(context)!.tdAtDue,
        '5' => AppLocalizations.of(context)!.td5Min,
        '15' => AppLocalizations.of(context)!.td15Min,
        '30' => AppLocalizations.of(context)!.td30Min,
        '60' => AppLocalizations.of(context)!.td1Hour,
        '1440' => AppLocalizations.of(context)!.td1Day,
        _ => AppLocalizations.of(context)!.tdCustomReminder,
      },
    );
    if (preset == null) return;

    DateTime? trigger;
    if (preset == 'custom') {
      if (!mounted) return;
      trigger = await showAppDatePicker(
        context,
        title: AppLocalizations.of(context)!.tdRemindAt,
        initial: deadline ?? DateTime.now().add(const Duration(hours: 1)),
        mode: CupertinoDatePickerMode.dateAndTime,
      );
    } else if (deadline != null) {
      final minutes = int.tryParse(preset);
      trigger = minutes == null
          ? deadline
          : deadline.subtract(Duration(minutes: minutes));
    }
    if (trigger == null) return;
    if (!mounted) return;
    if (!await Limits.reminder(context)) return;
    if (!mounted) return;
    await store.addTaskReminder(
      taskId: task.id,
      triggerAt: trigger,
      kind: preset,
    );
    if (mounted) setState(() {});
  }

  Future<void> _snoozeReminder(String reminderId) async {
    final store = context.read<FocusStore>();
    final choice = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdSnooze,
      options: const ['10', '60', 'evening', 'tomorrow'],
      labelOf: (value) => switch (value) {
        '10' => AppLocalizations.of(context)!.td10Min,
        '60' => AppLocalizations.of(context)!.td1HourSnooze,
        'evening' => AppLocalizations.of(context)!.tdEvening,
        _ => AppLocalizations.of(context)!.tdTomorrowMorning,
      },
    );
    if (choice == null) return;
    final duration = switch (choice) {
      '10' => const Duration(minutes: 10),
      '60' => const Duration(hours: 1),
      'evening' => _untilEvening(),
      'tomorrow' => _untilTomorrowMorning(),
      _ => const Duration(minutes: 10),
    };
    await store.snoozeReminder(reminderId, duration);
    if (mounted) setState(() {});
  }

  Duration _untilEvening() {
    final now = DateTime.now();
    final evening = DateTime(now.year, now.month, now.day, 19, 0);
    if (evening.isAfter(now)) return evening.difference(now);
    return evening.add(const Duration(days: 1)).difference(now);
  }

  Duration _untilTomorrowMorning() {
    final now = DateTime.now();
    final morning = DateTime(now.year, now.month, now.day + 1, 9, 0);
    return morning.difference(now);
  }

  Future<void> _addSubtask() async {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    await context.read<FocusStore>().addSubtask(widget.taskId, text);
    _subtaskController.clear();
    if (mounted) setState(() {});
  }

  Future<void> _renameSubtask(Subtask subtask) async {
    final result = await _showTextSheet(
      title: AppLocalizations.of(context)!.tdSubtask,
      initial: subtask.title,
      hint: AppLocalizations.of(context)!.tdSubtaskHint,
    );
    if (result == null || result.isEmpty || result == subtask.title) return;
    if (!mounted) return;
    await context.read<FocusStore>().renameSubtask(subtask.id, result);
    if (mounted) setState(() {});
  }

  Future<void> _subtaskActions(Subtask subtask) async {
    final store = context.read<FocusStore>();
    final action = await showAppActionSheet<String>(
      context,
      title: subtask.title,
      options: const ['rename', 'up', 'down', 'delete'],
      labelOf: (value) => switch (value) {
        'rename' => AppLocalizations.of(context)!.tdRename,
        'up' => AppLocalizations.of(context)!.tdMoveUp,
        'down' => AppLocalizations.of(context)!.tdMoveDown,
        _ => AppLocalizations.of(context)!.tdDeleteSubtask,
      },
    );
    if (action == null) return;
    switch (action) {
      case 'rename':
        await _renameSubtask(subtask);
        return;
      case 'up':
        await store.moveSubtask(subtask.id, -1);
      case 'down':
        await store.moveSubtask(subtask.id, 1);
      case 'delete':
        await store.deleteSubtask(subtask.id);
    }
    if (mounted) setState(() {});
  }

  Future<void> _createTag() async {
    final store = context.read<FocusStore>();
    final name = await _showTextSheet(
      title: AppLocalizations.of(context)!.tdNewTag,
      hint: AppLocalizations.of(context)!.tdNewTagHint,
      confirmLabel: AppLocalizations.of(context)!.tdCreate,
    );
    if (name == null || name.isEmpty) return;
    final tag = await store.createTag(name);
    if (!_tagIds.contains(tag.id)) {
      final updated = [..._tagIds, tag.id];
      _tagIds = updated;
      await store.setTaskTags(widget.taskId, updated);
    }
    if (mounted) setState(() {});
  }

  Future<void> _addTagFromInput() async {
    final name = _tagInputController.text.trim();
    if (name.isEmpty) return;
    final store = context.read<FocusStore>();
    final tag = await store.createTag(name);
    if (!_tagIds.contains(tag.id)) {
      final updated = [..._tagIds, tag.id];
      _tagIds = updated;
      await store.setTaskTags(widget.taskId, updated);
    }
    _tagInputController.clear();
    if (mounted) setState(() {});
  }

  void _toggleTag(String tagId) {
    final updated = _tagIds.contains(tagId)
        ? _tagIds.where((id) => id != tagId).toList()
        : [..._tagIds, tagId];
    _tagIds = updated;
    context.read<FocusStore>().setTaskTags(widget.taskId, updated);
    setState(() {});
  }

  Future<void> _delete() async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.tdDeleteTaskQ,
      message: AppLocalizations.of(context)!.tdDeleteTaskDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.tdDelete,
    );
    if (!ok) return;
    await store.deleteTask(widget.taskId);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _archiveTask() async {
    final store = context.read<FocusStore>();
    await store.archiveTask(widget.taskId, true);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _duplicate(Task task) async {
    if (!await Limits.task(context)) return;
    if (!mounted) return;
    final store = context.read<FocusStore>();
    final newTask = await store.createTask(
      title: '${task.title} (копия)',
      projectId: task.projectId,
      memberId: task.memberId,
      priority: task.priority,
      deadlineAt: task.deadlineAt,
      description: task.description,
    );
    await store.updateTask(
      newTask.copyWith(
        durationMinutes: task.durationMinutes,
        repeat: task.repeat,
      ),
    );
    for (final subtask in store.subtasks.where((s) => s.taskId == task.id)) {
      await store.addSubtask(newTask.id, subtask.title);
    }
    final tagIds = store.taskTagIdsForTask(task.id);
    if (tagIds.isNotEmpty) {
      await store.setTaskTags(newTask.id, List<String>.from(tagIds));
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute(
        builder: (_) => TaskDetailScreen(taskId: newTask.id),
      ),
    );
  }

  Future<void> _editBudget() async {
    _budgetRepo ??= FinancialTaskRepository(context.read<Database>());
    final existing = _budget;
    final result = await _showTextSheet(
      title: existing == null ? AppLocalizations.of(context)!.tdTaskBudget : AppLocalizations.of(context)!.tdChangeBudget,
      initial: existing == null
          ? ''
          : (existing.amountMinor / 100.0).toStringAsFixed(2),
      hint: AppLocalizations.of(context)!.tdBudgetHint,
      prefixText: '₽',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
    if (result == null) return;
    final amount = parseMoneyToMinor(result);
    if (amount <= 0) return;
    if (!mounted) return;
    final now = DateTime.now();
    if (existing == null) {
      await _budgetRepo!.save(
        FinancialTask(
          id: newId(),
          taskId: widget.taskId,
          amountMinor: amount,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      await _budgetRepo!.save(
        existing.copyWith(amountMinor: amount, updatedAt: now),
      );
    }
    await _reloadBudget();
  }

  Future<void> _reloadBudget() async {
    _budgetRepo ??= FinancialTaskRepository(context.read<Database>());
    final budget = await _budgetRepo!.findForTask(widget.taskId);
    if (!mounted) return;
    setState(() => _budget = budget);
  }

  Future<void> _deleteBudget() async {
    final budget = _budget;
    if (budget == null) return;
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.tdDeleteBudgetQ,
      message: AppLocalizations.of(context)!.tdDeleteBudgetDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.tdDelete,
    );
    if (!ok) return;
    final finance = context.read<FinanceStore>();
    if (budget.transactionId != null) {
      await finance.deleteTransaction(budget.transactionId!);
    }
    await _budgetRepo!.softDelete(budget.id);
    await _reloadBudget();
  }

  Future<void> _toggleBudgetPaid(bool value) async {
    final budget = _budget;
    if (budget == null || _budgetBusy) return;
    setState(() => _budgetBusy = true);
    try {
      final finance = context.read<FinanceStore>();
      final now = DateTime.now();
      if (!value) {
        if (budget.transactionId != null) {
          await finance.deleteTransaction(budget.transactionId!);
        }
        await _budgetRepo!.save(
          budget.copyWith(
            isPaid: false,
            transactionId: null,
            updatedAt: now,
          ),
        );
        await _reloadBudget();
        return;
      }
      final accountId =
          budget.accountId ?? finance.activeAccounts.firstOrNull?.id;
      if (accountId == null) {
        if (!mounted) return;
        await showAppAlert(
          context,
          title: AppLocalizations.of(context)!.tdNoAccount,
          message: AppLocalizations.of(context)!.tdCreateAccountFirst,
        );
        return;
      }
      final categoryId =
          budget.categoryId ??
          finance.categories
              .where((c) => c.type == CategoryType.expense)
              .firstOrNull
              ?.id;
      final store = context.read<FocusStore>();
      final title = store.taskById(widget.taskId)?.title ?? AppLocalizations.of(context)!.tdTaskLabel;
      final transactionId = newId();
      await finance.addTransaction(
        FinanceTransaction(
          id: transactionId,
          type: TransactionType.expense,
          amountMinor: budget.amountMinor,
          accountId: accountId,
          categoryId: categoryId,
          date: now,
          note: 'Бюджет задачи: $title',
          tags: const ['budget-task'],
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _budgetRepo!.save(
        budget.copyWith(
          isPaid: true,
          transactionId: transactionId,
          accountId: accountId,
          categoryId: categoryId,
          updatedAt: now,
        ),
      );
      await _reloadBudget();
    } finally {
      if (mounted) setState(() => _budgetBusy = false);
    }
  }

  String _formatDeadline(Task task) {
    final deadline = task.deadlineAt;
    if (deadline == null) return AppLocalizations.of(context)!.tdNoDeadline;
    if (task.allDay) return formatFullDate(deadline);
    return DateFormat('d MMM, HH:mm', 'ru').format(deadline);
  }

  String _formatNextOccurrence(FocusStore store, Task task) {
    final next = store.nextRepeatOccurrence(task);
    if (next == null) return '—';
    return DateFormat('d MMM yyyy, HH:mm', 'ru').format(next);
  }

  String _repeatEndLabel(RepeatRule rule) {
    if (rule.endAt != null) {
      final date = rule.endAt!.toLocal();
      return 'до ${date.day}.${date.month}.${date.year}';
    }
    if (rule.endCount != null && rule.endCount! > 0) {
      return '${rule.occurrence.clamp(1, rule.endCount!)}/${rule.endCount} повторов';
    }
    return AppLocalizations.of(context)!.tdRepeatInfinite;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final task = store.taskById(widget.taskId);

    if (task == null || !_loaded) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar: CupertinoNavigationBar(
          middle: Text(task?.title ?? AppLocalizations.of(context)!.tdTaskLabel, maxLines: 1),
          backgroundColor: colors.bar,
          border: null,
        ),
        child: const Center(child: CupertinoActivityIndicator()),
      );
    }

    final project = store.projectById(task.projectId);
    final member = context
        .read<FinanceStore>()
        .members
        .where((m) => m.id == task.memberId)
        .firstOrNull;
    final subtasks = store.subtasksForTask(task.id);
    final doneCount = subtasks.where((s) => s.done).length;
    final reminders = store.remindersForTask(task.id);
    final repeat = task.repeat;
    final childRestricted = _isChildRestricted(context) || (member?.isChild ?? false);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          task.title.trim().isEmpty ? AppLocalizations.of(context)!.tdTaskLabel : task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: colors.bar,
        border: null,
        trailing: Semantics(
          label: AppLocalizations.of(context)!.tdDone,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _saveAndClose,
            child: Text(
              AppLocalizations.of(context)!.tdDone,
              style: TextStyle(
                fontSize: AppText.headline,
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.tdTaskNameHint,
                  maxLines: 2,
                  autofocus: task.title.trim().isEmpty,
                  textInputAction: TextInputAction.done,
                  semanticLabel: AppLocalizations.of(context)!.tdTaskNameLabel,
                  onChanged: (value) {
                    _titleDebounce?.cancel();
                    _titleDebounce = Timer(
                      const Duration(milliseconds: 500),
                      () => _saveTitle(value),
                    );
                  },
                  onSubmitted: (value) => _saveTitle(value),
                ),
                const SizedBox(height: AppSpacing.lg),

                AppSection(
                  title: AppLocalizations.of(context)!.tdTaskLabel,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdType,
                      icon: task.isEvent
                          ? CupertinoIcons.calendar
                          : CupertinoIcons.checkmark_square,
                      iconColor: task.isEvent
                          ? colors.purple
                          : colors.accent,
                      showChevron: false,
                      trailing: AppSegmented<TaskKind>(
                        values: TaskKind.values,
                        selected: task.kind,
                        labelOf: (kind) => kind.label(context),
                        onChanged: (kind) => _update(
                          (task) => task.copyWith(kind: kind),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdTaskStatus,
                      icon: CupertinoIcons.circle_grid_hex,
                      iconColor: colors.accent,
                      trailing: Text(
                        task.status.label(context),
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _showStatusPicker,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdTaskPriority,
                      icon: CupertinoIcons.flag,
                      iconColor: _priorityColor(task.priority, colors),
                      trailing: Text(
                        task.priority.label(context),
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _showPriorityPicker,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdTaskProject,
                      icon: CupertinoIcons.folder,
                      iconColor: project == null
                          ? colors.secondaryLabel
                          : colorFromHex(project.colorHex),
                      trailing: Text(
                        project?.name ?? AppLocalizations.of(context)!.tdNoProject,
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _pickProject,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdTaskAssignee,
                      icon: CupertinoIcons.person,
                      iconColor: member == null
                          ? colors.secondaryLabel
                          : Color(member.color),
                      trailing: Text(
                        member?.name ?? AppLocalizations.of(context)!.tdUnassigned,
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _pickMember,
                    ),
                    if (task.isEvent)
                      AppListTile(
                        title: AppLocalizations.of(context)!.tdParticipants,
                        icon: CupertinoIcons.person_2,
                        iconColor: colors.purple,
                        info: _membersLabel(),
                        onTap: _pickMembers,
                      ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdDeadlineTitle,
                      icon: CupertinoIcons.calendar,
                      iconColor: task.deadlineAt == null
                          ? colors.secondaryLabel
                          : colors.orange,
                      showChevron: false,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatDeadline(task),
                            style: TextStyle(
                              fontSize: AppText.body,
                              color: colors.secondaryLabel,
                            ),
                          ),
                          if (task.deadlineAt != null)
                            Semantics(
                              label: AppLocalizations.of(context)!.tdRemoveDeadline,
                              button: true,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 44),
                                onPressed: () => _update(
                                  (task) => task.copyWith(deadlineAt: null),
                                ),
                                child: Icon(
                                  CupertinoIcons.xmark_circle_fill,
                                  size: 17,
                                  color: colors.tertiaryLabel,
                                ),
                              ),
                            ),
                        ],
                      ),
                      onTap: _pickDeadline,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdAllDay,
                      icon: CupertinoIcons.clock,
                      showChevron: false,
                      onTap: () => _update(
                        (task) => task.copyWith(allDay: !task.allDay),
                      ),
                      trailing: CupertinoSwitch(
                        value: task.allDay,
                        onChanged: (value) =>
                            _update((task) => task.copyWith(allDay: value)),
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdDuration,
                      icon: CupertinoIcons.timer,
                      trailing: Text(
                        task.durationMinutes == null
                            ? AppLocalizations.of(context)!.tdNoBudget
                            : formatMinutes(context, task.durationMinutes!),
                        style: TextStyle(
                          fontSize: AppText.body,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      onTap: _editDuration,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdPinned,
                      icon: CupertinoIcons.pin,
                      showChevron: false,
                      onTap: () => _update(
                        (task) => task.copyWith(pinned: !task.pinned),
                      ),
                      trailing: CupertinoSwitch(
                        value: task.pinned,
                        onChanged: (value) =>
                            _update((task) => task.copyWith(pinned: value)),
                      ),
                    ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdSubtasks,
                  trailing: subtasks.isEmpty
                      ? null
                      : Text(
                          '$doneCount из ${subtasks.length}',
                          style: TextStyle(
                            fontSize: AppText.footnote,
                            color: colors.secondaryLabel,
                          ),
                        ),
                  children: [
                    for (final subtask in subtasks)
                      AppListTile(
                        leading: Semantics(
                          label: subtask.title,
                          checked: subtask.done,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(44, 44),
                            onPressed: () async {
                              await store.toggleSubtask(subtask.id);
                              if (mounted) setState(() {});
                            },
                            child: Icon(
                              subtask.done
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              size: 22,
                              color: subtask.done
                                  ? colors.green
                                  : colors.tertiaryLabel,
                            ),
                          ),
                        ),
                        title: subtask.title,
                        showChevron: false,
                        onTap: () => _renameSubtask(subtask),
                        trailing: Semantics(
                          label: AppLocalizations.of(context)!.tdSubtaskActions,
                          button: true,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(44, 44),
                            onPressed: () => _subtaskActions(subtask),
                            child: Icon(
                              CupertinoIcons.ellipsis,
                              size: 17,
                              color: colors.tertiaryLabel,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppField(
                        controller: _subtaskController,
                        hint: AppLocalizations.of(context)!.tdAddSubtask,
                        icon: CupertinoIcons.plus_circle,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addSubtask(),
                        suffix: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(32, 32),
                          onPressed: _addSubtask,
                          child: Icon(
                            CupertinoIcons.arrow_up_circle_fill,
                            size: 20,
                            color: colors.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdDescription,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppField(
                        controller: _descriptionController,
                        hint: AppLocalizations.of(context)!.tdDescriptionHint,
                        maxLines: 5,
                        semanticLabel: AppLocalizations.of(context)!.tdDescriptionLabel,
                        onChanged: (value) {
                          _descriptionDebounce?.cancel();
                          _descriptionDebounce = Timer(
                            const Duration(milliseconds: 500),
                            () => _saveDescription(value),
                          );
                        },
                        onSubmitted: _saveDescription,
                      ),
                    ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdTags,
                  compact: true,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppField(
                            controller: _tagInputController,
                            hint: AppLocalizations.of(context)!.tdTagSearch,
                            icon: CupertinoIcons.tag,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _addTagFromInput(),
                            suffix: CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(32, 32),
                              onPressed: _addTagFromInput,
                              child: Icon(
                                CupertinoIcons.add,
                                size: 18,
                                color: colors.accent,
                              ),
                            ),
                          ),
                          if (_tagInputController.text.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final tag in store.tags.where(
                                  (tag) => tag.name.toLowerCase().contains(
                                    _tagInputController.text
                                        .trim()
                                        .toLowerCase(),
                                  ),
                                ))
                                  AppChip(
                                    label: tag.name,
                                    color: colorFromHex(tag.colorHex),
                                    selected: _tagIds.contains(tag.id),
                                    onTap: () => _toggleTag(tag.id),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final tag in store.tags)
                                AppChip(
                                  label: tag.name,
                                  color: colorFromHex(tag.colorHex),
                                  selected: _tagIds.contains(tag.id),
                                  onTap: () => _toggleTag(tag.id),
                                ),
                              AppChip(
                                label: AppLocalizations.of(context)!.tdAddTag,
                                icon: CupertinoIcons.add,
                                onTap: _createTag,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdBudget,
                  children: [
                    AppListTile(
                      title: _budget == null
                          ? AppLocalizations.of(context)!.tdNoBudget
                          : formatMoney(_budget!.amountMinor),
                      subtitle: _budget == null
                          ? AppLocalizations.of(context)!.tdWillEnterBudget
                          : (_budget!.isPaid
                                ? AppLocalizations.of(context)!.tdPaid
                                : AppLocalizations.of(context)!.tdUnpaid),
                      icon: CupertinoIcons.money_rubl_circle,
                      iconColor: _budget == null
                          ? colors.secondaryLabel
                          : (_budget!.isPaid ? colors.green : colors.orange),
                      showChevron: false,
                      onTap: _editBudget,
                      trailing: _budget == null
                          ? null
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CupertinoSwitch(
                                  value: _budget!.isPaid,
                                  onChanged: _budgetBusy
                                      ? null
                                      : _toggleBudgetPaid,
                                ),
                                Semantics(
                                  label: AppLocalizations.of(context)!.tdRemoveBudget,
                                  button: true,
                                  child: CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(44, 44),
                                    onPressed: _deleteBudget,
                                    child: Icon(
                                      CupertinoIcons.trash,
                                      size: 17,
                                      color: colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdRepeatSection,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdRepeatLabel,
                      icon: CupertinoIcons.repeat,
                      iconColor: repeat == null
                          ? colors.secondaryLabel
                          : colors.accent,
                      subtitle: repeat == null
                          ? AppLocalizations.of(context)!.tdNone
                          : '${repeat.type.label}'
                                '${repeat.trigger == RepeatTrigger.afterCompletion ? ' после выполнения' : ''}'
                                ' · ${_repeatEndLabel(repeat)}',
                      onTap: _changeRepeat,
                    ),
                    if (repeat != null)
                      AppListTile(
                        title: AppLocalizations.of(context)!.tdNextRepeat,
                        icon: CupertinoIcons.arrow_2_circlepath,
                        iconColor: colors.secondaryLabel,
                        showChevron: false,
                        trailing: Text(
                          _formatNextOccurrence(store, task),
                          style: TextStyle(
                            fontSize: AppText.body,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ),
                    if (repeat != null)
                      AppListTile(
                        title: AppLocalizations.of(context)!.tdSkipRepeat,
                        icon: CupertinoIcons.forward_end,
                        iconColor: colors.secondaryLabel,
                        showChevron: false,
                        onTap: () async {
                          await store.skipTaskOccurrence(task.id);
                          if (mounted) setState(() {});
                        },
                      ),
                  ],
                ),

                AppSection(
                  title: AppLocalizations.of(context)!.tdReminders,
                  children: [
                    for (final reminder in reminders)
                      AppListTile(
                        title: DateFormat(
                          'd MMM, HH:mm',
                          'ru',
                        ).format(reminder.triggerAt),
                        icon: CupertinoIcons.bell,
                        iconColor: colors.accent,
                        showChevron: false,
                        onTap: () => _snoozeReminder(reminder.id),
                        trailing: Semantics(
                          label: AppLocalizations.of(context)!.tdRemoveReminder,
                          button: true,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(44, 44),
                            onPressed: () async {
                              await store.deleteTaskReminder(reminder.id);
                              if (mounted) setState(() {});
                            },
                            child: Icon(
                              CupertinoIcons.trash,
                              size: 17,
                              color: colors.red,
                            ),
                          ),
                        ),
                      ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.tdAddReminder,
                      icon: CupertinoIcons.bell,
                      dense: true,
                      showChevron: false,
                      onTap: _addReminder,
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: AppLocalizations.of(context)!.tdSave,
                  icon: CupertinoIcons.checkmark,
                  onPressed: _saveAndClose,
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: AppLocalizations.of(context)!.tdDuplicate,
                  icon: CupertinoIcons.doc_on_doc,
                  onPressed: () => _duplicate(task),
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: AppLocalizations.of(context)!.tdArchive,
                  icon: CupertinoIcons.archivebox,
                  onPressed: _archiveTask,
                ),
                if (!childRestricted) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SecondaryButton(
                    label: AppLocalizations.of(context)!.tdDelete,
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onPressed: _delete,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _priorityColor(TaskPriority priority, AppColors colors) {
    return switch (priority) {
      TaskPriority.low => colors.secondaryLabel,
      TaskPriority.medium => colors.accent,
      TaskPriority.high => colors.orange,
      TaskPriority.urgent => colors.red,
    };
  }
}

bool _isChildRestricted(BuildContext context) {
  try {
    final store = context.read<FinanceStore>();
    final active = store.members.where((m) => m.deletedAt == null).toList();
    if (active.isEmpty) return false;
    return active.every((m) => m.isChild);
  } catch (_) {
    return false;
  }
}

/// Чек-лист участников события: галочки + «Готово».
class _MembersPickerSheet extends StatefulWidget {
  const _MembersPickerSheet({required this.members, required this.initial});

  final List<Member> members;
  final Set<String> initial;

  @override
  State<_MembersPickerSheet> createState() => _MembersPickerSheetState();
}

class _MembersPickerSheetState extends State<_MembersPickerSheet> {
  late final Set<String> _selected = <String>{...widget.initial};

  @override
  Widget build(BuildContext context) {
    final colors = AppColors(CupertinoTheme.brightnessOf(context));
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.tdParticipants,
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: colors.label,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  onPressed: () => Navigator.of(context).pop(_selected),
                  child: Text(
                    AppLocalizations.of(context)!.tdDone,
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final member in widget.members)
            AppListTile(
              title: member.name,
              icon: CupertinoIcons.person,
              iconColor: Color(member.color),
              showChevron: false,
              trailing: CupertinoSwitch(
                value: _selected.contains(member.id),
                onChanged: (value) => setState(() {
                  if (value) {
                    _selected.add(member.id);
                  } else {
                    _selected.remove(member.id);
                  }
                }),
              ),
              onTap: () => setState(() {
                if (_selected.contains(member.id)) {
                  _selected.remove(member.id);
                } else {
                  _selected.add(member.id);
                }
              }),
            ),
        ],
      ),
    );
  }
}
