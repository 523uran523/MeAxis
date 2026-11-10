import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors, Material;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/task_phrase_parser.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/task.dart';
import '../../../state/finance_store.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import 'task_detail_screen.dart';
import '../../../../l10n/app_localizations.dart';

enum _TaskView { process, list, calendar }

extension on _TaskView {
  String label(BuildContext context) => switch (this) {
    _TaskView.process => AppLocalizations.of(context)!.tskProcesses,
    _TaskView.list => AppLocalizations.of(context)!.tskList,
    _TaskView.calendar => AppLocalizations.of(context)!.tskCalendar,
  };

  IconData get icon => switch (this) {
    _TaskView.process => CupertinoIcons.square_grid_2x2,
    _TaskView.list => CupertinoIcons.list_bullet,
    _TaskView.calendar => CupertinoIcons.calendar,
  };

}

_TaskView _taskViewFromKey(String key) => switch (key) {
  'list' => _TaskView.list,
  'calendar' => _TaskView.calendar,
  _ => _TaskView.list,
};

enum _TaskSort { manual, deadline, priority, project }

extension on _TaskSort {
  String label(BuildContext context) => switch (this) {
    _TaskSort.manual => AppLocalizations.of(context)!.tskSortManual,
    _TaskSort.deadline => AppLocalizations.of(context)!.tskSortDeadline,
    _TaskSort.priority => AppLocalizations.of(context)!.tskSortPriority,
    _TaskSort.project => AppLocalizations.of(context)!.tskSortProject,
  };
}

enum _DueFilter { all, today, tomorrow, overdue, noDate }

extension on _DueFilter {
  String label(BuildContext context) => switch (this) {
    _DueFilter.all => AppLocalizations.of(context)!.tskFilterAll,
    _DueFilter.today => AppLocalizations.of(context)!.tskFilterToday,
    _DueFilter.tomorrow => AppLocalizations.of(context)!.tskFilterTomorrow,
    _DueFilter.overdue => AppLocalizations.of(context)!.tskFilterOverdue,
    _DueFilter.noDate => AppLocalizations.of(context)!.tskFilterNoDate,
  };
}





/// Non-nullable wrapper so that [AppDropdown] can hold "all values" options.
class _Pick<T> {
  const _Pick(this.value, this.label);

  final T value;
  final String label;

  String labelOf(BuildContext context) => label;

