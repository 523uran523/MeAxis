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
import '../tasks/task_detail_screen.dart';
import 'missed_reminders_screen.dart';
import 'today_timeline.dart';
import '../../../l10n/app_localizations.dart';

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
    final title = await showAppTextInput(
      context,
      title: AppLocalizations.of(context)!.tdQuickTask,
      initial: settings.pendingQuickAddText ?? '',
      hint: AppLocalizations.of(context)!.tdQuickTaskHint,
      confirmLabel: AppLocalizations.of(context)!.tdAdd,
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
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void _tick(Timer _) {
    if (!_running || !mounted) return;
    final target = _selectedMinutes * 60;
    if (!_isFreeMode && _elapsedSeconds + 1 >= target) {
      setState(() => _elapsedSeconds = target);
      _finish(completed: true);
      return;
    }
    setState(() => _elapsedSeconds++);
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
    _startTicker();
  }

  Future<void> _startWithTask(Task task) async {
    if (_running || _paused) {
      setState(() => _selectedTaskId = task.id);
      return;
    }
    setState(() {
      _selectedTaskId = task.id;
      _isFreeMode = false;
      _selectedMinutes = 25;
    });
    await _start();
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
      _startTicker();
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
      title: AppLocalizations.of(context)!.tdCancelSessionQ,
      message: AppLocalizations.of(context)!.tdCancelSessionDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.tdCancel,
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
    const noTask = '';
    final ids = <String>[noTask, ...tasks.map((t) => t.id)];
    final selected = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.tdSessionTask,
      options: ids,
      selected: _selectedTaskId ?? noTask,
      labelOf: (id) =>
          id.isEmpty ? AppLocalizations.of(context)!.tdNoTask : (store.taskById(id)?.title ?? AppLocalizations.of(context)!.tdNoTask),
    );
    if (selected == null) return;
    setState(() => _selectedTaskId = selected.isEmpty ? null : selected);
  }

  Future<void> _moveOverdueToTomorrow(List<Task> overdue) async {
    final store = context.read<FocusStore>();
    final now = DateTime.now();
    for (final task in overdue) {
      await store.updateTask(
        task.copyWith(
          deadlineAt: DateTime(now.year, now.month, now.day + 1, 18, 0),
        ),
      );
    }
  }

  String _timerText() {
    if (_isFreeMode) return timerLabel(Duration(seconds: _elapsedSeconds));
    final remaining = (_selectedMinutes * 60) - _elapsedSeconds;
    return timerLabel(Duration(seconds: remaining < 0 ? 0 : remaining));
  }

  double _progress() {
    if (_isFreeMode) return 0;
    final target = _selectedMinutes * 60;
    if (target <= 0) return 0;
    return (_elapsedSeconds / target).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final openTasks = store.tasks
        .where((t) => !t.archived && t.status != TaskStatus.done)
        .toList();
    final overdue = openTasks.where((t) {
      final d = t.deadlineAt;
      if (d == null) return false;
      return d.isBefore(today);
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

    final todayMinutes = store.minutesForDay(now);
    final dayGoal = store.goalFor('day');
    final goalProgress = dayGoal > 0
        ? (todayMinutes / dayGoal).clamp(0.0, 1.0)
        : 0.0;
    final loadHours =
        store.todaysTasks().fold<int>(
          0,
          (sum, task) => sum + (task.durationMinutes ?? 25),
        ) /
        60;
    final selectedTask = _selectedTaskId == null
        ? null
        : store.taskById(_selectedTaskId!);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.tdTitle),
        backgroundColor: colors.bar,
        border: null,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.tdQuickTask,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(32, 32),
            onPressed: _quickAddTask,
            child: Icon(CupertinoIcons.add, size: 22, color: colors.accent),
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
                _goalCard(
                  colors: colors,
                  minutes: todayMinutes,
                  goal: dayGoal,
                  progress: goalProgress,
                  loadHours: loadHours,
                ),
                if (_missedReminders > 0) _missedCard(colors),
                const SizedBox(height: AppSpacing.xxl),
                _focusSection(colors, store, selectedTask),
                const SizedBox(height: AppSpacing.xl),
                TodayTimeline(
                  tasks: store.todaysTasks(),
                  onTaskTap: (task) =>
                      setState(() => _selectedTaskId = task.id),
                  onTaskPlay: _startWithTask,
                ),
                const SizedBox(height: AppSpacing.xxl),
                _taskSection(
                  colors: colors,
                  store: store,
                  title: AppLocalizations.of(context)!.tdOverdue(overdue.length),
                  tasks: overdue,
                  trailing: CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    onPressed: overdue.isEmpty
                        ? null
                        : () => _moveOverdueToTomorrow(overdue),
                    child: Text(
                      AppLocalizations.of(context)!.tdMove,
                      style: TextStyle(
                        fontSize: AppText.footnote,
                        fontWeight: FontWeight.w500,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ),
                _taskSection(
                  colors: colors,
                  store: store,
                  title: AppLocalizations.of(context)!.tdDueToday(dueToday.length),
                  tasks: [
                    ...inProgress.where((t) => !dueToday.contains(t)),
                    ...dueToday,
                  ],
                ),
                _taskSection(
                  colors: colors,
                  store: store,
                  title: AppLocalizations.of(context)!.tdNoDate(withoutDate.length),
                  tasks: withoutDate,
                ),
                _taskSection(
                  colors: colors,
                  store: store,
                  title: AppLocalizations.of(context)!.tdTomorrow,
                  tasks: tomorrow,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _goalCard({
    required AppColors colors,
    required int minutes,
    required int goal,
    required double progress,
    required double loadHours,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: CupertinoIcons.timer, color: colors.accent),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.tdDailyGoal,
                      style: TextStyle(
                        fontSize: AppText.footnote,
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      formatMinutes(context, minutes),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.title,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: colors.label,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                AppLocalizations.of(context)!.tdOfGoal(
                formatMinutes(context, goal),
              ),
                style: TextStyle(
                  fontSize: AppText.footnote,
                  color: colors.tertiaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ProgressBar(value: progress, semanticLabel: AppLocalizations.of(context)!.tdDailyGoal),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                CupertinoIcons.chart_bar_alt_fill,
                size: 12,
                color: colors.tertiaryLabel,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.tdLoadToday(loadHours.toStringAsFixed(1)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _missedCard(AppColors colors) {
    final word = pluralRu(_missedReminders, [
      AppLocalizations.of(context)!.tdReminder1,
      AppLocalizations.of(context)!.tdReminder2,
      AppLocalizations.of(context)!.tdReminderMany,
    ]);
    return AppCard(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      onTap: () => Navigator.of(
        context,
        rootNavigator: true,
      ).push(CupertinoPageRoute(builder: (_) => const MissedRemindersScreen())),
      child: Row(
        children: [
          IconBadge(icon: CupertinoIcons.bell_slash, color: colors.orange),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.tdMissedReminders(_missedReminders, word),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w500,
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  AppLocalizations.of(context)!.tdCheckForgotten,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 14,
            color: colors.tertiaryLabel,
          ),
        ],
      ),
    );
  }

  Widget _focusSection(AppColors colors, FocusStore store, Task? selectedTask) {
    final active = _running || _paused;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
         SectionLabel(AppLocalizations.of(context)!.tdFocusSession),
        AppSection(
          title: AppLocalizations.of(context)!.tdParams,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          compact: true,
          children: [
            AppListTile(
              title: AppLocalizations.of(context)!.tdTaskLabel,
              icon: CupertinoIcons.checkmark_square,
              iconColor: colors.accent,
              info: selectedTask?.title ?? AppLocalizations.of(context)!.tdNoTask,
              onTap: _pickTask,
            ),
          ],
        ),
        AppField(
          controller: _titleController,
          hint: AppLocalizations.of(context)!.tdSessionThemeHint,
          icon: CupertinoIcons.text_alignleft,
          textInputAction: TextInputAction.next,
          semanticLabel: AppLocalizations.of(context)!.tdSessionThemeHint,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppField(
          controller: _tagController,
          hint: AppLocalizations.of(context)!.tdSessionTagHint,
          icon: CupertinoIcons.tag,
          textInputAction: TextInputAction.next,
          semanticLabel: 'Тег сессии',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppField(
          controller: _noteController,
          hint: AppLocalizations.of(context)!.tdSessionNoteHint,
          icon: CupertinoIcons.text_bubble,
          maxLines: 3,
          semanticLabel: 'Заметка сессии',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (active)
          _timerCard(colors, selectedTask)
        else ...[
          AppSegmented<bool>(
            values: const [false, true],
            selected: _isFreeMode,
            labelOf: (value) => value ? AppLocalizations.of(context)!.tdFreeMode : AppLocalizations.of(context)!.tdTimerMode,
            onChanged: (value) => setState(() => _isFreeMode = value),
            padding: EdgeInsets.zero,
          ),
          if (!_isFreeMode) ...[
            const SizedBox(height: AppSpacing.md),
            AppChipBar<int>(
              values: const [15, 25, 45],
              selected: _selectedMinutes,
              labelOf: (minutes) => AppLocalizations.of(context)!.tdMinutes(minutes),
              onSelected: (minutes) =>
                  setState(() => _selectedMinutes = minutes),
              padding: EdgeInsets.zero,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: AppLocalizations.of(context)!.tdStartSession,
            icon: CupertinoIcons.play_fill,
            onPressed: _start,
          ),
        ],
      ],
    );
  }

  Widget _timerCard(AppColors colors, Task? selectedTask) {
    final subtitle = _isFreeMode
        ? AppLocalizations.of(context)!.tdFreeModeLabel
        : '$_selectedMinutes мин · ${selectedTask?.title ?? AppLocalizations.of(context)!.tdNoTask}';
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Text(
            _timerText(),
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: colors.label,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppText.footnote,
              color: colors.secondaryLabel,
            ),
          ),
          if (!_isFreeMode) ...[
            const SizedBox(height: AppSpacing.lg),
            ProgressBar(
              value: _progress(),
              height: 6,
              semanticLabel: AppLocalizations.of(context)!.tdProgressSemantic,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (_running)
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: AppLocalizations.of(context)!.tdPause,
                    icon: CupertinoIcons.pause_fill,
                    onPressed: _pauseResume,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: AppLocalizations.of(context)!.tdStop,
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
                    label: AppLocalizations.of(context)!.tdResume,
                    icon: CupertinoIcons.play_fill,
                    onPressed: _pauseResume,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SecondaryButton(
                    label: AppLocalizations.of(context)!.tdAbort,
                    icon: CupertinoIcons.xmark,
                    onPressed: _cancelSession,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _taskSection({
    required AppColors colors,
    required FocusStore store,
    required String title,
    required List<Task> tasks,
    Widget? trailing,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final visible = tasks.take(8).toList();
    final hidden = tasks.length - visible.length;
    return AppSection(
      title: title,
      trailing: trailing,
      footer: hidden > 0 ? AppLocalizations.of(context)!.tdMoreInTasks(hidden) : null,
      children: [for (final task in visible) _taskTile(colors, store, task)],
    );
  }

  Widget _taskTile(AppColors colors, FocusStore store, Task task) {
    final project = store.projectById(task.projectId);
    final deadline = task.deadlineAt;
    final details = <String>[
      if (project != null) project.name,
      if (task.durationMinutes != null) '${task.durationMinutes} мин',
    ];

    return AppListTile(
      title: task.title,
      subtitle: details.isEmpty ? null : details.join(' · '),
      leading: Semantics(
        button: true,
        label: AppLocalizations.of(context)!.tdMarkDone(task.title),
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(28, 44),
          onPressed: () => store.moveTaskStatus(task.id, TaskStatus.done),
          child: Icon(
            task.status == TaskStatus.inProgress
                ? CupertinoIcons.play_circle
                : CupertinoIcons.circle,
            size: 20,
            color: task.status == TaskStatus.inProgress
                ? colors.accent
                : colors.tertiaryLabel,
          ),
        ),
      ),
      trailing: deadline == null
          ? null
          : Text(
              DateFormat('HH:mm').format(deadline),
              style: TextStyle(
                fontSize: AppText.footnote,
                color: colors.secondaryLabel,
              ),
            ),
      onTap: () => Navigator.of(context).push(
        CupertinoPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id)),
      ),
    );
  }
}
