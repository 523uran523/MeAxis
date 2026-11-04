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
import '../../../data/models/task.dart';
import '../../../data/models/subtask.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/financial_task_repository.dart';
import '../../../state/focus_store.dart';
import '../../../state/finance_store.dart';
import '../../licensing/limit_checks.dart';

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
  final _durationController = TextEditingController();
  bool _advancedOpen = false;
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
    _durationController.text = task.durationMinutes?.toString() ?? '';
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
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _saveTitle(String value) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    await store.updateTask(task.copyWith(title: trimmed));
  }

  Future<void> _saveDescription(String value) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(description: value));
  }

  Future<void> _saveAndClose() async {
    FocusScope.of(context).unfocus();
    final title = _titleController.text.trim();
    await _saveTitle(title.isEmpty ? 'Новая задача' : title);
    await _saveDescription(_descriptionController.text);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _changePriority(TaskPriority priority) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(priority: priority));
    if (mounted) setState(() {});
  }

  Future<void> _showPriorityPicker() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;

    final result = await showCupertinoModalPopup<TaskPriority?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Приоритет'),
        actions: TaskPriority.values.map((p) {
          final selected = p == task.priority;
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(p),
            isDefaultAction: selected,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(
                    CupertinoIcons.checkmark,
                    size: 16,
                    color: mc.colors.accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(p.label),
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          child: const Text('Отмена'),
        ),
      ),
    );

    if (result != null) {
      await _changePriority(result);
    }
  }

  Future<void> _changeProject(String? projectId) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(projectId: projectId));
    if (mounted) setState(() {});
  }

  Future<void> _pickDeadline() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    DateTime selected =
        task.deadlineAt ?? DateTime.now().add(const Duration(days: 1));
    final result = await showCupertinoModalPopup<DateTime?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (modalContext) {
        DateTime picked = selected;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final now = DateTime.now();
            return Container(
              height: 360,
              color: modalContext.colors.card,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        child: const Text(
                          '\u041e\u0442\u043c\u0435\u043d\u0430',
                        ),
                        onPressed: () => Navigator.of(modalContext).pop(),
                      ),
                      CupertinoButton(
                        child: const Text(
                          '\u0413\u043e\u0442\u043e\u0432\u043e',
                        ),
                        onPressed: () => Navigator.of(modalContext).pop(picked),
                      ),
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: () => setModalState(
                            () => picked = DateTime(
                              now.year,
                              now.month,
                              now.day,
                              19,
                              0,
                            ),
                          ),
                          child: const Text(
                            '\u0421\u0435\u0433\u043e\u0434\u043d\u044f',
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: () {
                            final t = now.add(const Duration(days: 1));
                            setModalState(
                              () => picked = DateTime(
                                t.year,
                                t.month,
                                t.day,
                                19,
                                0,
                              ),
                            );
                          },
                          child: const Text(
                            '\u0417\u0430\u0432\u0442\u0440\u0430',
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: () {
                            final t = now.add(const Duration(days: 7));
                            setModalState(
                              () => picked = DateTime(
                                t.year,
                                t.month,
                                t.day,
                                19,
                                0,
                              ),
                            );
                          },
                          child: const Text('7 \u0434\u043d\u0435\u0439'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.dateAndTime,
                      initialDateTime: picked,
                      onDateTimeChanged: (dt) =>
                          setModalState(() => picked = dt),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (result == null) return;
    await store.updateTask(task.copyWith(deadlineAt: result));
    if (mounted) setState(() {});
  }

  Future<void> _toggleAllDay(bool v) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(allDay: v));
    if (mounted) setState(() {});
  }

  Future<void> _togglePinned(bool v) async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(pinned: v));
    if (mounted) setState(() {});
  }

  Future<void> _editDuration() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    _durationController.text = task.durationMinutes?.toString() ?? '';
    final result = await showCupertinoDialog<String?>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Длительность (мин)'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: _durationController,
            placeholder: 'Минуты',
            keyboardType: TextInputType.number,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext)
                    .pop(_durationController.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (result == null) return; // cancel
    if (!mounted) return;
    final store2 = context.read<FocusStore>();
    final task2 = store2.taskById(widget.taskId);
    if (task2 == null) return;
    int? value;
    if (result.isEmpty) {
      value = null;
    } else {
      value = int.tryParse(result);
      if (value == null) return;
    }
    await store2.updateTask(task2.copyWith(durationMinutes: value));
    if (mounted) setState(() {});
  }

  Future<void> _clearDeadline() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;
    await store.updateTask(task.copyWith(deadlineAt: null));
    if (mounted) setState(() {});
  }

  Future<void> _changeRepeat() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;

    final preset = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Повторение'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('none'),
            child: const Text('Не повторяется'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('daily'),
            child: const Text('Ежедневно'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('weekly'),
            child: const Text('Еженедельно'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('monthly'),
            child: const Text('Ежемесячно'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('yearly'),
            child: const Text('Ежегодно'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('weekdays'),
            child: const Text('По будням'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('custom'),
            isDefaultAction: true,
            child: const Text('Каждые N дней'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child: const Text('Отмена'),
        ),
      ),
    );
    if (preset == null) return;

    RepeatRule? baseRule;
    if (preset == 'none') {
      baseRule = null;
    } else if (preset == 'custom') {
      final controller = TextEditingController(text: '1');
      final value = await showCupertinoDialog<int?>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (dc) => CupertinoAlertDialog(
          title: const Text('Каждые N дней'),
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CupertinoTextField(
              controller: controller,
              placeholder: 'Количество дней',
              keyboardType: TextInputType.number,
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dc).pop(),
              child: const Text('Отмена'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () =>
                  Navigator.of(dc).pop(int.tryParse(controller.text.trim())),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      );
      if (value == null || value < 1) return;
      baseRule = RepeatRule(type: RepeatType.everyNDays, interval: value);
    } else {
      final type = RepeatType.values.firstWhere((t) => t.name == preset);
      baseRule = RepeatRule(
        type: type,
        weekdays: type == RepeatType.weekdays
            ? const [1, 2, 3, 4, 5]
            : const [],
      );
    }

    if (baseRule != null) {
      // Режим запуска
      final triggerIndex = await showCupertinoModalPopup<int?>(
        context: context,
        barrierColor: context.colors.background,
        builder: (mc) => CupertinoActionSheet(
          title: const Text('Режим повторения'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop(0),
              child: const Text('По расписанию'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop(1),
              child: const Text('Через N после выполнения'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(),
            isDestructiveAction: true,
            child: const Text('Отмена'),
          ),
        ),
      );
      if (triggerIndex == null) return;
      baseRule = baseRule.copyWith(
        trigger: triggerIndex == 1
            ? RepeatTrigger.afterCompletion
            : RepeatTrigger.schedule,
      );

      // Окончание
      final ending = await showCupertinoModalPopup<String?>(
        context: context,
        barrierColor: context.colors.background,
        builder: (mc) => CupertinoActionSheet(
          title: const Text('Окончание'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('never'),
              child: const Text('Никогда'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('date'),
              child: const Text('Дата'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('count'),
              child: const Text('Количество'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(),
            isDestructiveAction: true,
            child: const Text('Отмена'),
          ),
        ),
      );
      if (ending == null) return;
      if (ending == 'date') {
        final base =
            task.deadlineAt ?? DateTime.now().add(const Duration(days: 30));
        DateTime picked = base;
        final result = await showCupertinoModalPopup<DateTime?>(
          context: context,
          barrierColor: context.colors.background,
          builder: (mc) => Container(
            height: 320,
            color: mc.colors.card,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      child: const Text('Отмена'),
                      onPressed: () => Navigator.of(mc).pop(),
                    ),
                    CupertinoButton(
                      child: const Text('Готово'),
                      onPressed: () => Navigator.of(mc).pop(picked),
                    ),
                  ],
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: base,
                    onDateTimeChanged: (dt) => picked = dt,
                  ),
                ),
              ],
            ),
          ),
        );
        if (result == null) return;
        baseRule = baseRule.copyWith(endAt: result);
      } else if (ending == 'count') {
        final controller = TextEditingController(text: '10');
        final value = await showCupertinoDialog<int?>(
          // ignore: use_build_context_synchronously
          context: context,
          builder: (dc) => CupertinoAlertDialog(
            title: const Text('Сколько повторов'),
            content: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: CupertinoTextField(
                controller: controller,
                placeholder: 'Число',
                keyboardType: TextInputType.number,
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(dc).pop(),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () =>
                    Navigator.of(dc).pop(int.tryParse(controller.text.trim())),
                child: const Text('Сохранить'),
              ),
            ],
          ),
        );
        if (value == null || value < 1) return;
        baseRule = baseRule.copyWith(endCount: value);
      }
    }

    await store.updateTask(task.copyWith(repeat: baseRule));
    if (mounted) setState(() {});
  }

  String _formatNextOccurrence(FocusStore store, Task task) {
    final next = store.nextRepeatOccurrence(task);
    if (next == null) return '—';
    return DateFormat('d MMM yyyy, HH:mm', 'ru').format(next);
  }

  String _repeatEndLabel(RepeatRule rule) {
    if (rule.endAt != null) {
      final d = rule.endAt!.toLocal();
      return 'до ${d.day}.${d.month}.${d.year}';
    }
    if (rule.endCount != null && rule.endCount! > 0) {
      return '${rule.occurrence.clamp(1, rule.endCount!)}/${rule.endCount} повторов';
    }
    return 'бесконечно';
  }

  Future<void> _addReminder() async {
    final store = context.read<FocusStore>();
    final task = store.taskById(widget.taskId);
    if (task == null) return;

    final preset = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Напоминание'),
        actions: [
          if (task.deadlineAt != null) ...[
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('at'),
              child: const Text('В момент срока'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('5'),
              child: const Text('За 5 минут'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('15'),
              child: const Text('За 15 минут'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('30'),
              child: const Text('За 30 минут'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('60'),
              child: const Text('За 1 час'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('1440'),
              child: const Text('За 1 день'),
            ),
          ],
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('custom'),
            isDefaultAction: true,
            child: const Text('Своя дата и время'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child: const Text('Отмена'),
        ),
      ),
    );
    if (preset == null) return;

    DateTime? trigger;
    if (preset == 'custom') {
      final base =
          task.deadlineAt ?? DateTime.now().add(const Duration(hours: 1));
      DateTime picked = base;
      final result = await showCupertinoModalPopup<DateTime?>(
        context: context,
        barrierColor: context.colors.background,
        builder: (modalContext) {
          DateTime value = picked;
          return Container(
            height: 320,
            color: modalContext.colors.card,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      child: const Text('Отмена'),
                      onPressed: () => Navigator.of(modalContext).pop(),
                    ),
                    CupertinoButton(
                      child: const Text('Готово'),
                      onPressed: () => Navigator.of(modalContext).pop(value),
                    ),
                  ],
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.dateAndTime,
                    initialDateTime: base,
                    onDateTimeChanged: (dt) => value = dt,
                  ),
                ),
              ],
            ),
          );
        },
      );
      trigger = result;
    } else if (task.deadlineAt != null) {
      final mins = int.tryParse(preset);
      trigger = mins == null
          ? task.deadlineAt
          : task.deadlineAt!.subtract(Duration(minutes: mins));
    } else {
      trigger = DateTime.now().add(const Duration(hours: 1));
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
    final choice = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Отложить на'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('10'),
            child: const Text('10 минут'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('60'),
            child: const Text('1 час'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('evening'),
            child: const Text('Вечером'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('tomorrow'),
            child: const Text('Завтра утром'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child: const Text('Отмена'),
        ),
      ),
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
    final controller = TextEditingController(text: subtask.title);
    final result = await showCupertinoDialog<String?>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Переименовать подзадачу'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Название',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || result == subtask.title) return;
    if (!mounted) return;
    await context.read<FocusStore>().renameSubtask(subtask.id, result);
    if (mounted) setState(() {});
  }

  Future<void> _createTag() async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController();
    final name = await showCupertinoDialog<String?>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Новый тег'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Название',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Создать'),
          ),
        ],
      ),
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
      title: 'Удалить задачу?',
      message: 'Подзадачи и связи будут удалены.',
      destructive: true,
      confirmLabel: 'Удалить',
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

  Future<void> _editBudget() async {
    _budgetRepo ??= FinancialTaskRepository(context.read<Database>());
    final existing = _budget;
    final controller = TextEditingController(
      text: existing == null
          ? ''
          : (existing.amountMinor / 100.0).toStringAsFixed(2),
    );
    final result = await showCupertinoDialog<String?>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(existing == null ? 'Бюджет задачи' : 'Изменить бюджет'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Сумма, ₽',
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final amount = parseMoneyToMinor(result.trim());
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
      title: 'Удалить бюджет задачи?',
      message: 'Сумма перестанет учитываться в бюджете задач.',
      destructive: true,
      confirmLabel: 'Удалить',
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
          title: 'Нет счёта',
          message: 'Сначала создайте счёт в разделе «Финансы».',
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
      final title = store.taskById(widget.taskId)?.title ?? 'Задача';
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final task = store.taskById(widget.taskId);

    if (task == null) {
      return CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(middle: Text('Задача')),
        child: const Center(child: CupertinoActivityIndicator()),
      );
    }

    if (!_loaded) {
      return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text(task.title)),
        child: const Center(child: CupertinoActivityIndicator()),
      );
    }

    final project = store.projectById(task.projectId);
    final subtasks = store.subtasksForTask(task.id);
    final total = subtasks.length;
    final doneCount = subtasks.where((s) => s.done).length;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _saveAndClose,
          child: const Text('Сохранить'),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SectionLabel('Название'),
          CupertinoTextField(
            controller: _titleController,
            maxLines: 2,
            autofocus: task.title.trim().isEmpty,
            textInputAction: TextInputAction.done,
            onChanged: (v) {
              _titleDebounce?.cancel();
              _titleDebounce = Timer(
                const Duration(milliseconds: 500),
                () => _saveTitle(v),
              );
            },
            onEditingComplete: () => _saveTitle(_titleController.text),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(12),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          SectionLabel('Подзадачи ($doneCount/$total)'),
          AppCard(
            child: Column(
              children: [
                ...subtasks.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.toggleSubtask(s.id);
                            if (mounted) setState(() {});
                          },
                          child: Icon(
                            s.done
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle,
                            color: s.done ? colors.green : colors.tertiaryLabel,
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _renameSubtask(s),
                            child: Text(
                              s.title,
                              style: TextStyle(
                                decoration: s.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.moveSubtask(s.id, -1);
                            if (mounted) setState(() {});
                          },
                          child: const Icon(
                            CupertinoIcons.chevron_up,
                            size: 18,
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.moveSubtask(s.id, 1);
                            if (mounted) setState(() {});
                          },
                          child: const Icon(
                            CupertinoIcons.chevron_down,
                            size: 18,
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.deleteSubtask(s.id);
                            if (mounted) setState(() {});
                          },
                          child: Icon(
                            CupertinoIcons.trash,
                            size: 18,
                            color: colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoTextField(
                        controller: _subtaskController,
                        placeholder: 'Новая подзадача',
                        onSubmitted: (_) => _addSubtask(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _addSubtask,
                      child: const Icon(CupertinoIcons.plus_circle_fill),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SectionLabel('Описание'),
          CupertinoTextField(
            controller: _descriptionController,
            maxLines: 6,
            minLines: 3,
            onChanged: (v) {
              _descriptionDebounce?.cancel();
              _descriptionDebounce = Timer(
                const Duration(milliseconds: 500),
                () => _saveDescription(v),
              );
            },
            onEditingComplete: () =>
                _saveDescription(_descriptionController.text),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(12),
          ),
          const SizedBox(height: 12),
          SectionLabel('Проект'),
          AppCard(
            child: GestureDetector(
              onTap: () async {
                final selected = await showCupertinoModalPopup<String?>(
                  context: context,
                  barrierColor: context.colors.background,
                  builder: (mc) => CupertinoActionSheet(
                    title: const Text('Проект'),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () => Navigator.of(mc).pop('none'),
                        child: const Text('Без проекта'),
                      ),
                      ...store.projects.map(
                        (p) => CupertinoActionSheetAction(
                          onPressed: () => Navigator.of(mc).pop(p.id),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: colorFromHex(p.colorHex),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Text(p.name),
                            ],
                          ),
                        ),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () => Navigator.of(mc).pop('new'),
                        isDefaultAction: true,
                        child: const Text('Новый проект'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      onPressed: () => Navigator.of(mc).pop(),
                      isDestructiveAction: true,
                      child: const Text('Отмена'),
                    ),
                  ),
                );
                if (selected == null) return;
                if (selected == 'none') {
                  await _changeProject(null);
                } else if (selected == 'new') {
                  if (!context.mounted) return;
                  final controller = TextEditingController();
                  final name = await showCupertinoDialog<String?>(
                    context: context,
                    builder: (dc) => CupertinoAlertDialog(
                      title: const Text('Новый проект'),
                      content: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: CupertinoTextField(
                          controller: controller,
                          placeholder: 'Название',
                        ),
                      ),
                      actions: [
                        CupertinoDialogAction(
                          onPressed: () => Navigator.of(dc).pop(),
                          child: const Text('Отмена'),
                        ),
                        CupertinoDialogAction(
                          isDefaultAction: true,
                          onPressed: () =>
                              Navigator.of(dc).pop(controller.text.trim()),
                          child: const Text('Создать'),
                        ),
                      ],
                    ),
                  );
                  if (name != null && name.isNotEmpty) {
                    if (!context.mounted) return;
                    if (!await Limits.project(context)) return;
                    if (!context.mounted) return;
                    final project = await store.createProject(name);
                    await _changeProject(project.id);
                  }
                } else {
                  await _changeProject(selected);
                }
              },
              child: Row(
                children: [
                  if (project != null) ...[
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: colorFromHex(project.colorHex),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(project.name),
                  ] else
                    Text(
                      'Без проекта',
                      style: TextStyle(color: colors.secondaryLabel),
                    ),
                  const Spacer(),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SectionLabel(
            '\u041e\u0442\u0432\u0435\u0442\u0441\u0442\u0432\u0435\u043d\u043d\u044b\u0439',
          ),
          AppCard(
            child: GestureDetector(
              onTap: () async {
                final financeStore = context.read<FinanceStore>();
                final members = financeStore.members
                    .where((m) => m.deletedAt == null)
                    .toList();
                final selected = await showCupertinoModalPopup<String?>(
                  context: context,
                  barrierColor: context.colors.background,
                  builder: (mc) => CupertinoActionSheet(
                    title: const Text(
                      '\u041e\u0442\u0432\u0435\u0442\u0441\u0442\u0432\u0435\u043d\u043d\u044b\u0439',
                    ),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () => Navigator.of(mc).pop('none'),
                        child: const Text(
                          '\u0411\u0435\u0437 \u043e\u0442\u0432\u0435\u0442\u0441\u0442\u0432\u0435\u043d\u043d\u043e\u0433\u043e',
                        ),
                      ),
                      ...members.map(
                        (m) => CupertinoActionSheetAction(
                          onPressed: () => Navigator.of(mc).pop(m.id),
                          child: Text(m.name),
                        ),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      onPressed: () => Navigator.of(mc).pop(),
                      isDestructiveAction: true,
                      child: const Text('\u041e\u0442\u043c\u0435\u043d\u0430'),
                    ),
                  ),
                );
                if (selected == null) return;
                if (!mounted) return;
                final store = context.read<FocusStore>();
                final task = store.taskById(widget.taskId);
                if (task == null) return;
                if (selected == 'none') {
                  await store.updateTask(task.copyWith(memberId: null));
                } else {
                  await store.updateTask(task.copyWith(memberId: selected));
                }
                if (mounted) setState(() {});
              },
              child: Row(
                children: [
                  if (task.memberId == null)
                    Text(
                      '\u0411\u0435\u0437 \u043e\u0442\u0432\u0435\u0442\u0441\u0442\u0432\u0435\u043d\u043d\u043e\u0433\u043e',
                      style: TextStyle(color: colors.secondaryLabel),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context
                                  .read<FinanceStore>()
                                  .members
                                  .where((m) => m.id == task.memberId)
                                  .firstOrNull
                                  ?.name ??
                              '\u0411\u0435\u0437 \u043e\u0442\u0432\u0435\u0442\u0441\u0442\u0432\u0435\u043d\u043d\u043e\u0433\u043e',
                        ),
                        const SizedBox(width: 6),
                        Builder(
                          builder: (context) {
                            final m = context
                                .read<FinanceStore>()
                                .members
                                .where((x) => x.id == task.memberId)
                                .firstOrNull;
                            if (m == null) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: m.isChild
                                    ? colors.orange.withValues(alpha: 0.15)
                                    : colors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                m.isChild ? 'Ребёнок' : 'Взрослый',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: m.isChild
                                      ? colors.orange
                                      : colors.accent,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  const Spacer(),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SectionLabel('Дедлайн'),
          AppCard(
            child: Row(
              children: [
                Text(
                  task.deadlineAt == null
                      ? 'Без дедлайна'
                      : DateFormat(
                          'd MMM yyyy, HH:mm',
                          'ru',
                        ).format(task.deadlineAt!),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                const Spacer(),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _pickDeadline,
                  child: const Text('Изменить'),
                ),
                if (task.deadlineAt != null)
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _clearDeadline,
                    child: const Text('Очистить'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionLabel('Теги'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CupertinoTextField(
                  controller: _tagInputController,
                  placeholder: 'Новый или существующий тег',
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _addTagFromInput(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(),
                  suffix: CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    onPressed: _addTagFromInput,
                    child: const Icon(CupertinoIcons.add, size: 18),
                  ),
                ),
                if (_tagInputController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...store.tags
                      .where(
                        (tag) => tag.name.toLowerCase().contains(
                          _tagInputController.text.trim().toLowerCase(),
                        ),
                      )
                      .map((tag) {
                        final selected = _tagIds.contains(tag.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            color: selected
                                ? colorFromHex(tag.colorHex)
                                      .withValues(alpha: 0.15)
                                : colors.cardElevated,
                            borderRadius: BorderRadius.circular(8),
                            onPressed: () => _toggleTag(tag.id),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: colorFromHex(tag.colorHex),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    tag.name,
                                    style: TextStyle(color: colors.label),
                                  ),
                                ),
                                if (selected)
                                  const Icon(
                                    CupertinoIcons.checkmark,
                                    size: 16,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...store.tags.map((tag) {
                      final selected = _tagIds.contains(tag.id);
                      return GestureDetector(
                        onTap: () => _toggleTag(tag.id),
                        child: Pill(
                          tag.name,
                          color: selected
                              ? colorFromHex(tag.colorHex)
                              : colors.tertiaryLabel,
                        ),
                      );
                    }),
                    GestureDetector(
                      onTap: _createTag,
                      child: Pill('+ Тег', color: colors.accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionLabel('Бюджет'),
          AppCard(
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.money_dollar_circle,
                  color: _budget == null
                      ? colors.secondaryLabel
                      : (_budget!.isPaid ? colors.green : colors.orange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _budget == null
                            ? 'Бюджет не задан'
                            : formatMoney(_budget!.amountMinor),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _budget == null
                            ? 'Добавьте сумму — задача попадёт в бюджет задач'
                            : (_budget!.isPaid
                                  ? 'Оплачено — расход записан'
                                  : 'Не оплачено'),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_budget == null)
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _editBudget,
                    child: const Text('Добавить'),
                  )
                else ...[
                  CupertinoSwitch(
                    value: _budget!.isPaid,
                    onChanged: _budgetBusy ? null : _toggleBudgetPaid,
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _editBudget,
                    child: Icon(
                      CupertinoIcons.pencil,
                      size: 18,
                      color: colors.accent,
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _deleteBudget,
                    child: Icon(
                      CupertinoIcons.trash,
                      size: 18,
                      color: colors.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _advancedOpen = !_advancedOpen),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Расширенные параметры',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  _advancedOpen
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: 16,
                  color: colors.tertiaryLabel,
                ),
              ],
            ),
          ),
          if (_advancedOpen) ...[
            const SizedBox(height: 12),
            SectionLabel('Параметры'),
            AppCard(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showPriorityPicker,
                    child: Row(
                      children: [
                        const Expanded(child: Text('Приоритет')),
                        Text(task.priority.label),
                        const SizedBox(width: 8),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 16,
                          color: colors.tertiaryLabel,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Весь день'),
                      CupertinoSwitch(
                        value: task.allDay,
                        onChanged: (v) => _toggleAllDay(v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _editDuration,
                    child: Row(
                      children: [
                        const Text('Длительность'),
                        const Spacer(),
                        Text(
                          task.durationMinutes == null
                              ? 'Не задана'
                              : '${task.durationMinutes} мин',
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 16,
                          color: colors.tertiaryLabel,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Закреплено'),
                      CupertinoSwitch(
                        value: task.pinned,
                        onChanged: (v) => _togglePinned(v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionLabel('Повторение'),
            AppCard(
              child: GestureDetector(
                onTap: _changeRepeat,
                child: Row(
                  children: [
                    Icon(CupertinoIcons.repeat, size: 18, color: colors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        task.repeat == null
                            ? 'Не повторяется'
                            : '${task.repeat!.type.label}${task.repeat!.trigger == RepeatTrigger.afterCompletion ? ' после выполнения' : ''} · ${_repeatEndLabel(task.repeat!)}',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                      color: colors.tertiaryLabel,
                    ),
                  ],
                ),
              ),
            ),
            if (task.repeat != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Следующее: ${_formatNextOccurrence(store, task)}',
                  style: TextStyle(fontSize: 13, color: colors.secondaryLabel),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SecondaryButton(
                  label: 'Пропустить текущий повтор',
                  icon: CupertinoIcons.forward_end,
                  onPressed: () async {
                    await store.skipTaskOccurrence(task.id);
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            SectionLabel('Напоминания'),
            AppCard(
              child: Column(
                children: [
                  ...store
                      .remindersForTask(task.id)
                      .map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  DateFormat(
                                    'd MMM, HH:mm',
                                    'ru',
                                  ).format(r.triggerAt),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () => _snoozeReminder(r.id),
                                child: const Text('Отложить'),
                              ),
                              const SizedBox(width: 8),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () async {
                                  await store.deleteTaskReminder(r.id);
                                  if (mounted) setState(() {});
                                },
                                child: Icon(
                                  CupertinoIcons.delete,
                                  size: 18,
                                  color: colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  SecondaryButton(
                    label: 'Добавить напоминание',
                    icon: CupertinoIcons.bell,
                    onPressed: _addReminder,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(label: 'Сохранить', onPressed: _saveAndClose),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Дублировать',
            icon: CupertinoIcons.doc_on_doc,
            onPressed: () async {
              if (!await Limits.task(context)) return;
              if (!context.mounted) return;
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
              final oldSubtasks = store.subtasks
                  .where((s) => s.taskId == task.id)
                  .toList();
              for (final s in oldSubtasks) {
                await store.addSubtask(newTask.id, s.title);
              }
              final oldTagIds = store.taskTagIdsForTask(task.id);
              if (oldTagIds.isNotEmpty) {
                await store.setTaskTags(
                  newTask.id,
                  List<String>.from(oldTagIds),
                );
              }
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  CupertinoPageRoute(
                    builder: (_) => TaskDetailScreen(taskId: newTask.id),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          SecondaryButton(
            label: 'В архив',
            icon: CupertinoIcons.archivebox,
            onPressed: _archiveTask,
          ),
          const SizedBox(height: 8),
          if (!(_isChildRestricted(context) ||
              (context
                      .read<FinanceStore>()
                      .members
                      .where((m) => m.id == task.memberId)
                      .firstOrNull
                      ?.isChild ??
                  false)))
            SecondaryButton(
              label: 'Удалить',
              icon: CupertinoIcons.trash,
              onPressed: _delete,
            ),
        ],
      ),
    );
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