  @override
  bool operator ==(Object other) => other is _Pick<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

_Pick<T> _pickOf<T>(List<_Pick<T>> options, T value) =>
    options.firstWhere((o) => o.value == value, orElse: () => options.first);

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, this.initialView = 'process'});

  final String initialView;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TaskView _view = _TaskView.process;
  TaskStatus? _statusFilter;
  _TaskSort _sort = _TaskSort.manual;
  _DueFilter _dueFilter = _DueFilter.all;
  bool _selectionMode = false;
  final Set<String> _selectedTaskIds = <String>{};
  final Set<TaskPriority> _filterPriorities = <TaskPriority>{};
  final Set<String> _filterProjectIds = <String>{};
  final Set<String> _filterTagIds = <String>{};
  String? _assigneeFilterId;
  String? _assigneeRoleFilter;
  DateTime? _calendarMonth;
  Set<String> _undoDeleteIds = const <String>{};
  Map<String, Task> _undoPreviousTasks = const <String, Task>{};
  String _undoKind = '';
  Timer? _undoTimer;
  bool _undoVisible = false;
  bool _searchOpen = false;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _view = _taskViewFromKey(widget.initialView);
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // --- search ---

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchQuery = '';
        _searchController.clear();
      }
    });
    if (_searchOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  // --- filters ---

  bool get _hasActiveFilters =>
      _statusFilter != null ||
      _dueFilter != _DueFilter.all ||
      _sort != _TaskSort.manual ||
      _filterPriorities.isNotEmpty ||
      _filterProjectIds.isNotEmpty ||
      _filterTagIds.isNotEmpty ||
      _assigneeFilterId != null ||
      _assigneeRoleFilter != null;

  int get _activeFilterCount {
    var count = 0;
    if (_statusFilter != null) count++;
    if (_dueFilter != _DueFilter.all) count++;
    if (_sort != _TaskSort.manual) count++;
    if (_filterPriorities.isNotEmpty) count++;
    if (_filterProjectIds.isNotEmpty) count++;
    if (_filterTagIds.isNotEmpty) count++;
    if (_assigneeFilterId != null) count++;
    if (_assigneeRoleFilter != null) count++;
    return count;
  }

  void _resetFilters() {
    setState(() {
      _statusFilter = null;
      _dueFilter = _DueFilter.all;
      _sort = _TaskSort.manual;
      _filterPriorities.clear();
      _filterProjectIds.clear();
      _filterTagIds.clear();
      _assigneeFilterId = null;
      _assigneeRoleFilter = null;
    });
  }

  Future<void> _openFilters() async {
    final store = context.read<FocusStore>();
    final finance = context.read<FinanceStore>();

    final statusOptions = <_Pick<TaskStatus?>>[
       _Pick(null, AppLocalizations.of(context)!.tskAllStatuses),
      for (final status in TaskStatus.values) _Pick(status, status.label(context)),
    ];
    final dueOptions = <_Pick<_DueFilter>>[
      for (final value in _DueFilter.values) _Pick(value, value.label(context)),
    ];
    final sortOptions = <_Pick<_TaskSort>>[
      for (final value in _TaskSort.values) _Pick(value, value.label(context)),
    ];
    final memberOptions = <_Pick<String?>>[
       _Pick(null, AppLocalizations.of(context)!.tskAll),
      for (final member in finance.activeMembers)
        _Pick(member.id, member.name),
    ];
    final roleOptions = <_Pick<String?>>[
       _Pick(null, AppLocalizations.of(context)!.tskAll),
       _Pick('adult', AppLocalizations.of(context)!.tskAdults),
       _Pick('child', AppLocalizations.of(context)!.tskChildren),
    ];
    final colors = context.colors;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void update(VoidCallback fn) {
              fn();
              setSheetState(() {});
              setState(() {});
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.82,
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: SheetHandle()),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)!.tskFiltersSort,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: colors.label,
                            ),
                          ),
                        ),
                        if (_hasActiveFilters)
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => update(_resetFilters),
                            child: Text(
                              AppLocalizations.of(context)!.tskReset,
                              style: TextStyle(
                                fontSize: AppText.body,
                                color: colors.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: AppDropdown<_Pick<TaskStatus?>>(
                                  label: AppLocalizations.of(context)!.tskBulkStatus,
                                  icon: CupertinoIcons.circle_grid_hex,
                                  options: statusOptions,
                                  selected: _pickOf(
                                    statusOptions,
                                    _statusFilter,
                                  ),
                                  labelOf: (option) => option.labelOf(context),
                                  onChanged: (option) => update(
                                    () => _statusFilter = option.value,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppDropdown<_Pick<_DueFilter>>(
                                  label: AppLocalizations.of(context)!.tskFilterDue,
                                  icon: CupertinoIcons.clock,
                                  options: dueOptions,
                                  selected: _pickOf(dueOptions, _dueFilter),
                                  labelOf: (option) => option.labelOf(context),
                                  onChanged: (option) => update(
                                    () => _dueFilter = option.value,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: AppDropdown<_Pick<String?>>(
                                  label: AppLocalizations.of(context)!.tskFilterAssignee,
                                  icon: CupertinoIcons.person,
                                  options: memberOptions,
                                  selected: _pickOf(
                                    memberOptions,
                                    _assigneeFilterId,
                                  ),
                                  labelOf: (option) => option.labelOf(context),
                                  onChanged: (option) => update(
                                    () => _assigneeFilterId = option.value,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppDropdown<_Pick<String?>>(
                                  label: AppLocalizations.of(context)!.tskFilterRole,
                                  icon: CupertinoIcons.person_2,
                                  options: roleOptions,
                                  selected: _pickOf(
                                    roleOptions,
                                    _assigneeRoleFilter,
                                  ),
                                  labelOf: (option) => option.labelOf(context),
                                  onChanged: (option) => update(
                                    () => _assigneeRoleFilter = option.value,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppDropdown<_Pick<_TaskSort>>(
                            label: AppLocalizations.of(context)!.tskSort,
                            icon: CupertinoIcons.sort_down,
                            options: sortOptions,
                            selected: _pickOf(sortOptions, _sort),
                            labelOf: (option) => option.labelOf(context),
                            onChanged: (option) =>
                                update(() => _sort = option.value),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                           SectionLabel(AppLocalizations.of(context)!.tskPriority),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final priority in TaskPriority.values)
                                AppChip(
                                  label: priority.label(context),
                                  selected: _filterPriorities.contains(
                                    priority,
                                  ),
                                  color: _priorityColor(colors, priority),
                                  onTap: () => update(() {
                                    if (!_filterPriorities.remove(priority)) {
                                      _filterPriorities.add(priority);
                                    }
                                  }),
                                ),
                            ],
                          ),
                          if (store.projects.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xl),
                             SectionLabel(AppLocalizations.of(context)!.tskProjects),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final project in store.projects)
                                  AppChip(
                                    label: project.name,
                                    icon: CupertinoIcons.folder,
                                    selected: _filterProjectIds.contains(
                                      project.id,
                                    ),
                                    color: colorFromHex(project.colorHex),
                                    onTap: () => update(() {
                                      if (!_filterProjectIds.remove(
                                        project.id,
                                      )) {
                                        _filterProjectIds.add(project.id);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                          ],
                          if (store.tags.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xl),
                             SectionLabel(AppLocalizations.of(context)!.tskTags),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final tag in store.tags)
                                  AppChip(
                                    label: tag.name,
                                    icon: CupertinoIcons.tag,
                                    selected: _filterTagIds.contains(tag.id),
                                    color: colorFromHex(tag.colorHex),
                                    onTap: () => update(() {
                                      if (!_filterTagIds.remove(tag.id)) {
                                        _filterTagIds.add(tag.id);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PrimaryButton(
                      label: AppLocalizations.of(context)!.tskApply,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showViewPicker() async {
    final colors = context.colors;
    final picked = await showCupertinoModalPopup<_TaskView>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: Text(AppLocalizations.of(context)!.tskView),
        actions: [
          for (final view in _TaskView.values)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheetContext).pop(view),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    view.icon,
                    size: 16,
                    color: view == _view ? colors.accent : colors.label,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    view.label(context),
                    style: TextStyle(
                      fontWeight: view == _view
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: view == _view ? colors.accent : colors.label,
                    ),
                  ),
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: Text(AppLocalizations.of(context)!.tskCancel),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _view = picked);
  }

  // --- task helpers ---

  List<Task> _filteredTasks(
    FocusStore store, {
    bool applyStatus = true,
    TaskKind? kind,
  }) {
    var list = store.tasks.where((t) => !t.archived).toList();
    if (kind != null) {
      list = list.where((t) => t.kind == kind).toList();
    }
    if (applyStatus && _statusFilter != null) {
      list = list.where((t) => t.status == _statusFilter).toList();
    }
    if (_assigneeFilterId != null) {
      list = list.where((t) => t.memberId == _assigneeFilterId).toList();
    }
    if (_assigneeRoleFilter != null) {
      list = list
          .where((t) => _memberHasRole(t.memberId, _assigneeRoleFilter!))
          .toList();
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    switch (_dueFilter) {
      case _DueFilter.today:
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
        break;
      case _DueFilter.tomorrow:
        final tomorrow = start.add(const Duration(days: 1));
        list = list
            .where(
              (t) =>
                  t.deadlineAt != null &&
                  t.deadlineAt!.isAfter(tomorrow.subtract(const Duration(days: 1))) &&
                  t.deadlineAt!.isBefore(tomorrow.add(const Duration(days: 1))),
            )
            .toList();
        break;
      case _DueFilter.overdue:
        list = list
            .where((t) => t.deadlineAt != null && t.deadlineAt!.isBefore(start))
            .toList();
        break;
      case _DueFilter.noDate:
        list = list.where((t) => t.deadlineAt == null).toList();
        break;
      case _DueFilter.all:
        break;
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
    final query = _searchQuery.trim();
    if (query.isNotEmpty) {
      list = list.where((t) => _taskMatchesSearch(t, store)).toList();
    }
    switch (_sort) {
      case _TaskSort.deadline:
        list.sort((a, b) {
          final ad = a.deadlineAt;
          final bd = b.deadlineAt;
          if (ad == null && bd == null) {
            return a.sortOrder.compareTo(b.sortOrder);
          }
          if (ad == null) return 1;
          if (bd == null) return -1;
          return ad.compareTo(bd);
        });
        break;
      case _TaskSort.priority:
        list.sort((a, b) {
          final byPriority = b.priority.index.compareTo(a.priority.index);
          if (byPriority != 0) return byPriority;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case _TaskSort.project:
        list.sort((a, b) {
          final an = store.projectById(a.projectId)?.name ?? '';
          final bn = store.projectById(b.projectId)?.name ?? '';
          final byProject = an.toLowerCase().compareTo(bn.toLowerCase());
          if (byProject != 0) return byProject;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case _TaskSort.manual:
        list.sort((a, b) {
          if (a.status != b.status) {
            return a.status.index.compareTo(b.status.index);
          }
          return a.sortOrder.compareTo(b.sortOrder);
        });
    }
    return list;
  }

  bool _memberHasRole(String? memberId, String role) {
    if (memberId == null) return false;
    final finance = context.read<FinanceStore>();
    final member = [...finance.members, ...finance.archivedMembers]
        .where((m) => m.id == memberId)
        .firstOrNull;
    return member?.role == role;
  }

  bool _taskMatchesSearch(Task task, FocusStore store) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    if (task.title.toLowerCase().contains(query)) return true;
    if (task.description.toLowerCase().contains(query)) return true;
    final project = store.projectById(task.projectId);
    if (project != null && project.name.toLowerCase().contains(query)) {
      return true;
    }
    final tagIds = store.taskTagIdsForTask(task.id);
    return store.tags.any(
      (tag) => tagIds.contains(tag.id) && tag.name.toLowerCase().contains(query),
    );
  }

  Future<void> _openTask(Task task) async {
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TaskDetailScreen(taskId: task.id),
      ),
    );
  }

  Future<void> _toggleDone(Task task) async {
    final store = context.read<FocusStore>();
    await store.moveTaskStatus(
      task.id,
      task.status == TaskStatus.done ? TaskStatus.queue : TaskStatus.done,
    );
  }

  void _toggleSelection(String taskId) {
    setState(() {
      if (!_selectedTaskIds.remove(taskId)) _selectedTaskIds.add(taskId);
    });
  }

  Future<void> _showTaskActions(Task task) async {
    final store = context.read<FocusStore>();
    final action = await showAppActionSheet<String>(
      context,
      title: task.title,
      options: const [
        'open',
        'progress',
        'done',
        'pin',
        'move',
        'delete',
      ],
      labelOf: (value) => switch (value) {
        'open' => AppLocalizations.of(context)!.tskActionOpen,
        'progress' => AppLocalizations.of(context)!.tskActionProgress,
        'done' => AppLocalizations.of(context)!.tskActionDone,
        'pin' => task.pinned ? AppLocalizations.of(context)!.tskActionUnpin : AppLocalizations.of(context)!.tskActionPin,
        'move' => AppLocalizations.of(context)!.tskActionMove,
        _ => AppLocalizations.of(context)!.tskActionDelete,
      },
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'open':
        await _openTask(task);
        break;
      case 'progress':
        await store.moveTaskStatus(task.id, TaskStatus.inProgress);
        break;
      case 'done':
        await store.moveTaskStatus(task.id, TaskStatus.done);
        break;
      case 'pin':
        await store.updateTask(task.copyWith(pinned: !task.pinned));
        break;
      case 'move':
        await _moveTask(task);
        break;
      case 'delete':
        await _deleteTask(task);
        break;
    }
  }

  Future<void> _moveTask(Task task) async {
    final store = context.read<FocusStore>();
    final status = await showAppActionSheet<TaskStatus>(
      context,
      title: AppLocalizations.of(context)!.tskMoveTask,
      options: TaskStatus.values,
      selected: task.status,
      labelOf: (value) => value.label(context),
    );
    if (status == null || !mounted) return;
    await store.moveTaskStatus(task.id, status);
  }

  Future<void> _deleteTask(Task task) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.tskDeleteTaskQ,
      message: AppLocalizations.of(context)!.tskDeleteTaskDesc(task.title),
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.tskDelete,
    );
    if (!ok) return;
    await store.deleteTask(task.id);
    if (!mounted) return;
    _showDeleteUndo([task.id]);
  }

  // --- undo ---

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

  // --- mass actions ---

  Future<void> _runMassAction(String action) async {
    final store = context.read<FocusStore>();
    final selected = _selectedTaskIds.toList();
    if (selected.isEmpty) return;

    switch (action) {
      case 'done':
        final previous = <String, Task>{};
        for (final id in selected) {
          final task = store.taskById(id);
          if (task != null) previous[id] = task;
        }
        for (final id in selected) {
          await store.moveTaskStatus(id, TaskStatus.done);
        }
        _showCompleteUndo(previous);
        break;
      case 'delete':
        final ok = await showAppConfirm(
          context,
          title: AppLocalizations.of(context)!.tskDeleteTasksQ,
          message: AppLocalizations.of(context)!.tskDeleteTasksDesc,
          destructive: true,
          confirmLabel: AppLocalizations.of(context)!.tskDelete,
        );
        if (!ok) return;
        for (final id in selected) {
          await store.deleteTask(id);
        }
        _showDeleteUndo(selected);
        break;
      case 'move':
        final status = await showAppActionSheet<TaskStatus>(
          context,
          title: AppLocalizations.of(context)!.tskNewStatus,
          options: TaskStatus.values,
          labelOf: (value) => value.label(context),
        );
        if (status == null) return;
        for (final id in selected) {
          await store.moveTaskStatus(id, status);
        }
        break;
      case 'project':
        final projects = store.projects;
        final picked = await showAppActionSheet<_Pick<String?>>(
          context,
          title: AppLocalizations.of(context)!.tskProject,
          options: [
             _Pick(null, AppLocalizations.of(context)!.tskNoProject),
            for (final project in projects) _Pick(project.id, project.name),
          ],
          labelOf: (option) => option.labelOf(context),
        );
        if (picked == null) return;
        for (final id in selected) {
          final task = store.taskById(id);
          if (task != null) {
            await store.updateTask(task.copyWith(projectId: picked.value));
          }
        }
        break;
      case 'tomorrow':
        final now = DateTime.now();
        final next = DateTime(now.year, now.month, now.day + 1, 18);
        for (final id in selected) {
          final task = store.taskById(id);
          if (task != null) {
            await store.updateTask(task.copyWith(deadlineAt: next));
          }
        }
        break;
      case 'merge':
        await _mergeSelected(store);
        break;
    }
    if (mounted) {
      setState(() {
        _selectedTaskIds.clear();
        _selectionMode = false;
      });
    }
  }

  Future<void> _mergeSelected(FocusStore store) async {
    if (_selectedTaskIds.length < 2) return;
    final controller = TextEditingController();
    final title = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(AppLocalizations.of(context)!.tskMergeTasks),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: CupertinoTextField(
            controller: controller,
            placeholder: AppLocalizations.of(context)!.tskNewTaskName,
            autofocus: true,
            onSubmitted: (value) =>
                Navigator.of(dialogContext).pop(value.trim()),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.tskCancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(AppLocalizations.of(context)!.tskCreate),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty || !mounted) return;

    final selectedTasks = _selectedTaskIds
        .map(store.taskById)
        .whereType<Task>()
        .toList();
    final parent = await store.createTask(title: title);
    for (final task in selectedTasks) {
      await store.addSubtask(parent.id, task.title);
      await store.archiveTask(task.id, true);
    }
  }

  // --- quick add ---

  Future<void> _quickAdd() async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController();
    final raw = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(AppLocalizations.of(context)!.tskNewTask),
        content: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CupertinoTextField(
                controller: controller,
                autofocus: true,
                placeholder: AppLocalizations.of(context)!.tskTaskHint,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                AppLocalizations.of(context)!.tskHints,
                style: TextStyle(
                  fontSize: AppText.caption,
                  height: 1.3,
                  color: context.colors.secondaryLabel,
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.tskCancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(AppLocalizations.of(context)!.tskCreate),
          ),
        ],
      ),
    );
    controller.dispose();
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return;
    if (!await Limits.task(context)) return;
    if (!mounted) return;
    final parsed = const TaskPhraseParser().parse(value);
    final task = await store.createTask(
      title: parsed.title,
      priority: parsed.priority,
      deadlineAt: parsed.deadlineAt,
      durationMinutes: parsed.durationMinutes,
      repeat: parsed.repeat,
      tagNames: parsed.tags,
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TaskDetailScreen(taskId: task.id),
      ),
    );
  }

  // --- build ---

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();
    final colors = context.colors;
    final total = _filteredTasks(store, kind: TaskKind.task).length;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.tskTitle),
        backgroundColor: colors.bar,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _NavIconButton(
              icon: _searchOpen
                  ? CupertinoIcons.xmark
                  : CupertinoIcons.search,
              label: _searchOpen ? AppLocalizations.of(context)!.tskCloseSearch : AppLocalizations.of(context)!.tskSearch,
              onPressed: _toggleSearch,
            ),
            _NavIconButton(
              icon: CupertinoIcons.slider_horizontal_3,
              label: AppLocalizations.of(context)!.tskFiltersLabel,
              onPressed: _openFilters,
              showDot: _hasActiveFilters,
            ),
            _NavIconButton(
              icon: _selectionMode
                  ? CupertinoIcons.xmark
                  : CupertinoIcons.checkmark_square,
              label: _selectionMode ? AppLocalizations.of(context)!.tskExitSelection : AppLocalizations.of(context)!.tskSelectMultiple,
              onPressed: () => setState(() {
                _selectionMode = !_selectionMode;
                if (!_selectionMode) _selectedTaskIds.clear();
              }),
            ),
            _NavIconButton(
              icon: CupertinoIcons.plus,
              label: AppLocalizations.of(context)!.tskNewTaskBtn,
              onPressed: _quickAdd,
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (_undoVisible) _buildUndoBanner(colors),
            if (_searchOpen) _buildSearchBar(colors),
            _buildToolbar(colors, total),
            if (_view == _TaskView.list) _buildDueFilterChips(colors),
            Expanded(
              child: switch (_view) {
                _TaskView.list => _buildListView(store),
                _TaskView.calendar => _buildCalendarView(store),
                _TaskView.process => _buildProcessView(store),
              },
            ),
            if (_selectionMode && _selectedTaskIds.isNotEmpty)
              _buildSelectionBar(colors),
          ],
        ),
      ),
    );
  }

  Widget _buildUndoBanner(AppColors colors) {
    final count = _undoDeleteIds.length;
    final label = _undoKind == 'delete'
        ? AppLocalizations.of(context)!.tskDeletedCount(count)
        : AppLocalizations.of(context)!.tskCompletedCount(count);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: AppCard(
        color: colors.cardElevated,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.arrow_uturn_left,
              size: 15,
              color: colors.secondaryLabel,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: AppText.subhead, color: colors.label),
              ),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              onPressed: _performUndo,
              child: Text(
                AppLocalizations.of(context)!.tskCancelAction,
                style: TextStyle(
                  fontSize: AppText.subhead,
                  fontWeight: FontWeight.w600,
                  color: colors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: CupertinoSearchTextField(
              controller: _searchController,
              focusNode: _searchFocus,
              placeholder: AppLocalizations.of(context)!.tskSearchHint,
              prefixIcon: const Icon(CupertinoIcons.search, size: 18),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            onPressed: _toggleSearch,
            child: Text(
              AppLocalizations.of(context)!.tskCancelAction,
              style: TextStyle(fontSize: AppText.body, color: colors.accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(AppColors colors, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          AppChip(
            label: _view.label(context),
            icon: _view.icon,
            onTap: _showViewPicker,
          ),
          const SizedBox(width: AppSpacing.sm),
          AppChip(
            label: _activeFilterCount == 0
                ? AppLocalizations.of(context)!.tskFiltersLabel
                : AppLocalizations.of(context)!.tskFiltersWithCount(_activeFilterCount),
            icon: CupertinoIcons.slider_horizontal_3,
            selected: _hasActiveFilters,
            onTap: _openFilters,
          ),
          const Spacer(),
          Text(
            AppLocalizations.of(context)!.tskTaskCount(
              total,
              pluralRu(total, [
                AppLocalizations.of(context)!.tskWord1,
                AppLocalizations.of(context)!.tskWord2,
                AppLocalizations.of(context)!.tskWordMany,
              ]),
            ),
            style: TextStyle(
              fontSize: AppText.caption,
              color: colors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDueFilterChips(AppColors colors) {
    final options = <_DueFilter>[
      _DueFilter.all,
      _DueFilter.today,
      _DueFilter.tomorrow,
      _DueFilter.overdue,
      _DueFilter.noDate,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final filter in options)
            AppChip(
              label: filter.label(context),
              selected: _dueFilter == filter,
              onTap: () => setState(() => _dueFilter = filter),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectionBar(AppColors colors) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.bar,
        border: Border(top: BorderSide(color: colors.separator, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  AppLocalizations.of(context)!.tskSelectedCount(
                    _selectedTaskIds.length,
                  ),
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    fontWeight: FontWeight.w600,
                    color: colors.label,
                  ),
                ),
                const Spacer(),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(_selectedTaskIds.clear),
                  child: Text(
                    AppLocalizations.of(context)!.tskClearSelection,
                    style: TextStyle(
                      fontSize: AppText.subhead,
                      color: colors.accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MassAction(
                    label: AppLocalizations.of(context)!.tskApply,
                    icon: CupertinoIcons.checkmark_alt,
                    onTap: () => _runMassAction('done'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _MassAction(
                    label: AppLocalizations.of(context)!.tskBulkStatus,
                    icon: CupertinoIcons.arrow_right_arrow_left,
                    onTap: () => _runMassAction('move'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _MassAction(
                    label: AppLocalizations.of(context)!.tskBulkProject,
                    icon: CupertinoIcons.folder,
                    onTap: () => _runMassAction('project'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _MassAction(
                    label: AppLocalizations.of(context)!.tskBulkTomorrow,
                    icon: CupertinoIcons.calendar,
                    onTap: () => _runMassAction('tomorrow'),
                  ),
                  if (_selectedTaskIds.length >= 2) ...[
                    const SizedBox(width: AppSpacing.sm),
                    _MassAction(
                      label: AppLocalizations.of(context)!.tskBulkMerge,
                      icon: CupertinoIcons.link,
                      onTap: () => _runMassAction('merge'),
                    ),
                  ],
                  const SizedBox(width: AppSpacing.sm),
                  _MassAction(
                    label: AppLocalizations.of(context)!.tskBulkDelete,
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onTap: () => _runMassAction('delete'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- list ---

  Widget _buildListView(FocusStore store) {
    final colors = context.colors;
    final tasks = _filteredTasks(store, kind: TaskKind.task);

    if (tasks.isEmpty) {
      return EmptyState(
        title: _hasActiveFilters || _searchQuery.isNotEmpty
            ? AppLocalizations.of(context)!.tskNothingFound
            : AppLocalizations.of(context)!.tskNoTasks,
        message: _hasActiveFilters || _searchQuery.isNotEmpty
            ? AppLocalizations.of(context)!.tskChangeFilters
            : AppLocalizations.of(context)!.tskAddTaskHint,
        art: Icon(
          CupertinoIcons.checkmark_square,
          size: 46,
          color: colors.tertiaryLabel,
        ),
        actions: [
          PrimaryButton(
            label: AppLocalizations.of(context)!.tskCreateTask,
            icon: CupertinoIcons.plus,
            onPressed: _quickAdd,
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        final row = _TaskRow(
          task: task,
          store: store,
          selectionMode: _selectionMode,
          selected: _selectedTaskIds.contains(task.id),
          onTap: _selectionMode
              ? () => _toggleSelection(task.id)
              : () => _openTask(task),
          onToggleDone: () => _toggleDone(task),
          onActions: () => _showTaskActions(task),
        );

        final card = _selectionMode
            ? row
            : Dismissible(
                key: ValueKey(task.id),
                direction:
                    (_isChildRestricted(context) ||
                        _taskBelongsToChild(context, task))
                    ? DismissDirection.none
                    : DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colors.tint(colors.red, 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Icon(CupertinoIcons.trash, color: colors.red),
                ),
                confirmDismiss: (_) => showAppConfirm(
                  context,
                  title: AppLocalizations.of(context)!.tskDeleteTaskQ,
                  message: AppLocalizations.of(context)!.tskDeleteConfirmDesc,
                  destructive: true,
                  confirmLabel: AppLocalizations.of(context)!.tskDelete,
                ),
                onDismissed: (_) async {
                  await store.deleteTask(task.id);
                  if (mounted) _showDeleteUndo([task.id]);
                },
                child: GestureDetector(
                  onLongPress: () => setState(() {
                    _selectionMode = true;
                    _selectedTaskIds.add(task.id);
                  }),
                  child: row,
                ),
              );

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: card,
        );
      },
    );
  }

  // --- kanban ---

  Widget _buildProcessView(FocusStore store) {
    final colors = context.colors;
    final tasks = _filteredTasks(
      store,
      applyStatus: false,
      kind: TaskKind.task,
    );
    final isWide = MediaQuery.of(context).size.width >= 720;

    if (isWide) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      final todayTasks = <Task>[];
      final tomorrowTasks = <Task>[];
      final laterTasks = <Task>[];
      for (final t in tasks) {
        final d = t.deadlineAt;
        if (d == null) {
          laterTasks.add(t);
        } else if (d.year == today.year && d.month == today.month && d.day == today.day) {
          todayTasks.add(t);
        } else if (d.year == tomorrow.year && d.month == tomorrow.month && d.day == tomorrow.day) {
          tomorrowTasks.add(t);
        } else {
          laterTasks.add(t);
        }
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildKanbanColumn(store, null, todayTasks, colors, scrollable: true, title: AppLocalizations.of(context)!.tskKanbanToday),
          const SizedBox(width: AppSpacing.sm),
          _buildKanbanColumn(store, null, tomorrowTasks, colors, scrollable: true, title: AppLocalizations.of(context)!.tskKanbanTomorrow),
          const SizedBox(width: AppSpacing.sm),
          _buildKanbanColumn(store, null, laterTasks, colors, scrollable: true, title: AppLocalizations.of(context)!.tskKanbanLater),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        for (final status in TaskStatus.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: _buildKanbanColumn(
              store,
              status,
              tasks.where((t) => t.status == status).toList(),
              colors,
              scrollable: false,
            ),
          ),
      ],
    );
  }

  Widget _buildKanbanColumn(
    FocusStore store,
    TaskStatus? status,
    List<Task> tasks,
    AppColors colors, {
    required bool scrollable,
    String? title,
  }) {
    tasks.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final isDueView = status == null;
    final colColor = status == null ? colors.accent : _statusColor(colors, status);
    final colTitle = title ?? (status != null ? _statusLabel(context, status) : '');

    return DragTarget<Task>(
      onWillAcceptWithDetails: (details) => !isDueView && details.data.status != status,
      onAcceptWithDetails: (details) {
        if (isDueView) return;
        store.moveTaskStatus(details.data.id, status);
      },
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        final header = Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: highlighted
                ? colors.tint(colColor, 0.16)
                : colors.cardElevated,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: colColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  colTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    fontWeight: FontWeight.w600,
                    color: colors.label,
                  ),
                ),
              ),
              Text(
                '${tasks.length}',
                style: TextStyle(
                  fontSize: AppText.caption,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
        );

        final body = tasks.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  AppLocalizations.of(context)!.tskEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
              )
            : Column(
                children: [
                  for (final task in tasks)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: LongPressDraggable<Task>(
                        data: task,
                        feedback: Material(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: 260,
                            child: _TaskCard(task: task, store: store),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.35,
                          child: _TaskCard(task: task, store: store),
                        ),
                        child: _TaskCard(
                          task: task,
                          store: store,
                          onTap: () => _openTask(task),
                        ),
                      ),
                    ),
                ],
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (scrollable)
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: body,
                ),
              )
            else
              body,
          ],
        );
      },
    );
  }

  // --- calendar ---

  Widget _buildCalendarView(FocusStore store) {
    final colors = context.colors;
    final tasks = _filteredTasks(store);
    final withoutDate = tasks.where((t) => t.deadlineAt == null).toList();

    var month = _calendarMonth ?? DateTime.now();
    month = DateTime(month.year, month.month, 1);
    final cells = <DateTime?>[];
    for (var i = 1; i < month.weekday; i++) {
      cells.add(null);
    }
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    for (var day = 1; day <= daysInMonth; day++) {
      cells.add(DateTime(month.year, month.month, day));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final monthLabel = DateFormat('LLLL yyyy', 'ru').format(month);
    final today = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        Row(
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => setState(
                () => _calendarMonth = DateTime(month.year, month.month - 1),
              ),
              child: Icon(
                CupertinoIcons.chevron_left,
                size: 18,
                color: colors.accent,
              ),
            ),
            Expanded(
              child: Text(
                '${monthLabel[0].toUpperCase()}${monthLabel.substring(1)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppText.headline,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: colors.label,
                ),
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => setState(
                () => _calendarMonth = DateTime(month.year, month.month + 1),
              ),
              child: Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                color: colors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final name in AppLocalizations.of(context)!.tskWeekdayNames.split(', '))
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w600,
                    color: colors.tertiaryLabel,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.66,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: cells.length,
            itemBuilder: (context, index) {
              final day = cells[index];
              if (day == null) return const SizedBox.shrink();
              final dayTasks = tasks
                  .where(
                    (t) =>
                        t.deadlineAt != null &&
                        t.deadlineAt!.year == day.year &&
                        t.deadlineAt!.month == day.month &&
                        t.deadlineAt!.day == day.day,
                  )
                  .toList();
              final isToday =
                  day.year == today.year &&
                  day.month == today.month &&
                  day.day == today.day;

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
                  store.updateTask(task.copyWith(deadlineAt: newDeadline));
                },
                builder: (context, candidateData, rejectedData) {
                  final highlighted = candidateData.isNotEmpty;
                  return Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: highlighted
                          ? colors.tint(colors.accent, 0.14)
                          : (isToday
                                ? colors.tint(colors.accent, 0.07)
                                : Colors.transparent),
                      borderRadius: BorderRadius.circular(AppRadius.chip - 2),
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
                            fontSize: AppText.caption,
                            fontWeight: isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isToday ? colors.accent : colors.label,
                          ),
                        ),
                        const SizedBox(height: 2),
                        for (final task in dayTasks.take(2))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: GestureDetector(
                              onTap: () => _openTask(task),
                              child: LongPressDraggable<Task>(
                                data: task,
                                feedback: _CalendarTaskChip(
                                  task: task,
                                  dragging: true,
                                ),
                                child: _CalendarTaskChip(task: task),
                              ),
                            ),
                          ),
                        if (dayTasks.length > 2)
                          Text(
                            '+${dayTasks.length - 2}',
                            style: TextStyle(
                              fontSize: 9,
                              color: colors.secondaryLabel,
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
        if (withoutDate.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
           SectionLabel(AppLocalizations.of(context)!.tskFilterNoDate),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final task in withoutDate)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: GestureDetector(
                      onTap: () => _openTask(task),
                      child: LongPressDraggable<Task>(
                        data: task,
                        feedback: _CalendarTaskChip(task: task, dragging: true),
                        child: _CalendarTaskChip(task: task),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// --- shared helpers ---

String _statusLabel(BuildContext context, TaskStatus status) => switch (status) {
  TaskStatus.queue => AppLocalizations.of(context)!.tskStatusNew,
  TaskStatus.inProgress => AppLocalizations.of(context)!.tskStatusProgress,
  TaskStatus.review => AppLocalizations.of(context)!.tskStatusReview,
  TaskStatus.done => AppLocalizations.of(context)!.tskStatusDone,
};

Color _statusColor(AppColors colors, TaskStatus status) => switch (status) {
  TaskStatus.queue => colors.tertiaryLabel,
  TaskStatus.inProgress => colors.accent,
  TaskStatus.review => colors.orange,
  TaskStatus.done => colors.green,
};

Color _priorityColor(AppColors colors, TaskPriority priority) =>
    switch (priority) {
      TaskPriority.low => colors.secondaryLabel,
      TaskPriority.medium => colors.accent,
      TaskPriority.high => colors.orange,
      TaskPriority.urgent => colors.red,
    };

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

bool _taskBelongsToChild(BuildContext context, Task task) {
  if (task.memberId == null) return false;
  final member = context
      .read<FinanceStore>()
      .members
      .where((m) => m.id == task.memberId)
      .firstOrNull;
  return member?.isChild ?? false;
}

// --- widgets ---

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.showDot = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        onPressed: onPressed,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, size: 22, color: colors.accent),
            if (showDot)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MassAction extends StatelessWidget {
  const _MassAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = destructive ? colors.red : colors.label;
    return Semantics(
      button: true,
      label: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 44),
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: destructive
                ? colors.tint(colors.red, 0.1)
                : colors.tint(colors.secondaryLabel, 0.09),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: tint),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: AppText.footnote,
                  fontWeight: FontWeight.w500,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.store,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onToggleDone,
    required this.onActions,
  });

  final Task task;
  final FocusStore store;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = task.status == TaskStatus.done;
    final project = store.projectById(task.projectId);
    final total = store.subtasksForTask(task.id).length;
    final doneSubtasks = store.subtaskDoneCount(task.id);
    final deadline = task.deadlineAt;
    final overdue =
        deadline != null && deadline.isBefore(DateTime.now()) && !done;
    final member = task.memberId == null
        ? null
        : context
              .read<FinanceStore>()
              .members
              .where((m) => m.id == task.memberId)
              .firstOrNull;

    final leading = selectionMode
        ? Icon(
            selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            size: 22,
            color: selected ? colors.accent : colors.tertiaryLabel,
          )
        : Semantics(
            button: true,
            label: done ? AppLocalizations.of(context)!.tskReturnToWork : AppLocalizations.of(context)!.tskCompleteTask,
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(28, 44),
              onPressed: onToggleDone,
              child: Icon(
                done
                    ? CupertinoIcons.checkmark_circle_fill
                    : (task.status == TaskStatus.inProgress
                          ? CupertinoIcons.play_circle
                          : CupertinoIcons.circle),
                size: 24,
                color: done
                    ? colors.green
                    : _statusColor(colors, task.status),
              ),
            ),
          );

    final subtitleParts = <String>[
      if (project != null) project.name,
      if (total > 0) AppLocalizations.of(context)!.tskSubtasksProgress(doneSubtasks, total),
      if (task.pinned) AppLocalizations.of(context)!.tskPinned,
    ];

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 34, child: Center(child: leading)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    height: 1.25,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? colors.secondaryLabel : colors.label,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppText.caption,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
                if (deadline != null ||
                    task.priority == TaskPriority.high ||
                    task.priority == TaskPriority.urgent ||
                    member != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (deadline != null)
                        Pill(
                          overdue
                              ? AppLocalizations.of(context)!.tskOverdue(
                                  formatDay(deadline),
                                )
                              : formatDay(deadline),
                          color: overdue ? colors.red : colors.accent,
                          icon: overdue
                              ? CupertinoIcons.exclamationmark
                              : CupertinoIcons.clock,
                        ),
                      if (task.priority == TaskPriority.high ||
                          task.priority == TaskPriority.urgent)
                        Pill(
                          task.priority.label(context),
                          color: _priorityColor(colors, task.priority),
                        ),
                      if (member != null)
                        Pill(member.name, color: Color(member.color)),
                    ],
                  ),
                ],
                if (total > 0) ...[
                  const SizedBox(height: 6),
                  ProgressBar(
                    value: doneSubtasks / total,
                    height: 4,
                    color: doneSubtasks == total ? colors.green : colors.accent,
                    semanticLabel: AppLocalizations.of(context)!.tskSubtasksLabel,
                  ),
                ],
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            minimumSize: const Size(32, 44),
            onPressed: onActions,
            child: Icon(
              CupertinoIcons.ellipsis_vertical,
              size: 16,
              color: colors.tertiaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.store, this.onTap});

  final Task task;
  final FocusStore store;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = store.projectById(task.projectId);
    final total = store.subtasksForTask(task.id).length;
    final doneSubtasks = store.subtaskDoneCount(task.id);
    final done = task.status == TaskStatus.done;
    final deadline = task.deadlineAt;
    final overdue =
        deadline != null && deadline.isBefore(DateTime.now()) && !done;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (project != null) ...[
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colorFromHex(project.colorHex),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 1),
                Expanded(
                  child: Text(
                    project.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppText.caption,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
                if (task.pinned)
                  Icon(
                    CupertinoIcons.paperclip,
                    size: 11,
                    color: colors.accent,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            task.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.2,
              decoration: done ? TextDecoration.lineThrough : null,
              color: done ? colors.secondaryLabel : colors.label,
            ),
          ),
          if (deadline != null ||
              task.priority == TaskPriority.high ||
              task.priority == TaskPriority.urgent) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (deadline != null)
                  Pill(
                    formatDay(deadline),
                    color: overdue ? colors.red : colors.accent,
                    icon: overdue
                        ? CupertinoIcons.exclamationmark
                        : CupertinoIcons.clock,
                  ),
                if (task.priority == TaskPriority.high ||
                    task.priority == TaskPriority.urgent)
                  Pill(
                    task.priority.label(context),
                    color: _priorityColor(colors, task.priority),
                  ),
              ],
            ),
          ],
          if (total > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ProgressBar(
                    value: doneSubtasks / total,
                    height: 4,
                    color: doneSubtasks == total
                        ? colors.green
                        : colors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$doneSubtasks/$total',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ],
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
    // Событие в календаре визуально отличается от дела: своя иконка и цвет.
    final tint = task.isEvent ? colors.purple : colors.accent;
    return Material(
      color: Colors.transparent,
      elevation: dragging ? 4 : 0,
      borderRadius: BorderRadius.circular(AppRadius.chip - 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: colors.tint(tint, 0.14),
          borderRadius: BorderRadius.circular(AppRadius.chip - 4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (task.isEvent) ...[
              Icon(CupertinoIcons.calendar, size: 8, color: tint),
              const SizedBox(width: 2),
            ],
            Flexible(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: tint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
