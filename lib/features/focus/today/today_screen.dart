import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/dnd_service.dart';
import '../../../core/task_phrase_parser.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/focus_session.dart';
import '../../../data/models/task.dart';
import '../../../state/focus_store.dart';
import '../../../state/settings_controller.dart';
import '../../licensing/limit_checks.dart';
import 'missed_reminders_screen.dart';
import '../tasks/task_detail_screen.dart';
import 'today_timeline.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;
  bool _isFreeMode = false;
  int _missedReminders = 0;
  int _selectedMinutes = 25;
  String? _selectedTaskId;
  int _elapsedSeconds = 0;
  bool _running = false;
  bool _paused = false;
  DateTime? _startedAt;
  final _titleController = TextEditingController();
  final _tagController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshMissedReminders();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = context.read<FocusStore>();
      if (store.focusTaskId != null && store.focusTaskId != _selectedTaskId) {
        setState(() => _selectedTaskId = store.focusTaskId);
      }
      final settings = context.read<SettingsController>();
      if (settings.pendingQuickAdd) {
        settings.clearPendingQuickAdd();
        _quickAddTask();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _titleController.dispose();
    _tagController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _refreshMissedReminders() async {
    if (!mounted) return;
    final count = await context
        .read<FocusStore>()
        .countPotentiallyMissedReminders();
    if (mounted) {
      setState(() => _missedReminders = count);
    }
  }

  Future<void> _quickAddTask() async {
    final store = context.read<FocusStore>();
    final settings = context.read<SettingsController>();
    final initialText = settings.pendingQuickAddText ?? '';
    final controller = TextEditingController(text: initialText);
    final title = await showCupertinoDialog<String?>(
      context: context,
      builder: (dc) => CupertinoAlertDialog(
        title: const Text('Быстрое дело'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Что нужно сделать?',
            autofocus: true,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dc).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dc).pop(controller.text.trim()),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty) return;
    if (!await Limits.task(context)) return;
    if (!mounted) return;
    final parsed = const TaskPhraseParser().parse(title);
    await store.createTask(
      title: parsed.title,
      priority: parsed.priority,
      deadlineAt: parsed.deadlineAt,
      durationMinutes: parsed.durationMinutes,
      repeat: parsed.repeat,
      tagNames: parsed.tags,
    );
    // Don't navigate to detail - just create with title (P.20)
  }

  Future<void> _quickStart25() async {
    setState(() {
      _selectedMinutes = 25;
      _isFreeMode = false;
    });
    await _start();
  }

  Future<void> _start() async {
    final settings = context.read<SettingsController>();
    if (settings.dndEnabled) {
      await DndService.enable();
    }
    if (!mounted) return;
    setState(() {
      _elapsedSeconds = 0;
      _running = true;
      _paused = false;
      _startedAt = DateTime.now();
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        if (_isFreeMode) {
          _elapsedSeconds++;
        } else {
          final target = _selectedMinutes * 60;
          if (_elapsedSeconds < target) {
            _elapsedSeconds++;
          }
          if (_elapsedSeconds >= target) {
            _finish(completed: true);
          }
        }
      });
    });
  }

  Future<void> _pauseResume() async {
    if (_running) {
      _ticker?.cancel();
      setState(() {
        _running = false;
        _paused = true;
      });
    } else if (_paused) {
      setState(() {
        _running = true;
        _paused = false;
      });
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_running || !mounted) return;
        setState(() {
          if (_isFreeMode) {
            _elapsedSeconds++;
          } else {
            final target = _selectedMinutes * 60;
            if (_elapsedSeconds < target) _elapsedSeconds++;
            if (_elapsedSeconds >= target) _finish(completed: true);
          }
        });
      });
    }
  }

  Future<void> _finish({required bool completed}) async {
    _ticker?.cancel();
    final store = context.read<FocusStore>();
    try {
      final settings = context.read<SettingsController>();
      if (settings.dndEnabled) await DndService.disable();
    } catch (_) {}
    final elapsed = _elapsedSeconds;
    setState(() {
      _running = false;
      _paused = false;
    });
    if (elapsed <= 0) {
      setState(() => _elapsedSeconds = 0);
      return;
    }
    final minutes = (elapsed + 59) ~/ 60;
    final session = FocusSession(
      id: newId(),
      title: _titleController.text.trim().isEmpty
          ? null
          : _titleController.text.trim(),
      tag: _tagController.text.trim().isEmpty
          ? null
          : _tagController.text.trim(),
      startedAt: _startedAt ?? DateTime.now(),
      endedAt: DateTime.now(),
      durationMinutes: minutes,
      breakMinutes: 0,
      completed: completed,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      taskId: _selectedTaskId,
    );
    await store.saveSession(session);
    if (_selectedTaskId != null) {
      final linkedTask = store.taskById(_selectedTaskId!);
      if (linkedTask != null &&
          linkedTask.status == TaskStatus.queue &&
          completed) {
        await store.moveTaskStatus(_selectedTaskId!, TaskStatus.inProgress);
      }
    }
    if (context.mounted) {
      setState(() {
        _elapsedSeconds = 0;
        _startedAt = null;
      });
    }
  }

  Future<void> _cancelSession() async {
    final settings = context.read<SettingsController>();
    final ok = await showAppConfirm(
      context,
      title: 'Отменить сессию?',
      message: 'Прогресс не будет сохранён.',
      destructive: true,
      confirmLabel: 'Отменить',
    );
    if (!ok) return;
    try {
      if (settings.dndEnabled) await DndService.disable();
    } catch (_) {}
    _ticker?.cancel();
    if (context.mounted) {
      setState(() {
        _running = false;
        _paused = false;
        _elapsedSeconds = 0;
        _startedAt = null;
      });
    }
  }

  Future<void> _pickTask() async {
    final store = context.read<FocusStore>();
    final tasks = store.tasks
        .where((t) => !t.archived && t.status != TaskStatus.done)
        .toList();
    final selected = await showCupertinoModalPopup<String?>(
      context: context,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Задача'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(''),
            child: const Text('Без задачи'),
          ),
          ...tasks.map(
            (t) => CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop(t.id),
              child: Text(
                t.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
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
    setState(() => _selectedTaskId = selected.isEmpty ? null : selected);
  }

  String _timerText() {
    if (_isFreeMode) return timerLabel(Duration(seconds: _elapsedSeconds));
    final remaining = (_selectedMinutes * 60) - _elapsedSeconds;
    return timerLabel(Duration(seconds: remaining < 0 ? 0 : remaining));
  }

  double _progress() {
    final target = _selectedMinutes * 60;
    if (target <= 0) return 0;
    return (_elapsedSeconds / target).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final today = DateTime.now();
    final openTasks = store.tasks
        .where((t) => !t.archived && t.status != TaskStatus.done)
        .toList();
    final overdue = openTasks.where((t) {
      final d = t.deadlineAt;
      if (d == null) return false;
      return d.isBefore(DateTime(today.year, today.month, today.day));
    }).toList();
    final dueToday = openTasks.where((t) {
      final d = t.deadlineAt;
      if (d == null) return false;
      return d.year == today.year &&
          d.month == today.month &&
          d.day == today.day;
    }).toList();
    final inProgress = openTasks
        .where((t) => t.status == TaskStatus.inProgress)
        .toList();
    final withoutDate = openTasks.where((t) => t.deadlineAt == null).toList();
    final tomorrow = openTasks.where((t) {
      final d = t.deadlineAt;
      if (d == null) return false;
      final next = today.add(const Duration(days: 1));
      return d.year == next.year && d.month == next.month && d.day == next.day;
    }).toList();

    final todayMinutes = store.minutesForDay(today);
    final dayGoal = store.goalFor('day');
    final goalProgress = dayGoal > 0
        ? (todayMinutes / dayGoal).clamp(0.0, 1.0)
        : 0.0;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Сегодня'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCard(
              child: Row(
                children: [
                  const Expanded(child: Text('Быстрая сессия 25м')),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _quickStart25,
                    child: const Icon(CupertinoIcons.play_fill),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _quickAddTask,
              child: const Icon(CupertinoIcons.plus_circle_fill),
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Дневная цель',
                        style: TextStyle(color: colors.secondaryLabel),
                      ),
                      const Spacer(),
                      Text(
                        '$todayMinutes / $dayGoal мин',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ProgressBar(value: goalProgress),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Text(
                'Оценка нагрузки: ${(store.todaysTasks().fold<int>(0, (sum, t) => sum + (t.durationMinutes ?? 25)) / 60).toStringAsFixed(1)} ч на сегодня.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (_missedReminders > 0) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Пропущено напоминаний: $_missedReminders'),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).push(
                            CupertinoPageRoute(
                              builder: (_) => const MissedRemindersScreen(),
                            ),
                          ),
                      child: const Text('Проверить'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TodayTimeline(
              tasks: store.todaysTasks(),
              onTaskTap: (task) => setState(() => _selectedTaskId = task.id),
            ),
            const SizedBox(height: 12),
            _TaskSection(
              title: 'Просрочено (${overdue.length})',
              color: colors.red,
              tasks: overdue,
              store: store,
              onMoveTomorrow: () async {
                for (final t in overdue) {
                  final now = DateTime.now();
                  await store.updateTask(
                    t.copyWith(
                      deadlineAt: DateTime(
                        now.year,
                        now.month,
                        now.day + 1,
                        18,
                        0,
                      ),
                    ),
                  );
                }
              },
            ),
            _TaskSection(
              title: 'Сегодня (${dueToday.length})',
              color: colors.accent,
              tasks: [
                ...inProgress.where((t) => !dueToday.contains(t)),
                ...dueToday,
              ],
              store: store,
            ),
            _TaskSection(
              title: 'Без даты (${withoutDate.length})',
              color: colors.tertiaryLabel,
              tasks: withoutDate,
              store: store,
            ),
            _TaskSection(
              title: 'Завтра (${tomorrow.length})',
              color: colors.secondaryLabel,
              tasks: tomorrow,
              store: store,
            ),
            const SizedBox(height: 12),
            CupertinoSegmentedControl<bool>(
              selectedColor: colors.accent,
              groupValue: _isFreeMode,
              onValueChanged: (v) {
                if (_running || _paused) return;
                setState(() => _isFreeMode = v);
              },
              children: const {
                false: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text('Таймер'),
                ),
                true: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text('Свободный'),
                ),
              },
            ),
            const SizedBox(height: 12),
            if (!_isFreeMode)
              Wrap(
                spacing: 8,
                children: [15, 25, 45].map((m) {
                  final selected = _selectedMinutes == m;
                  return CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: selected ? colors.accent : colors.cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: (_running || _paused)
                        ? null
                        : () => setState(() => _selectedMinutes = m),
                    child: Text(
                      '$m мин',
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFFFFFFFF)
                            : colors.label,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            if (_running || _paused) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  children: [
                    Text(
                      _timerText(),
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(value: _progress(), height: 6),
                    const SizedBox(height: 16),
                    if (!_running && !_paused)
                      PrimaryButton(
                        label: 'Старт',
                        icon: CupertinoIcons.play_fill,
                        onPressed: _start,
                      )
                    else if (_running)
                      Row(
                        children: [
                          Expanded(
                            child: SecondaryButton(
                              label: 'Пауза',
                              icon: CupertinoIcons.pause_fill,
                              onPressed: _pauseResume,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryButton(
                              label: 'Стоп',
                              icon: CupertinoIcons.stop_fill,
                              onPressed: () => _finish(completed: true),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: 'Продолжить',
                              icon: CupertinoIcons.play_fill,
                              onPressed: _pauseResume,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SecondaryButton(
                              label: 'Отмена',
                              icon: CupertinoIcons.xmark,
                              onPressed: _cancelSession,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            AppCard(
              onTap: _pickTask,
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.checkmark_square,
                    size: 18,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedTaskId == null
                          ? 'Без задачи'
                          : (store.taskById(_selectedTaskId!)?.title ??
                                'Задача'),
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
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _titleController,
              placeholder: 'Тема / задача',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.cardElevated,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _tagController,
              placeholder: 'Тег (например, работа)',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.cardElevated,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _noteController,
              placeholder: 'Заметка (необязательно)',
              maxLines: 3,
              minLines: 2,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.cardElevated,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskSection extends StatelessWidget {
  const _TaskSection({
    required this.title,
    required this.color,
    required this.tasks,
    required this.store,
    this.onMoveTomorrow,
  });

  final String title;
  final Color color;
  final List<Task> tasks;
  final FocusStore store;
  final Future<void> Function()? onMoveTomorrow;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                if (onMoveTomorrow != null)
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: onMoveTomorrow,
                    child: const Text('Перенести всё'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...tasks
                .take(8)
                .map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => TaskDetailScreen(taskId: task.id),
                        ),
                      ),
                      child: Row(
                        children: [
                          Semantics(
                            label: 'Отметить выполненной: ${task.title}',
                            button: true,
                            child: CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => store.moveTaskStatus(
                                task.id,
                                TaskStatus.done,
                              ),
                              child: Icon(
                                CupertinoIcons.circle,
                                size: 18,
                                color: colors.tertiaryLabel,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                decoration: task.status == TaskStatus.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (task.deadlineAt != null)
                            Text(
                              DateFormat('HH:mm').format(task.deadlineAt!),
                              style: TextStyle(
                                color: colors.secondaryLabel,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            if (tasks.length > 8)
              Text(
                '+${tasks.length - 8}',
                style: TextStyle(color: colors.tertiaryLabel),
              ),
          ],
        ),
      ),
    );
  }
}
