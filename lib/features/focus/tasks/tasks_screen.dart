import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors, Material;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';

import '../../../data/models/task.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import 'task_detail_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, this.initialView = 'process'});

  final String initialView;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _view = 'process';
  int _statusIndex = 0;
  bool _selectionMode = false;
  final Set<String> _selectedTaskIds = <String>{};
  final Set<TaskPriority> _filterPriorities = <TaskPriority>{};
  final Set<String> _filterProjectIds = <String>{};
  final Set<String> _filterTagIds = <String>{};
  int _dueFilterIndex = 0;
  final List<String> _dueFilterLabels = [
    'Все',
    'Сегодня',
    'Завтра',
    'Неделя',
    'Просрочено',
    'Без даты',
  ];
  int _quickFilterIndex = 0;
  DateTime? _calendarMonth;
  Set<String> _undoDeleteIds = const <String>{};
  Map<String, Task> _undoPreviousTasks = const <String, Task>{};
  String _undoKind = '';
  Timer? _undoTimer;
  bool _undoVisible = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _view = widget.initialView;
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Color _hexColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    try {
      return Color(int.parse('FF$cleaned', radix: 16));
    } catch (_) {
      return const Color(0xFF007AFF);
    }
  }

  String _viewLabel(String v) => switch (v) {
    'list' => 'Список',
    'process' => 'Процессы',
    'calendar' => 'Календарь',
    _ => 'Список',
  };

  String _quickFilterLabel(int i) {
    const labels = [
      'Все',
      'Сегодня',
      'Завтра',
      'Неделя',
      'Просроч.',
      'Без даты',
      'Важное',
    ];
    return i >= 0 && i < labels.length ? labels[i] : 'Фильтр';
  }

  Future<void> _showQuickFilterPicker() async {
    var temp = _quickFilterIndex;
    const labels = [
      'Все',
      'Сегодня',
      'Завтра',
      'Неделя',
      'Просроч.',
      'Без даты',
      'Важное',
    ];
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (mc) => Container(
        height: 260,
        color: context.colors.card,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 30,
                scrollController: FixedExtentScrollController(
                  initialItem: temp,
                ),
                onSelectedItemChanged: (i) => temp = i,
                children: labels
                    .map(
                      (l) => Center(
                        child: Text(l, style: const TextStyle(fontSize: 15)),
                      ),
                    )
                    .toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () {
                  setState(() => _quickFilterIndex = temp);
                  Navigator.of(mc).pop();
                },
                child: const Text('Готово'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(TaskStatus s) => switch (s) {
    TaskStatus.queue => 'Новые',
    TaskStatus.inProgress => 'В работе',
    TaskStatus.done => 'Закрытые',
    TaskStatus.review => 'Проверка',
  };

  Future<void> _showSearchPopup() async {
    final previousQuery = _searchQuery;
    final controller = TextEditingController(text: _searchQuery);
    await showCupertinoDialog<void>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return CupertinoAlertDialog(
            title: const Text('Поиск'),
            content: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: CupertinoSearchTextField(
                controller: controller,
                placeholder: 'Название или тег',
                autofocus: true,
                onChanged: (v) {
                  setState(() => _searchQuery = v);
                },
                onSubmitted: (v) {
                  setState(() => _searchQuery = v);
                  Navigator.of(dc).pop();
                },
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () {
                  setState(() => _searchQuery = previousQuery);
                  Navigator.of(dc).pop();
                },
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () {
                  setState(() => _searchQuery = controller.text);
                  Navigator.of(dc).pop();
                },
                child: const Text('Найти'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
  }

  Future<void> _openFilters() async {
    int due = _dueFilterIndex;
    final priorities = Set<TaskPriority>.from(_filterPriorities);
    final projects = Set<String>.from(_filterProjectIds);
    final tags = Set<String>.from(_filterTagIds);

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (mc) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final colors = context.colors;
            final store = context.read<FocusStore>();
            return Container(
              height: 560,
              color: colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  children: [
                    const Text(
                      'Фильтры',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoSlidingSegmentedControl<int>(
                      groupValue: due,
                      onValueChanged: (v) => setModalState(() => due = v ?? 0),
                      children: const {
                        0: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text('Все'),
                        ),
                        1: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text('Сегодня'),
                        ),
                        2: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text('7 дней'),
                        ),
                        3: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text('Просроч.'),
                        ),
                        4: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text('Без даты'),
                        ),
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          const Text(
                            'Приоритет',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          ...TaskPriority.values.map(
                            (p) => CupertinoListTile(
                              title: Text(p.label),
                              trailing: CupertinoSwitch(
                                value: priorities.contains(p),
                                onChanged: (v) => setModalState(() {
                                  if (v) {
                                    priorities.add(p);
                                  } else {
                                    priorities.remove(p);
                                  }
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Проекты',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          ...store.projects.map(
                            (p) => CupertinoListTile(
                              title: Text(p.name),
                              trailing: CupertinoSwitch(
                                value: projects.contains(p.id),
                                onChanged: (v) => setModalState(() {
                                  if (v) {
                                    projects.add(p.id);
                                  } else {
                                    projects.remove(p.id);
                                  }
                                }),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),
                          const Text(
                            'Теги',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          ...store.tags.map(
                            (t) => CupertinoListTile(
                              title: Text(t.name),
                              trailing: CupertinoSwitch(
                                value: tags.contains(t.id),
                                onChanged: (v) => setModalState(() {
                                  if (v) {
                                    tags.add(t.id);
                                  } else {
                                    tags.remove(t.id);
                                  }
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Сбросить',
                            onPressed: () {
                              setState(() {
                                _dueFilterIndex = 0;
                                _filterPriorities.clear();
                                _filterProjectIds.clear();
                                _filterTagIds.clear();
                              });
                              Navigator.of(mc).pop();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Применить',
                            onPressed: () {
                              setState(() {
                                _dueFilterIndex = due;
                                _filterPriorities
                                  ..clear()
                                  ..addAll(priorities);
                                _filterProjectIds
                                  ..clear()
                                  ..addAll(projects);
                                _filterTagIds
                                  ..clear()
                                  ..addAll(tags);
                              });
                              Navigator.of(mc).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _runMassAction(String action) async {
    final store = context.read<FocusStore>();
    final selected = _selectedTaskIds.toList();
    if (selected.isEmpty) return;
    if (action == 'done') {
      final previous = <String, Task>{};
      for (final id in selected) {
        final task = store.taskById(id);
        if (task != null) previous[id] = task;
      }
      for (final id in selected) {
        await store.moveTaskStatus(id, TaskStatus.done);
      }
      _showCompleteUndo(previous);
    } else if (action == 'delete') {
      final ok = await showAppConfirm(
        context,
        title: 'Удалить задачи?',
        message: 'Выбранные задачи попадут в корзину.',
        destructive: true,
        confirmLabel: 'Удалить',
      );
      if (!ok) return;
      final undoIds = List<String>.from(_selectedTaskIds);
      for (final id in selected) {
        await store.deleteTask(id);
      }
      _showDeleteUndo(undoIds);
    } else if (action == 'move') {
      final status = await showCupertinoModalPopup<TaskStatus?>(
        context: context,
        builder: (mc) => CupertinoActionSheet(
          title: const Text('Новый статус'),
          actions: TaskStatus.values
              .map(
                (s) => CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(mc).pop(s),
                  child: Text(s.label),
                ),
              )
              .toList(),
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(),
            isDestructiveAction: true,
            child: const Text('Отмена'),
          ),
        ),
      );
      if (status == null) return;
      for (final id in selected) {
        await store.moveTaskStatus(id, status);
      }
    } else if (action == 'project') {
      final pid = await showCupertinoModalPopup<String?>(
        context: context,
        builder: (mc) => CupertinoActionSheet(
          title: const Text('Проект'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('__none__'),
              child: const Text('Без проекта'),
            ),
            ...store.projects.map(
              (p) => CupertinoActionSheetAction(
                onPressed: () => Navigator.of(mc).pop(p.id),
                child: Text(p.name),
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
      if (pid == null) return;
      for (final id in selected) {
        final task = store.taskById(id);
        if (task != null) {
          await store.updateTask(
            task.copyWith(projectId: pid == '__none__' ? null : pid),
          );
        }
      }
    } else if (action == 'tomorrow') {
      final now = DateTime.now();
      final next = DateTime(now.year, now.month, now.day + 1, 18, 0);
      for (final id in selected) {
        final task = store.taskById(id);
        if (task != null) {
          await store.updateTask(task.copyWith(deadlineAt: next));
        }
      }
    }
    if (mounted) {
      setState(() {
        _selectedTaskIds.clear();
        _selectionMode = false;
      });
    }
  }

  Future<void> _mergeSelected() async {
    final controller = TextEditingController();
    final title = await showCupertinoDialog<String?>(
      context: context,
      builder: (dc) => CupertinoAlertDialog(
        title: const Text('Объединить задачи'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Название',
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
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty) {
      controller.dispose();
      return;
    }
    controller.dispose();
    if (!mounted) return;
    final store = context.read<FocusStore>();
    final selectedTasks = _selectedTaskIds
        .map((id) => store.taskById(id))
        .whereType<Task>()
        .toList();
    final parent = await store.createTask(
      title: title,
      priority: TaskPriority.medium,
      deadlineAt: null,
    );
    if (!mounted) return;
    for (final task in selectedTasks) {
      await store.addSubtask(parent.id, task.title);
    }
    for (final task in selectedTasks) {
      await store.archiveTask(task.id, true);
    }
    if (mounted) {
      setState(() {
        _selectedTaskIds.clear();
        _selectionMode = false;
      });
    }
  }

  void _showDeleteUndo(List<String> ids) {
    _undoTimer?.cancel();
    setState(() {
      _undoKind = 'delete';
      _undoDeleteIds = ids.toSet();
      _undoPreviousTasks = const <String, Task>{};
      _undoVisible = true;
    });
    _undoTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      setState(() {
        _undoDeleteIds = const <String>{};
        _undoVisible = false;
      });
    });
  }

  void _showCompleteUndo(Map<String, Task> previous) {
    _undoTimer?.cancel();
    setState(() {
      _undoKind = 'done';
      _undoDeleteIds = previous.keys.toSet();
      _undoPreviousTasks = previous;
      _undoVisible = true;
    });
    _undoTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      setState(() {
        _undoDeleteIds = const <String>{};
        _undoPreviousTasks = const <String, Task>{};
        _undoVisible = false;
      });
    });
  }

  Future<void> _performUndo() async {
    final store = context.read<FocusStore>();
    if (_undoKind == 'delete') {
      for (final id in _undoDeleteIds) {
        await store.restoreTask(id);
      }
    } else if (_undoKind == 'done') {
      for (final previous in _undoPreviousTasks.values) {
        await store.updateTask(previous);
      }
    }
    _undoTimer?.cancel();
    setState(() {
      _undoDeleteIds = const <String>{};
      _undoPreviousTasks = const <String, Task>{};
      _undoVisible = false;
    });
  }

  List<Task> _filteredTasks(FocusStore store) {
    var list = store.tasks.where((t) => !t.archived).toList();
    if (_quickFilterIndex > 0) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final weekEnd = start.add(const Duration(days: 7));
      switch (_quickFilterIndex) {
        case 1:
          list = list
              .where(
                (t) =>
                    t.deadlineAt != null &&
                    t.deadlineAt!.year == now.year &&
                    t.deadlineAt!.month == now.month &&
                    t.deadlineAt!.day == now.day,
              )
              .toList();
          break;
        case 2:
          final next = start.add(const Duration(days: 1));
          list = list
              .where(
                (t) =>
                    t.deadlineAt != null &&
                    t.deadlineAt!.year == next.year &&
                    t.deadlineAt!.month == next.month &&
                    t.deadlineAt!.day == next.day,
              )
              .toList();
          break;
        case 3:
          list = list
              .where(
                (t) => t.deadlineAt != null && t.deadlineAt!.isBefore(weekEnd),
              )
              .toList();
          break;
        case 4:
          list = list
              .where(
                (t) => t.deadlineAt != null && t.deadlineAt!.isBefore(start),
              )
              .toList();
          break;
        case 5:
          list = list.where((t) => t.deadlineAt == null).toList();
          break;
        case 6:
          list = list
              .where(
                (t) =>
                    t.priority == TaskPriority.high ||
                    t.priority == TaskPriority.urgent,
              )
              .toList();
          break;
      }
    }
    if (_statusIndex > 0) {
      list = list
          .where((t) => t.status == TaskStatus.values[_statusIndex - 1])
          .toList();
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final weekEnd = start.add(const Duration(days: 7));
    if (_dueFilterIndex == 1) {
      list = list
          .where(
            (t) =>
                t.deadlineAt != null &&
                t.deadlineAt!.isAfter(
                  start.subtract(const Duration(seconds: 1)),
                ) &&
                t.deadlineAt!.isBefore(start.add(const Duration(days: 1))),
          )
          .toList();
    } else if (_dueFilterIndex == 2) {
      list = list
          .where((t) => t.deadlineAt != null && t.deadlineAt!.isBefore(weekEnd))
          .toList();
    } else if (_dueFilterIndex == 3) {
      list = list
          .where((t) => t.deadlineAt != null && t.deadlineAt!.isBefore(start))
          .toList();
    } else if (_dueFilterIndex == 4) {
      list = list.where((t) => t.deadlineAt == null).toList();
    }
    if (_filterPriorities.isNotEmpty) {
      list = list.where((t) => _filterPriorities.contains(t.priority)).toList();
    }
    if (_filterProjectIds.isNotEmpty) {
      list = list
          .where(
            (t) =>
                t.projectId != null && _filterProjectIds.contains(t.projectId),
          )
          .toList();
    }
    if (_filterTagIds.isNotEmpty) {
      list = list.where((t) {
        final ids = store.taskTagIdsForTask(t.id);
        return _filterTagIds.any(ids.contains);
      }).toList();
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((t) => _taskMatchesSearch(t, store)).toList();
    }
    list.sort((a, b) {
      if (a.status != b.status) return a.status.index.compareTo(b.status.index);
      return a.sortOrder.compareTo(b.sortOrder);
    });
    return list;
  }

  bool _taskMatchesSearch(Task task, FocusStore store) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (task.title.toLowerCase().contains(q)) return true;
    final tagIds = store.taskTagIdsForTask(task.id);
    return store.tags.any(
      (tag) => tagIds.contains(tag.id) && tag.name.toLowerCase().contains(q),
    );
  }

  Future<void> _quickAdd() async {
    final store = context.read<FocusStore>();
    if (!await Limits.task(context)) return;
    if (!mounted) return;
    final task = await store.createTask(title: '');
    if (!mounted) return;
    // ignore: use_build_context_synchronously
    Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Задачи'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showViewPicker,
              child: const Icon(CupertinoIcons.viewfinder),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showFilterPicker,
              child: const Icon(CupertinoIcons.slider_horizontal_3),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showSearchDialog,
              child: const Icon(CupertinoIcons.search),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => setState(() {
                _selectionMode = !_selectionMode;
                if (!_selectionMode) _selectedTaskIds.clear();
              }),
              child: Icon(
                _selectionMode
                    ? CupertinoIcons.xmark
                    : CupertinoIcons.checkmark_square,
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _quickAdd,
              child: const Icon(CupertinoIcons.plus),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (_undoVisible)
            if (_undoVisible)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _undoKind == 'delete'
                              ? 'Удалено: ${_undoDeleteIds.length}'
                              : 'Завершено: ${_undoDeleteIds.length}',
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: _performUndo,
                        child: const Text('Отменить'),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: _buildVerticalKanban(store),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalKanban(FocusStore store) {
    final colors = context.colors;
    final sections = [
      (TaskStatus.queue, 'Очередь'),
      (TaskStatus.inProgress, 'В работе'),
      (TaskStatus.done, 'Закрытые'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final (status, label) in sections) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.label,
                    ),
                  ),
                ),
                Text(
                  '${_countTasksByStatus(store, status)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.secondaryLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ..._tasksByStatus(store, status).map((task) {
            final selected = _selectedTaskIds.contains(task.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  if (_selectionMode)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => setState(() {
                          if (selected) {
                            _selectedTaskIds.remove(task.id);
                          } else {
                            _selectedTaskIds.add(task.id);
                          }
                        }),
                        child: Icon(
                          selected
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.circle,
                          color: selected
                              ? colors.accent
                              : colors.tertiaryLabel,
                        ),
                      ),
                    ),
                  Expanded(
                    child: _selectionMode
                        ? _TaskRow(
                            task: task,
                            store: store,
                            hexColor: _hexColor,
                            onTap: () => setState(() {
                              if (selected) {
                                _selectedTaskIds.remove(task.id);
                              } else {
                                _selectedTaskIds.add(task.id);
                              }
                            }),
                            onSwipeDone: () =>
                                store.moveTaskStatus(task.id, TaskStatus.done),
                            onSwipeProgress: () =>
                                store.moveTaskStatus(task.id, TaskStatus.inProgress),
                          )
                        : GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              CupertinoPageRoute(
                                builder: (_) => TaskDetailScreen(taskId: task.id),
                              ),
                            ),
                            onLongPress: () => setState(() {
                              _selectionMode = true;
                              _selectedTaskIds.add(task.id);
                            }),
                            child: _TaskRow(
                              task: task,
                              store: store,
                              hexColor: _hexColor,
                              onTap: () {},
                              onSwipeDone: () =>
                                  store.moveTaskStatus(task.id, TaskStatus.done),
                              onSwipeProgress: () =>
                                  store.moveTaskStatus(task.id, TaskStatus.inProgress),
                            ),
                          ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ],
    );
  }

  int _countTasksByStatus(FocusStore store, TaskStatus status) {
    return store.tasks.where((t) => !t.archived && t.status == status).length;
  }

  List<Task> _tasksByStatus(FocusStore store, TaskStatus status) {
    return store.tasks
        .where((t) =>
            !t.archived &&
            t.status == status &&
            _taskMatchesSearch(t, store))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  Widget _buildListView(FocusStore store) {
    final colors = context.colors;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: CupertinoSlidingSegmentedControl<int>(
            groupValue: _statusIndex,
            onValueChanged: (v) => setState(() => _statusIndex = v ?? 0),
            children: {
              0: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text('Все'),
              ),
              for (var i = 0; i < TaskStatus.values.length; i++)
                i + 1: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Text(TaskStatus.values[i].label),
                ),
            },
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              final tasks = _filteredTasks(store);
              if (tasks.isEmpty) {
                return EmptyState(
                  title: 'Нет задач',
                  message: _searchQuery.isEmpty
                      ? 'Нажмите +, чтобы создать задачу.'
                      : 'Ничего не найдено.',
                  tip: 'Нажмите +, чтобы создать задачу.',
                  art: Icon(
                    CupertinoIcons.checkmark_square,
                    size: 48,
                    color: colors.tertiaryLabel,
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  final selected = _selectedTaskIds.contains(task.id);
                  final row = _TaskRow(
                    task: task,
                    store: store,
                    hexColor: _hexColor,
                    onTap: _selectionMode
                        ? () => setState(() {
                            if (selected) {
                              _selectedTaskIds.remove(task.id);
                            } else {
                              _selectedTaskIds.add(task.id);
                            }
                          })
                        : () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => TaskDetailScreen(taskId: task.id),
                            ),
                          ),
                    onSwipeDone: () =>
                        store.moveTaskStatus(task.id, TaskStatus.done),
                    onSwipeProgress: () =>
                        store.moveTaskStatus(task.id, TaskStatus.inProgress),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        if (_selectionMode)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => setState(() {
                                if (selected) {
                                  _selectedTaskIds.remove(task.id);
                                } else {
                                  _selectedTaskIds.add(task.id);
                                }
                              }),
                              child: Icon(
                                selected
                                    ? CupertinoIcons.checkmark_circle_fill
                                    : CupertinoIcons.circle,
                                color: selected
                                    ? colors.accent
                                    : colors.tertiaryLabel,
                              ),
                            ),
                          ),
                        Expanded(
                          child: _selectionMode
                              ? row
                              : GestureDetector(
                                  onLongPress: () => setState(() {
                                    _selectionMode = true;
                                    _selectedTaskIds.add(task.id);
                                  }),
                                  child: Dismissible(
                                    key: ValueKey(task.id),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 16),
                                      decoration: BoxDecoration(
                                        color: colors.red.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        CupertinoIcons.delete,
                                        color: colors.red,
                                      ),
                                    ),
                                    confirmDismiss: (_) => showAppConfirm(
                                      context,
                                      title: 'Удалить задачу?',
                                      message:
                                          'Подзадачи и связи будут удалены.',
                                      destructive: true,
                                      confirmLabel: 'Удалить',
                                    ),
                                    onDismissed: (_) {
                                      context.read<FocusStore>().deleteTask(
                                        task.id,
                                      );
                                      _showDeleteUndo([task.id]);
                                    },
                                    child: row,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (_selectionMode && _selectedTaskIds.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MassChip(
                    label: 'Готово',
                    onTap: () => _runMassAction('done'),
                  ),
                  const SizedBox(width: 8),
                  _MassChip(
                    label: 'Перенести',
                    onTap: () => _runMassAction('move'),
                  ),
                  const SizedBox(width: 8),
                  _MassChip(
                    label: 'Проект',
                    onTap: () => _runMassAction('project'),
                  ),
                  const SizedBox(width: 8),
                  _MassChip(
                    label: 'Завтра',
                    onTap: () => _runMassAction('tomorrow'),
                  ),
                  if (_selectedTaskIds.length >= 2) ...[
                    const SizedBox(width: 8),
                    _MassChip(label: 'Объединить', onTap: _mergeSelectedTasks),
                  ],
                  const SizedBox(width: 8),
                  _MassChip(
                    label: 'Удалить',
                    onTap: () => _runMassAction('delete'),
                    destructive: true,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProcessView(FocusStore store) {
    final colors = context.colors;
    final isWide = MediaQuery.of(context).size.width >= 720;
    final columns =
        const [TaskStatus.queue, TaskStatus.inProgress, TaskStatus.done].map((
          status,
        ) {
          final tasks =
              store.tasks
                  .where(
                    (t) =>
                        !t.archived &&
                        t.status == status &&
                        _taskMatchesSearch(t, store),
                  )
                  .toList()
                ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return Container(
            width: isWide ? null : double.infinity,
            margin: const EdgeInsets.only(right: 10),
            child: DragTarget<Task>(
              onWillAcceptWithDetails: (_) => true,
              onAcceptWithDetails: (details) {
                store.moveTaskStatus(details.data.id, status);
              },
              builder: (context, candidateData, rejectedData) {
                final highlight = candidateData.isNotEmpty;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: highlight
                            ? colors.accent.withValues(alpha: 0.12)
                            : colors.cardElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _statusLabel(status),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${tasks.length}',
                            style: TextStyle(
                              color: context.colors.secondaryLabel,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: tasks.isEmpty
                          ? Center(
                              child: Text(
                                'Нет задач',
                                style: TextStyle(color: colors.tertiaryLabel),
                              ),
                            )
                          : ListView.builder(
                              scrollDirection: Axis.vertical,
                              physics: const ClampingScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: tasks.length,
                              itemBuilder: (context, i) {
                                final task = tasks[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: LongPressDraggable<Task>(
                                    data: task,
                                    feedback: Material(
                                      elevation: 4,
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 260,
                                        child: _TaskCard(
                                          task: task,
                                          store: store,
                                          hexColor: _hexColor,
                                        ),
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: 0.35,
                                      child: _TaskCard(
                                        task: task,
                                        store: store,
                                        hexColor: _hexColor,
                                      ),
                                    ),
                                    child: _TaskCard(
                                      task: task,
                                      store: store,
                                      hexColor: _hexColor,
                                      onTap: () => Navigator.of(context).push(
                                        CupertinoPageRoute(
                                          builder: (_) =>
                                              TaskDetailScreen(taskId: task.id),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          );
        }).toList();

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final column in columns) Expanded(child: column)],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        for (final column in columns) ...[
          SizedBox(height: 260, child: column),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildCalendarView(FocusStore store) {
    final colors = context.colors;
    final tasks = store.tasks
        .where((t) => !t.archived && _taskMatchesSearch(t, store))
        .toList();
    final withoutDate = tasks.where((t) => t.deadlineAt == null).toList();

    DateTime month = _calendarMonth ?? DateTime.now();
    month = DateTime(month.year, month.month, 1);
    final firstWeekday = month.weekday; // 1 Monday
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cells = <DateTime?>[];
    for (var i = 1; i < firstWeekday; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(month.year, month.month, d));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => setState(
                  () =>
                      _calendarMonth = DateTime(month.year, month.month - 1, 1),
                ),
                child: const Icon(CupertinoIcons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat('LLLL yyyy', 'ru').format(month),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => setState(
                  () =>
                      _calendarMonth = DateTime(month.year, month.month + 1, 1),
                ),
                child: const Icon(CupertinoIcons.chevron_right),
              ),
            ],
          ),
        ),
        if (withoutDate.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: withoutDate
                  .map(
                    (t) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: LongPressDraggable<Task>(
                        data: t,
                        feedback: _CalendarTaskChip(task: t, dragging: true),
                        child: _CalendarTaskChip(task: t),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 6),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: MediaQuery.of(context).size.width > 720
                  ? 1.15
                  : 0.78,
            ),
            itemCount: cells.length,
            itemBuilder: (context, index) {
              final day = cells[index];
              if (day == null) return const SizedBox.shrink();
              final dayTasks = tasks.where((t) {
                final d = t.deadlineAt;
                if (d == null) return false;
                return d.year == day.year &&
                    d.month == day.month &&
                    d.day == day.day;
              }).toList();
              return DragTarget<Task>(
                onWillAcceptWithDetails: (_) => true,
                onAcceptWithDetails: (details) {
                  final task = details.data;
                  final oldTime = task.deadlineAt;
                  final newDeadline = DateTime(
                    day.year,
                    day.month,
                    day.day,
                    oldTime?.hour ?? 18,
                    oldTime?.minute ?? 0,
                  );
                  context.read<FocusStore>().updateTask(
                    task.copyWith(deadlineAt: newDeadline),
                  );
                },
                builder: (context, candidateData, rejectedData) {
                  final highlight = candidateData.isNotEmpty;
                  final now = DateTime.now();
                  final isToday =
                      day.year == now.year &&
                      day.month == now.month &&
                      day.day == now.day;
                  return Container(
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: highlight
                          ? colors.accent.withValues(alpha: 0.12)
                          : (isToday
                                ? colors.accent.withValues(alpha: 0.06)
                                : Colors.transparent),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isToday ? colors.accent : colors.separator,
                        width: isToday ? 1.2 : 0.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isToday ? colors.accent : colors.label,
                          ),
                        ),
                        const SizedBox(height: 2),
                        ...dayTasks
                            .take(3)
                            .map(
                              (t) => Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: LongPressDraggable<Task>(
                                  data: t,
                                  feedback: _CalendarTaskChip(
                                    task: t,
                                    dragging: true,
                                  ),
                                  child: _CalendarTaskChip(task: t),
                                ),
                              ),
                            ),
                        if (dayTasks.length > 3)
                          Text(
                            '+${dayTasks.length - 3}',
                            style: TextStyle(
                              fontSize: 9,
                              color: context.colors.secondaryLabel,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- Filter & View Helpers (P.5, 7) ---

  Future<void> _showViewPicker() async {
    final colors = context.colors;
    final result = await showCupertinoModalPopup<String?>(
      context: context,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Вид списка'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('process'),
            child: Text('Канбан (процессы)',
                style: TextStyle(
                    color: _view == 'process' ? colors.accent : colors.label)),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('list'),
            child: Text('Простой список',
                style: TextStyle(
                    color: _view == 'list' ? colors.accent : colors.label)),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child: const Text('Отмена'),
        ),
      ),
    );
    if (result != null) setState(() => _view = result);
  }

  Future<void> _showFilterPicker() async {
    final colors = context.colors;
    final result = await showCupertinoModalPopup<int?>(
      context: context,
      builder: (mc) => CupertinoActionSheet(
        title: const Text('Фильтр по дате'),
        actions: List.generate(_dueFilterLabels.length, (i) {
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop(i),
            child: Text(_dueFilterLabels[i],
                style: TextStyle(
                    color: _dueFilterIndex == i ? colors.accent : colors.label)),
          );
        }),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child: const Text('Отмена'),
        ),
      ),
    );
    if (result != null) setState(() => _dueFilterIndex = result);
  }

  // --- Search Logic (P.6) ---

  Future<void> _showSearchDialog() async {
    final controller = TextEditingController();
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Поиск'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Название или тег...',
            onSubmitted: (value) {
              setState(() {
                _searchQuery = value.trim().toLowerCase();
              });
              Navigator.of(ctx).pop();
            },
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              setState(() {
                _searchQuery = controller.text.trim().toLowerCase();
              });
              Navigator.of(ctx).pop();
            },
            child: const Text('Найти'),
          ),
        ],
      ),
    );
  }

  // --- Multi-selection & Merge (P.8, 28) ---

  Future<void> _mergeSelectedTasks() async {
    if (_selectedTaskIds.isEmpty) return;

    final controller = TextEditingController();
    final name = await showCupertinoDialog<String?>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Объединить задачи'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Имя родительской задачи',
            autofocus: true,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Создать'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;

    final store = context.read<FocusStore>();
    final parentTask = await store.createTask(
      title: name,
    );

    for (final id in _selectedTaskIds) {
      final task = store.taskById(id);
      if (task != null) {
        await store.addSubtask(parentTask.id, task.title);
        await store.deleteTask(id);
      }
    }

    setState(() {
      _selectedTaskIds.clear();
      _selectionMode = false;
    });
  }
}

class _MassChip extends StatelessWidget {
  const _MassChip({
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: destructive
          ? colors.red.withValues(alpha: 0.12)
          : colors.cardElevated,
      borderRadius: BorderRadius.circular(99),
      onPressed: onTap,
      child: Text(
        label,
        style: TextStyle(
          color: destructive ? colors.red : colors.label,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.store,
    required this.hexColor,
    required this.onTap,
    required this.onSwipeDone,
    required this.onSwipeProgress,
  });

  final Task task;
  final FocusStore store;
  final Color Function(String) hexColor;
  final VoidCallback onTap;
  final VoidCallback onSwipeDone;
  final VoidCallback onSwipeProgress;

  Future<void> _handleFocusToggle(BuildContext context) async {
    if (task.status == TaskStatus.done) return;

    if (task.status == TaskStatus.inProgress) {
      final ok = await showAppConfirm(
        context,
        title: 'Завершить задачу?',
        message: 'Вы закончили работу над «${task.title}»?',
        confirmLabel: 'Да, закончил',
      );
      if (ok == true) {
        await store.moveTaskStatus(task.id, TaskStatus.done);
      }
    } else {
      await store.moveTaskStatus(task.id, TaskStatus.inProgress);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = store.projectById(task.projectId);
    final total = store.subtasksForTask(task.id).length;
    final done = store.subtaskDoneCount(task.id);
    final statusColor = switch (task.status) {
      TaskStatus.queue => colors.tertiaryLabel,
      TaskStatus.inProgress => colors.accent,
      TaskStatus.review => colors.orange,
      TaskStatus.done => colors.green,
    };
    final overdue =
        task.deadlineAt != null &&
        task.deadlineAt!.isBefore(DateTime.now()) &&
        task.status != TaskStatus.done;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (project != null)
            Container(
              width: double.infinity,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: hexColor(project.colorHex),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Deadline indicator circle (P.18)
              if (task.deadlineAt != null)
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: (overdue ? colors.red : colors.accent).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: overdue ? colors.red : colors.accent,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      DateFormat('d', 'ru').format(task.deadlineAt!),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: overdue ? colors.red : colors.accent,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: statusColor),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: task.status == TaskStatus.done
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.status == TaskStatus.done
                            ? colors.secondaryLabel
                            : colors.label,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (project != null)
                          Text(
                            project.name,
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 12,
                            ),
                          ),
                        if (task.deadlineAt != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (overdue ? colors.red : colors.accent)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              DateFormat(
                                'd MMM',
                                'ru',
                              ).format(task.deadlineAt!),
                              style: TextStyle(
                                color: overdue ? colors.red : colors.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (total > 0)
                          Text(
                            '$done/$total',
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 12,
                            ),
                          ),
                        if (task.pinned)
                          Icon(
                            CupertinoIcons.paperclip,
                            size: 12,
                            color: colors.accent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // Pinned button (P.12)
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () =>
                    store.updateTask(task.copyWith(pinned: !task.pinned)),
                child: Icon(
                  task.pinned ? CupertinoIcons.paperclip : CupertinoIcons.paperclip,
                  size: 16,
                  color: task.pinned ? colors.accent : colors.tertiaryLabel,
                ),
              ),
              // Focus Toggle Button (P.4)
              if (task.status != TaskStatus.done)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => _handleFocusToggle(context),
                  child: Icon(
                    task.status == TaskStatus.inProgress
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.play_circle_fill,
                    size: 22,
                    color: task.status == TaskStatus.inProgress
                        ? colors.green
                        : colors.accent,
                  ),
                ),
              if (task.priority == TaskPriority.high ||
                  task.priority == TaskPriority.urgent)
                Icon(
                  CupertinoIcons.exclamationmark,
                  size: 14,
                  color: colors.red,
                ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarTaskChip extends StatelessWidget {
  const _CalendarTaskChip({required this.task, this.dragging = false});

  final Task task;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      elevation: dragging ? 4 : 0,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            color: colors.accent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.store,
    required this.hexColor,
    this.onTap,
  });

  final Task task;
  final FocusStore store;
  final Color Function(String) hexColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = store.projectById(task.projectId);
    final total = store.subtasksForTask(task.id).length;
    final done = store.subtaskDoneCount(task.id);
    final overdue =
        task.deadlineAt != null &&
        task.deadlineAt!.isBefore(DateTime.now()) &&
        task.status != TaskStatus.done;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (project != null)
            Container(
              width: double.infinity,
              height: 4,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: hexColor(project.colorHex),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration: task.status == TaskStatus.done
                        ? TextDecoration.lineThrough
                        : null,
                    color: task.status == TaskStatus.done
                        ? colors.secondaryLabel
                        : colors.label,
                  ),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () =>
                    store.updateTask(task.copyWith(pinned: !task.pinned)),
                child: Icon(
                  task.pinned ? CupertinoIcons.paperclip : CupertinoIcons.paperclip,
                  size: 14,
                  color: task.pinned ? colors.accent : colors.tertiaryLabel,
                ),
              ),
              if (task.status != TaskStatus.done)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () async {
                    if (task.status == TaskStatus.inProgress) {
                      final ok = await showAppConfirm(
                        context,
                        title: 'Завершить задачу?',
                        message: task.title,
                        confirmLabel: 'Готово',
                      );
                      if (!ok || !context.mounted) return;
                      await store.moveTaskStatus(task.id, TaskStatus.done);
                    } else {
                      await store.moveTaskStatus(
                        task.id,
                        TaskStatus.inProgress,
                      );
                    }
                  },
                  child: Icon(
                    task.status == TaskStatus.inProgress
                        ? CupertinoIcons.checkmark_circle
                        : CupertinoIcons.play_fill,
                    size: 16,
                    color: colors.accent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (task.priority == TaskPriority.high ||
                  task.priority == TaskPriority.urgent) ...[
                Icon(
                  CupertinoIcons.exclamationmark,
                  size: 12,
                  color: colors.red,
                ),
                const SizedBox(width: 4),
              ],
              if (task.deadlineAt != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (overdue ? colors.red : colors.accent).withValues(
                      alpha: 0.12,
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    DateFormat('d MMM', 'ru').format(task.deadlineAt!),
                    style: TextStyle(
                      color: overdue ? colors.red : colors.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const Spacer(),
              if (total > 0)
                Text(
                  '$done/$total',
                  style: TextStyle(
                    color: context.colors.secondaryLabel,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          if (total > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ProgressBar(value: total > 0 ? done / total : 0),
            ),
        ],
      ),
    );
  }
}
