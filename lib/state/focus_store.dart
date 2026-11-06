import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

import '../core/sync_row_applier.dart';
import '../core/task_reminder_service.dart';
import '../core/calculators/habit_quant_calculator.dart';
import '../core/utils/app_utils.dart';
import '../data/app_database.dart';
import '../data/schema/sync_tables.dart';

import 'package:sqflite/sqflite.dart';

import '../data/models/focus_session.dart';
import '../data/models/project.dart';
import '../data/models/subtask.dart';
import '../data/models/tag.dart';
import '../data/models/task.dart';
import '../data/models/task_reminder.dart';
import '../data/repositories/focus_goal_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../data/models/habit.dart';
import '../data/repositories/project_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/subtask_repository.dart';
import '../data/repositories/tag_repository.dart';
import '../data/repositories/task_reminder_repository.dart';
import '../data/repositories/task_member_repository.dart';
import '../data/repositories/task_repository.dart';
import 'settings_controller.dart';

class FocusStore extends ChangeNotifier {
  FocusStore(this._appDatabase, this.settings) {
    _sessionRepository = SessionRepository(_appDatabase.database);
    _goalRepository = FocusGoalRepository(_appDatabase.database);
    _taskRepository = TaskRepository(_appDatabase.database);
    _subtaskRepository = SubtaskRepository(_appDatabase.database);
    _tagRepository = TagRepository(_appDatabase.database);
    _projectRepository = ProjectRepository(_appDatabase.database);
    _taskReminderRepository = TaskReminderRepository(_appDatabase.database);
    _habitRepository = HabitRepository(_appDatabase.database);
    _taskMemberRepository = TaskMemberRepository(_appDatabase.database);
  }

  final AppDatabase _appDatabase;
  final SettingsController settings;

  static const SyncRowApplier _applier = SyncRowApplier(
    tables: focusSyncTables,
    softDeleteTables: softDeleteSyncTables,
    compositeKeys: compositeSyncKeys,
  );

  late final SessionRepository _sessionRepository;
  late final FocusGoalRepository _goalRepository;
  late final TaskRepository _taskRepository;
  late final SubtaskRepository _subtaskRepository;
  late final TagRepository _tagRepository;
  late final ProjectRepository _projectRepository;
  late final TaskReminderRepository _taskReminderRepository;
  late final HabitRepository _habitRepository;
  late final TaskMemberRepository _taskMemberRepository;

  List<FocusSession> _sessions = [];
  Map<String, int> _goals = {};
  List<Task> _tasks = [];
  List<Subtask> _subtasks = [];
  List<Tag> _tags = [];
  List<Project> _projects = [];
  List<TaskReminder> _taskReminders = [];
  List<Habit> _habits = [];
  List<Map<String, Object?>> _habitCheckins = <Map<String, Object?>>[];
  Map<String, List<String>> _taskTagIds = {};
  Map<String, List<String>> _taskMemberIds = {};
  final Map<String, String> _taskSearchText = {};

  Map<TaskStatus, List<Task>>? _tasksByStatusCache;
  List<Task>? _todaysTasksCache;
  Map<String, int>? _topTagsCache;

  String? _focusTaskId;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<FocusSession> get sessions => List.unmodifiable(_sessions);
  List<Task> get tasks =>
      List.unmodifiable(_tasks.where((t) => !t.isDeleted).toList());
  List<Task> get trashedTasks =>
      List.unmodifiable(_tasks.where((t) => t.isDeleted).toList());
  List<Habit> get habits =>
      List.unmodifiable(_habits.where((h) => !h.archived).toList());
  List<Habit> get archivedHabits =>
      List.unmodifiable(_habits.where((h) => h.archived).toList());
  List<Habit> get allHabits => List.unmodifiable(_habits);
  List<TaskReminder> get taskReminders => List.unmodifiable(_taskReminders);
  List<String> taskTagIdsForTask(String taskId) =>
      List.unmodifiable(_taskTagIds[taskId] ?? const <String>[]);
  List<String> taskMemberIdsForTask(String taskId) =>
      List.unmodifiable(_taskMemberIds[taskId] ?? const <String>[]);

  /// Задачи-дела: события не участвуют в канбане и статистике фокуса.
  List<Task> get workTasks =>
      _tasks.where((task) => !task.isEvent).toList(growable: false);

  /// События календаря.
  List<Task> get events =>
      _tasks.where((task) => task.isEvent).toList(growable: false);
  String taskSearchText(String taskId) => _taskSearchText[taskId] ?? '';
  List<Subtask> get subtasks => List.unmodifiable(_subtasks);
  List<Tag> get tags => List.unmodifiable(_tags);
  List<Project> get projects => List.unmodifiable(_projects);
  String? get focusTaskId => _focusTaskId;

  void setFocusTaskId(String? id) {
    _focusTaskId = id;
    notifyListeners();
  }

  void clearFocusTaskRequest() {
    if (_focusTaskId != null) {
      _focusTaskId = null;
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    _tasksByStatusCache = null;
    _todaysTasksCache = null;
    _topTagsCache = null;
    super.notifyListeners();
  }

  int goalFor(String period) => _goals[period] ?? (period == 'day' ? 60 : 300);

  // --- sessions stats ---
  int minutesForDay(DateTime day) {
    final key = dayKey(day);
    return _sessions
        .where((s) => dayKey(s.startedAt) == key)
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }

  int sessionsForDay(DateTime day) {
    final key = dayKey(day);
    return _sessions.where((s) => dayKey(s.startedAt) == key).length;
  }

  List<FocusSession> sessionsForDayList(DateTime day) {
    final key = dayKey(day);
    return _sessions.where((s) => dayKey(s.startedAt) == key).toList();
  }

  Map<String, int> topTags({int limit = 5}) {
    if (_topTagsCache != null && _topTagsCache!.length <= limit) {
      return Map<String, int>.from(_topTagsCache!);
    }
    final counts = <String, int>{};
    for (final s in _sessions) {
      final tag = s.tag?.trim();
      if (tag == null || tag.isEmpty) continue;
      counts[tag] = (counts[tag] ?? 0) + s.durationMinutes;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final result = Map<String, int>.fromEntries(sorted.take(limit));
    _topTagsCache = Map<String, int>.from(result);
    return result;
  }

  int streakDays() {
    if (_sessions.isEmpty) return 0;
    final activeDays = <String>{};
    for (final s in _sessions) {
      if (s.completed) activeDays.add(dayKey(s.startedAt));
    }
    if (activeDays.isEmpty) return 0;
    var cursor = DateTime.now();
    if (!activeDays.contains(dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!activeDays.contains(dayKey(cursor))) return 0;
    }
    var count = 0;
    while (activeDays.contains(dayKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  // --- task helpers ---
  List<Task> tasksByStatus(TaskStatus status, {bool includeArchived = false}) {
    final cache = _tasksByStatusCache ??= <TaskStatus, List<Task>>{};
    final key = includeArchived ? status : status;
    // Cache only the common non-archived variant by status.
    if (!includeArchived && cache.containsKey(key)) {
      return List<Task>.from(cache[key]!);
    }
    final list = _tasks.where((t) {
      if (t.isDeleted) return false;
      if (t.isEvent) return false;
      if (t.status != status) return false;
      if (!includeArchived && t.archived) return false;
      return true;
    }).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (!includeArchived) {
      cache[status] = List<Task>.from(list);
    }
    return list;
  }

  List<Task> todaysTasks() {
    if (_todaysTasksCache != null) return List<Task>.from(_todaysTasksCache!);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));
    final list =
        _tasks.where((t) {
          if (t.archived) return false;
          // Событие — это встреча в календаре, а не дело в очереди дня.
          if (t.isEvent) return false;
          if (t.status == TaskStatus.done) return false;
          if (t.status == TaskStatus.inProgress) return true;
          if (t.deadlineAt == null) return false;
          return t.deadlineAt!.isAfter(
                start.subtract(const Duration(seconds: 1)),
              ) &&
              t.deadlineAt!.isBefore(end);
        }).toList()..sort((a, b) {
          if (a.status == TaskStatus.inProgress &&
              b.status != TaskStatus.inProgress) {
            return -1;
          }
          if (b.status == TaskStatus.inProgress &&
              a.status != TaskStatus.inProgress) {
            return 1;
          }
          final pa = a.priority.index;
          final pb = b.priority.index;
          if (pa != pb) return pb.compareTo(pa); // high first
          if (a.deadlineAt == null && b.deadlineAt == null) return 0;
          if (a.deadlineAt == null) return 1;
          if (b.deadlineAt == null) return -1;
          return a.deadlineAt!.compareTo(b.deadlineAt!);
        });
    _todaysTasksCache = List<Task>.from(list);
    return List<Task>.from(list);
  }

  Project? projectById(String? id) {
    if (id == null) return null;
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  Task? taskById(String? id) {
    if (id == null) return null;
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<Subtask> subtasksForTask(String taskId) {
    final list = _subtasks.where((s) => s.taskId == taskId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  int subtaskDoneCount(String taskId) {
    final list = subtasksForTask(taskId);
    return list.where((s) => s.done).length;
  }

  List<Tag> tagsForTask(String taskId) {
    // _tags linked via tag ids not stored in Task; load from repository? We maintain tags all and task_tags not mirrored except through repository calls.
    // For simplicity return all tags that are linked; fetch lazily in UI via store.tagIdsForTask.
    return _tags;
  }

  Future<List<String>> tagIdsForTask(String taskId) async {
    return _tagRepository.tagIdsForTask(taskId);
  }

  List<FocusSession> sessionsForTask(String taskId) {
    return _sessions.where((s) => s.taskId == taskId).toList();
  }

  int minutesForTask(String taskId) {
    return _sessions
        .where((s) => s.taskId == taskId)
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }

  // --- load ---
  Future<void> load() async {
    _sessions = await _sessionRepository.getAll();
    _goals = await _goalRepository.getAll();
    if (!_goals.containsKey('day')) {
      await _goalRepository.set('day', 60);
      _goals['day'] = 60;
    }
    if (!_goals.containsKey('week')) {
      await _goalRepository.set('week', 300);
      _goals['week'] = 300;
    }
    _projects = await _projectRepository.getAll();
    if (_projects.isEmpty) {
      final now = DateTime.now();
      final defaultProject = Project(
        id: newId(),
        name: 'Личное',
        colorHex: '#007AFF',
        createdAt: now,
      );
      await _projectRepository.upsert(defaultProject);
      _projects = [defaultProject];
    }
    await _taskRepository.purgeTrash();
    _tasks = await _taskRepository.getAll(includeDeleted: true);
    _subtasks = await _subtaskRepository.getAll();
    _tags = await _tagRepository.getAll();
    final tagMap = await _tagRepository.tagIdsByTask();
    _taskTagIds = {
      for (final entry in tagMap.entries)
        entry.key: List<String>.from(entry.value),
    };
    for (final task in _tasks) {
      _taskTagIds.putIfAbsent(task.id, () => const <String>[]);
    }
    final memberMap = await _taskMemberRepository.allMembers();
    _taskMemberIds = {
      for (final entry in memberMap.entries)
        entry.key: List<String>.from(entry.value),
    };
    for (final task in _tasks) {
      _taskMemberIds.putIfAbsent(task.id, () => const <String>[]);
    }
    _taskReminders = await _taskReminderRepository.getAll();
    _habits = await _habitRepository.all(includeArchived: true);
    _habitCheckins = await _habitRepository.allCheckins();
    final subtasksByTask = <String, List<Subtask>>{};
    for (final subtask in _subtasks) {
      (subtasksByTask[subtask.taskId] ??= <Subtask>[]).add(subtask);
    }
    final notesByTask = <String, List<String>>{};
    for (final session in _sessions) {
      if (session.taskId == null) continue;
      (notesByTask[session.taskId!] ??= <String>[]).add(session.note ?? '');
    }
    for (final task in _tasks) {
      final ids = _taskTagIds[task.id] ?? const <String>[];
      final tagNames = _tags
          .where((t) => ids.contains(t.id))
          .map((t) => t.name)
          .join(' ');
      final subtaskNames = (subtasksByTask[task.id] ?? const <Subtask>[])
          .map((s) => s.title)
          .join(' ');
      final sessionNotes = (notesByTask[task.id] ?? const <String>[]).join(' ');
      _taskSearchText[task.id] =
          '${task.title} ${task.description} $tagNames $subtaskNames $sessionNotes'
              .toLowerCase();
    }
    await _rebuildFtsIndex();
    _loaded = true;
    notifyListeners();
  }

  // --- session persistence ---
  Future<void> saveSession(FocusSession session) async {
    await _sessionRepository.save(session);
    _sessions = [session, ..._sessions]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    if (session.taskId != null) {
      _rebuildTaskSearchText(session.taskId!);
      await _syncFtsTask(session.taskId!);
    }
    notifyListeners();
  }

  Future<void> deleteSession(String id) async {
    await _sessionRepository.delete(id);
    _sessions = _sessions.where((s) => s.id != id).toList();
    notifyListeners();
  }

  Future<void> setGoal(String period, int targetMinutes) async {
    if (targetMinutes <= 0) return;
    await _goalRepository.set(period, targetMinutes);
    _goals = {..._goals, period: targetMinutes};
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _sessionRepository.deleteAll();
    _sessions = [];
    notifyListeners();
  }

  // --- tasks ---
  Future<Task> createTask({
    required String title,
    String? projectId,
    String? memberId,
    TaskPriority priority = TaskPriority.medium,
    DateTime? deadlineAt,
    String description = '',
    int? durationMinutes,
    RepeatRule? repeat,
    List<String> tagNames = const <String>[],
    TaskKind kind = TaskKind.task,
    List<String> memberIds = const <String>[],
  }) async {
    final now = DateTime.now();
    // sort order: append to queue column
    final queueTasks = _tasks
        .where((t) => t.status == TaskStatus.queue && !t.archived)
        .toList();
    final maxSort = queueTasks.isEmpty
        ? 0.0
        : queueTasks.map((t) => t.sortOrder).reduce((a, b) => a > b ? a : b);
    final task = Task(
      id: newId(),
      projectId: projectId ?? _projects.firstOrNull?.id,
      memberId: memberId,
      title: title.trim(),
      description: description,
      status: TaskStatus.queue,
      priority: priority,
      deadlineAt: deadlineAt,
      durationMinutes: durationMinutes,
      sortOrder: maxSort + 1000.0,
      createdAt: now,
      updatedAt: now,
      repeat: repeat,
      kind: kind,
    );
    await _taskRepository.save(task);
    _tasks = [task, ..._tasks];
    _taskTagIds[task.id] = const <String>[];
    _taskMemberIds[task.id] = const <String>[];
    if (memberIds.isNotEmpty) {
      await _taskMemberRepository.setMembersForTask(task.id, memberIds);
      _taskMemberIds[task.id] = List<String>.from(memberIds);
    }
    if (tagNames.isNotEmpty) {
      final ids = <String>[];
      for (final name in tagNames) {
        final tag = await createTag(name);
        if (tag.id.isNotEmpty) ids.add(tag.id);
      }
      if (ids.isNotEmpty) {
        await _tagRepository.setTagsForTask(task.id, ids);
        _taskTagIds[task.id] = ids;
      }
    }
    _rebuildTaskSearchText(task.id);
    await _syncFtsTask(task.id);
    notifyListeners();
    return task;
  }

  Future<void> updateTask(Task task) async {
    final oldTask = _tasks.firstWhere(
      (t) => t.id == task.id,
      orElse: () => task,
    );
    final updated = task.copyWith(updatedAt: DateTime.now());
    await _taskRepository.save(updated);
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx == -1) {
      _tasks = [updated, ..._tasks];
    } else {
      _tasks[idx] = updated;
    }
    _rebuildTaskSearchText(updated.id);
    await _syncFtsTask(updated.id);
    if (updated.status == TaskStatus.done &&
        oldTask.status != TaskStatus.done) {
      await _maybeSpawnRepeat(oldTask, TaskStatus.done);
    }
    notifyListeners();
  }

  /// Состав участников задачи или события.
  Future<void> setTaskMembers(String taskId, List<String> memberIds) async {
    final unique = <String>{...memberIds}.toList(growable: false);
    await _taskMemberRepository.setMembersForTask(taskId, unique);
    _taskMemberIds[taskId] = unique;
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await _taskRepository.moveToTrash(id);
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _tasks[idx] = _tasks[idx].copyWith(
        deletedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    _taskTagIds.remove(id);
    _taskMemberIds.remove(id);
    _taskSearchText.remove(id);
    try {
      await _appDatabase.database.delete(
        'foc_tasks_fts',
        where: 'task_id = ?',
        whereArgs: [id],
      );
    } catch (_) {
      // FTS table unavailable — search falls back to in-memory text.
    }
    notifyListeners();
  }

  Future<void> restoreTask(String id) async {
    await _taskRepository.restore(id);
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _tasks[idx] = _tasks[idx].copyWith(
        deletedAt: null,
        updatedAt: DateTime.now(),
      );
      if (!_taskTagIds.containsKey(id)) {
        _taskTagIds[id] = await _tagRepository.tagIdsForTask(id);
      }
      _rebuildTaskSearchText(id);
      await _syncFtsTask(id);
    }
    notifyListeners();
  }

  Future<void> purgeTask(String id) async {
    await _subtaskRepository.deleteForTask(id);
    await _tagRepository.setTagsForTask(id, []);
    await _taskReminderRepository.deleteForTask(id);
    await _taskRepository.delete(id);
    _tasks = _tasks.where((t) => t.id != id).toList();
    _subtasks = _subtasks.where((s) => s.taskId != id).toList();
    _taskReminders = _taskReminders.where((r) => r.taskId != id).toList();
    _taskTagIds.remove(id);
    _taskMemberIds.remove(id);
    _taskSearchText.remove(id);
    try {
      await _appDatabase.database.delete(
        'foc_tasks_fts',
        where: 'task_id = ?',
        whereArgs: [id],
      );
    } catch (_) {
      // FTS table unavailable — search falls back to in-memory text.
    }
    notifyListeners();
  }

  Future<void> archiveTask(String id, bool value) async {
    await _taskRepository.archive(id, value);
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _tasks[idx] = _tasks[idx].copyWith(
        archived: value,
        updatedAt: DateTime.now(),
      );
    }
    notifyListeners();
  }

  Future<void> moveTaskStatus(String taskId, TaskStatus newStatus) async {
    final task = _tasks.firstWhere(
      (t) => t.id == taskId,
      orElse: () => throw StateError('task not found'),
    );
    // append to end of destination column
    final dest =
        _tasks
            .where(
              (t) => t.id != taskId && t.status == newStatus && !t.archived,
            )
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    double targetSort;
    if (dest.isEmpty) {
      targetSort = 1000.0;
    } else {
      targetSort = dest.last.sortOrder + 1000.0;
    }
    DateTime? completedAt = task.completedAt;
    if (newStatus == TaskStatus.done && task.status != TaskStatus.done) {
      completedAt = DateTime.now();
    } else if (newStatus != TaskStatus.done) {
      completedAt = null;
    }
    final updated = task.copyWith(
      status: newStatus,
      sortOrder: targetSort,
      completedAt: completedAt,
      updatedAt: DateTime.now(),
    );
    await _taskRepository.save(updated);
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) _tasks[idx] = updated;
    if (newStatus == TaskStatus.done && task.status != TaskStatus.done) {
      await _maybeSpawnRepeat(task, newStatus);
    }
    notifyListeners();
  }

  Future<void> moveTaskToIndex(
    String taskId,
    TaskStatus newStatus,
    int insertIndex,
  ) async {
    final task = _tasks.firstWhere(
      (t) => t.id == taskId,
      orElse: () => throw StateError('task not found'),
    );
    final dest =
        _tasks
            .where(
              (t) => t.id != taskId && t.status == newStatus && !t.archived,
            )
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    double targetSort;
    if (dest.isEmpty) {
      targetSort = 1000.0;
    } else {
      final idx = insertIndex.clamp(0, dest.length);
      if (idx == 0) {
        targetSort = dest.first.sortOrder - 1000.0;
      } else if (idx >= dest.length) {
        targetSort = dest.last.sortOrder + 1000.0;
      } else {
        targetSort = (dest[idx - 1].sortOrder + dest[idx].sortOrder) / 2.0;
        // collision check
        if ((dest[idx].sortOrder - dest[idx - 1].sortOrder).abs() < 0.001) {
          // reindex destination
          for (var i = 0; i < dest.length; i++) {
            dest[i] = dest[i].copyWith(sortOrder: (i + 1) * 1000.0);
            await _taskRepository.save(dest[i]);
            final j = _tasks.indexWhere((t) => t.id == dest[i].id);
            if (j != -1) _tasks[j] = dest[i];
          }
          // recompute target
          final left = dest[insertIndex - 1].sortOrder;
          final right = insertIndex < dest.length
              ? dest[insertIndex].sortOrder
              : left + 2000.0;
          targetSort = (left + right) / 2.0;
        }
      }
    }

    DateTime? completedAt = task.completedAt;
    if (newStatus == TaskStatus.done && task.status != TaskStatus.done) {
      completedAt = DateTime.now();
    } else if (newStatus != TaskStatus.done) {
      completedAt = null;
    }
    final updated = task.copyWith(
      status: newStatus,
      sortOrder: targetSort,
      completedAt: completedAt,
      updatedAt: DateTime.now(),
    );
    await _taskRepository.save(updated);
    final i = _tasks.indexWhere((t) => t.id == updated.id);
    if (i != -1) _tasks[i] = updated;
    if (newStatus == TaskStatus.done && task.status != TaskStatus.done) {
      await _maybeSpawnRepeat(task, newStatus);
    }
    notifyListeners();
  }

  Future<void> skipTaskOccurrence(String taskId) async {
    final task = _tasks.firstWhere(
      (t) => t.id == taskId,
      orElse: () => throw StateError('task not found'),
    );
    final repeat = task.repeat;
    if (repeat == null) return;
    final next = _nextRepeatOccurrence(task);
    if (next == null) return;
    if (repeat.endAt != null && next.isAfter(repeat.endAt!)) return;
    if (repeat.endCount != null && repeat.occurrence >= repeat.endCount!) {
      return;
    }

    DateTime? nextStart;
    if (task.startAt != null && task.deadlineAt != null) {
      nextStart = next.subtract(task.deadlineAt!.difference(task.startAt!));
    }
    final updated = task.copyWith(
      deadlineAt: next,
      startAt: nextStart ?? task.startAt,
      repeat: repeat.copyWith(occurrence: repeat.occurrence + 1),
      updatedAt: DateTime.now(),
    );
    await _taskRepository.save(updated);
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) _tasks[idx] = updated;
    notifyListeners();
  }

  Future<void> _maybeSpawnRepeat(Task task, TaskStatus newStatus) async {
    final repeat = task.repeat;
    if (repeat == null ||
        newStatus != TaskStatus.done ||
        task.status == TaskStatus.done) {
      return;
    }
    if (repeat.endCount != null && repeat.occurrence >= repeat.endCount!) {
      return;
    }
    final next = _nextRepeatOccurrence(task);
    if (next == null) return;
    if (repeat.endAt != null && next.isAfter(repeat.endAt!)) return;

    final q = _tasks
        .where(
          (t) => t.status == TaskStatus.queue && !t.archived && !t.isDeleted,
        )
        .toList();
    final maxSort = q.isEmpty
        ? 0.0
        : q.map((t) => t.sortOrder).reduce((a, b) => a > b ? a : b);
    final now = DateTime.now();
    final durationShift = (task.startAt != null && task.deadlineAt != null)
        ? task.deadlineAt!.difference(task.startAt!)
        : null;
    final nextStart = (task.startAt != null && durationShift != null)
        ? next.subtract(durationShift)
        : durationShift == null && task.startAt != null
        ? next
        : null;

    // Ротация: следующее повторение достаётся следующему в списке исполнителей.
    final rotation = task.rotationMemberIds;
    final nextMemberId = rotation.isEmpty
        ? task.memberId
        : rotation[repeat.occurrence % rotation.length];

    final nextTask = Task(
      id: newId(),
      projectId: task.projectId,
      memberId: nextMemberId,
      title: task.title,
      description: task.description,
      status: TaskStatus.queue,
      priority: task.priority,
      deadlineAt: next,
      startAt: nextStart,
      allDay: task.allDay,
      durationMinutes: task.durationMinutes,
      sortOrder: maxSort + 1000.0,
      createdAt: now,
      updatedAt: now,
      pinned: task.pinned,
      repeat: repeat.copyWith(occurrence: repeat.occurrence + 1),
      archived: false,
      kind: task.kind,
      rotationMemberIds: rotation,
    );
    await _taskRepository.save(nextTask);
    _tasks = [nextTask, ..._tasks];
    _taskTagIds[nextTask.id] = const <String>[];
    _rebuildTaskSearchText(nextTask.id);
    await _syncFtsTask(nextTask.id);
  }

  DateTime? nextRepeatOccurrence(Task task) => _nextRepeatOccurrence(task);

  DateTime? nextTaskOccurrence(Task task) => _nextRepeatOccurrence(task);

  DateTime? nextOccurrenceForTask(String taskId) {
    final task = taskById(taskId);
    if (task == null) return null;
    return _nextRepeatOccurrence(task);
  }

  DateTime? _nextRepeatOccurrence(Task task) {
    final repeat = task.repeat;
    final base = task.deadlineAt ?? task.startAt ?? DateTime.now();
    if (repeat == null) return null;
    final now = DateTime.now();
    DateTime next;
    if (repeat.trigger == RepeatTrigger.afterCompletion) {
      next = now;
    } else {
      next = base;
    }
    switch (repeat.type) {
      case RepeatType.daily:
      case RepeatType.everyNDays:
        next = next.add(
          Duration(days: repeat.interval < 1 ? 1 : repeat.interval),
        );
        break;
      case RepeatType.weekdays:
        next = _nextWeekday(next.add(const Duration(days: 1)), repeat.weekdays);
        break;
      case RepeatType.weekly:
      case RepeatType.everyNWeeks:
        next = next.add(
          Duration(days: 7 * (repeat.interval < 1 ? 1 : repeat.interval)),
        );
        break;
      case RepeatType.monthly:
      case RepeatType.everyNMonths:
        final months = repeat.interval < 1 ? 1 : repeat.interval;
        next = _addMonths(next, months);
        break;
      case RepeatType.yearly:
        {
          final interval = repeat.interval < 1 ? 1 : repeat.interval;
          final year = next.year + interval;
          final month = next.month;
          final lastDay = DateTime(year, month + 1, 0).day;
          final day = next.day > lastDay ? lastDay : next.day;
          next = DateTime(
            year,
            month,
            day,
            next.hour,
            next.minute,
            next.second,
          );
          break;
        }
      default:
        next = next.add(
          Duration(days: repeat.interval < 1 ? 1 : repeat.interval),
        );
        break;
    }
    if (repeat.trigger == RepeatTrigger.afterCompletion) {
      // ensure after-completion result is at least one interval from now
      if (!next.isAfter(now)) {
        next = next.add(const Duration(days: 1));
      }
    }
    return next;
  }

  DateTime _nextWeekday(DateTime from, List<int> weekdays) {
    if (weekdays.isEmpty) return from.add(const Duration(days: 1));
    var cursor = from;
    for (var i = 0; i < 14; i++) {
      if (weekdays.contains(cursor.weekday)) return cursor;
      cursor = cursor.add(const Duration(days: 1));
    }
    return from.add(const Duration(days: 1));
  }

  DateTime _addMonths(DateTime base, int months) {
    var year = base.year;
    var month = base.month + months;
    year += (month - 1) ~/ 12;
    month = ((month - 1) % 12) + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = base.day > lastDay ? lastDay : base.day;
    return DateTime(year, month, day, base.hour, base.minute);
  }

  // --- task reminders ---
  /// Pushes the current reminder set into the notification scheduler.
  ///
  /// Failures are swallowed: a missing exact-alarm permission must not break
  /// saving the task, and the diagnostics screen reports the real reason.
  Future<void> _rescheduleReminders() async {
    try {
      await TaskReminderService.scheduleAll(this);
    } catch (_) {
      // ignored on purpose
    }
  }

  /// Public entry for app start: re-arms task notifications after a reboot.
  Future<void> rescheduleTaskNotifications() => _rescheduleReminders();

  List<TaskReminder> remindersForTask(String taskId) {
    final list = _taskReminders.where((r) => r.taskId == taskId).toList()
      ..sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    return list;
  }

  Future<TaskReminder> addTaskReminder({
    required String taskId,
    required DateTime triggerAt,
    String kind = 'exact',
  }) async {
    final reminder = TaskReminder(
      id: newId(),
      taskId: taskId,
      triggerAt: triggerAt,
      kind: kind,
      createdAt: DateTime.now(),
    );
    await _taskReminderRepository.save(reminder);
    _taskReminders = [reminder, ..._taskReminders];
    notifyListeners();
    _rescheduleReminders();
    return reminder;
  }

  Future<void> snoozeReminder(String id, Duration duration) async {
    final idx = _taskReminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final updated = _taskReminders[idx].copyWith(
      snoozedUntil: DateTime.now().add(duration),
    );
    await _taskReminderRepository.save(updated);
    _taskReminders[idx] = updated;
    notifyListeners();
    _rescheduleReminders();
  }

  Future<void> deleteTaskReminder(String id) async {
    await _taskReminderRepository.delete(id);
    _taskReminders = _taskReminders.where((r) => r.id != id).toList();
    notifyListeners();
    _rescheduleReminders();
  }

  void _rebuildTaskSearchText(String taskId) {
    final task = taskById(taskId);
    if (task == null) {
      _taskSearchText.remove(taskId);
      return;
    }
    final ids = _taskTagIds[taskId] ?? const <String>[];
    final tags = _tags
        .where((t) => ids.contains(t.id))
        .map((t) => t.name)
        .join(' ');
    final subtasks = _subtasks
        .where((s) => s.taskId == taskId)
        .map((s) => s.title)
        .join(' ');
    final notes = _sessions
        .where((s) => s.taskId == taskId)
        .map((s) => s.note ?? '')
        .join(' ');
    _taskSearchText[taskId] =
        '${task.title} ${task.description} $tags $subtasks $notes'
            .toLowerCase();
  }

  // --- fts search helpers ---
  Future<void> _rebuildFtsIndex() async {
    try {
      await _appDatabase.database.execute('DELETE FROM foc_tasks_fts');
      final batch = _appDatabase.database.batch();
      for (final task in _tasks) {
        if (task.isDeleted) continue;
        final ids = _taskTagIds[task.id] ?? const <String>[];
        final tagNames = _tags
            .where((t) => ids.contains(t.id))
            .map((t) => t.name)
            .join(' ');
        final subtaskNames = _subtasks
            .where((s) => s.taskId == task.id)
            .map((s) => s.title)
            .join(' ');
        final notes = _sessions
            .where((s) => s.taskId == task.id)
            .map((s) => s.note ?? '')
            .join(' ');
        batch.insert('foc_tasks_fts', <String, Object?>{
          'task_id': task.id,
          'title': task.title,
          'description': task.description,
          'subtasks': subtaskNames,
          'notes': notes,
          'tags': tagNames,
        });
      }
      await batch.commit(noResult: true);
    } catch (_) {
      // FTS index is optional; in-memory search remains available.
    }
  }

  Future<void> _syncFtsTask(String taskId) async {
    try {
      final db = _appDatabase.database;
      await db.delete(
        'foc_tasks_fts',
        where: 'task_id = ?',
        whereArgs: [taskId],
      );
      final task = taskById(taskId);
      if (task == null || task.isDeleted) return;
      final ids = _taskTagIds[taskId] ?? const <String>[];
      final tagNames = _tags
          .where((t) => ids.contains(t.id))
          .map((t) => t.name)
          .join(' ');
      final subtaskNames = _subtasks
          .where((s) => s.taskId == taskId)
          .map((s) => s.title)
          .join(' ');
      final notes = _sessions
          .where((s) => s.taskId == taskId)
          .map((s) => s.note ?? '')
          .join(' ');
      await db.insert('foc_tasks_fts', <String, Object?>{
        'task_id': taskId,
        'title': task.title,
        'description': task.description,
        'subtasks': subtaskNames,
        'notes': notes,
        'tags': tagNames,
      });
    } catch (_) {
      // Ignore FTS sync failures; in-memory search remains available.
    }
  }

  List<Task> _tasksByIds(Iterable<String> ids) {
    final idSet = ids.toSet();
    return _tasks.where((t) => idSet.contains(t.id)).toList();
  }

  Future<List<Task>> searchTasks(String query) async {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return List<Task>.from(tasks);
    try {
      final tokens = trimmed
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (tokens.isEmpty) return List<Task>.from(tasks);
      final ftsQuery = tokens
          .map((w) => '"${w.replaceAll('"', '')}"*')
          .join(' ');
      final rows = await _appDatabase.database.rawQuery(
        'SELECT task_id FROM foc_tasks_fts WHERE foc_tasks_fts MATCH ?',
        <Object>[ftsQuery],
      );
      final ids = rows.map((r) => r['task_id'] as String).toList();
      if (ids.isEmpty) {
        return _tasks
            .where(
              (t) =>
                  !t.isDeleted &&
                  (_taskSearchText[t.id] ?? '').contains(trimmed),
            )
            .toList();
      }
      return _tasksByIds(ids);
    } catch (_) {
      return _tasks
          .where(
            (t) =>
                !t.isDeleted && (_taskSearchText[t.id] ?? '').contains(trimmed),
          )
          .toList();
    }
  }

  Future<List<String>> searchTaskIds(String query) async {
    final result = await searchTasks(query);
    return result.map((t) => t.id).toList();
  }

  Future<List<Task>> search(String query) => searchTasks(query);

  List<Task> searchTasksSync(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List<Task>.from(tasks);
    return _tasks
        .where((t) => !t.isDeleted && (_taskSearchText[t.id] ?? '').contains(q))
        .toList();
  }

  // --- subtasks ---
  Future<Subtask> addSubtask(String taskId, String title) async {
    final existing = subtasksForTask(taskId);
    final maxSort = existing.isEmpty
        ? 0.0
        : existing.map((s) => s.sortOrder).reduce((a, b) => a > b ? a : b);
    final subtask = Subtask(
      id: newId(),
      taskId: taskId,
      title: title.trim(),
      sortOrder: maxSort + 1000.0,
    );
    await _subtaskRepository.save(subtask);
    _subtasks = [..._subtasks, subtask];
    _rebuildTaskSearchText(taskId);
    await _syncFtsTask(taskId);
    notifyListeners();
    return subtask;
  }

  Future<void> toggleSubtask(String id) async {
    final idx = _subtasks.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final updated = _subtasks[idx].copyWith(done: !_subtasks[idx].done);
    await _subtaskRepository.save(updated);
    _subtasks[idx] = updated;
    notifyListeners();
  }

  Future<void> deleteSubtask(String id) async {
    final taskIds = _subtasks
        .where((s) => s.id == id)
        .map((s) => s.taskId)
        .toList();
    await _subtaskRepository.delete(id);
    _subtasks = _subtasks.where((s) => s.id != id).toList();
    for (final taskId in taskIds) {
      _rebuildTaskSearchText(taskId);
      await _syncFtsTask(taskId);
    }
    notifyListeners();
  }

  Future<void> renameSubtask(String id, String title) async {
    final idx = _subtasks.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final updated = _subtasks[idx].copyWith(title: trimmed);
    await _subtaskRepository.save(updated);
    _subtasks[idx] = updated;
    _rebuildTaskSearchText(updated.taskId);
    await _syncFtsTask(updated.taskId);
    notifyListeners();
  }

  Future<void> moveSubtask(String id, int delta) async {
    final idx = _subtasks.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final subtask = _subtasks[idx];
    final siblings = subtasksForTask(subtask.taskId);
    final pos = siblings.indexWhere((s) => s.id == id);
    if (pos == -1) return;
    final newPos = pos + delta;
    if (newPos < 0 || newPos >= siblings.length) return;
    final neighbor = siblings[newPos];
    final updatedCurrent = subtask.copyWith(sortOrder: neighbor.sortOrder);
    final updatedNeighbor = neighbor.copyWith(sortOrder: subtask.sortOrder);
    await _subtaskRepository.save(updatedCurrent);
    await _subtaskRepository.save(updatedNeighbor);
    final ci = _subtasks.indexWhere((s) => s.id == updatedCurrent.id);
    if (ci != -1) _subtasks[ci] = updatedCurrent;
    final ni = _subtasks.indexWhere((s) => s.id == updatedNeighbor.id);
    if (ni != -1) _subtasks[ni] = updatedNeighbor;
    notifyListeners();
  }

  // --- tags ---
  Future<Tag> createTag(String name, {String colorHex = '#007AFF'}) async {
    final normalized = name.trim();
    final existing = _tags.firstWhere(
      (t) => t.name.toLowerCase() == normalized.toLowerCase(),
      orElse: () => Tag(id: '', name: '', colorHex: colorHex),
    );
    if (existing.id.isNotEmpty) return existing;
    final tag = Tag(id: newId(), name: normalized, colorHex: colorHex);
    final created = await _tagRepository.create(tag);
    if (!_tags.any((t) => t.id == created.id)) {
      _tags = [..._tags, created]..sort((a, b) => a.name.compareTo(b.name));
    }
    notifyListeners();
    return created;
  }

  Future<void> setTaskTags(String taskId, List<String> tagIds) async {
    await _tagRepository.setTagsForTask(taskId, tagIds);
    _taskTagIds[taskId] = List<String>.from(tagIds);
    _rebuildTaskSearchText(taskId);
    await _syncFtsTask(taskId);
    notifyListeners();
  }

  Future<void> logReminderScheduled(
    String reminderId,
    String taskId,
    DateTime scheduledFor,
  ) async {
    try {
      await _appDatabase.database.insert('foc_reminder_log', <String, Object?>{
        'id': reminderId,
        'task_id': taskId,
        'scheduled_for': scheduledFor.millisecondsSinceEpoch,
        'fired_at': null,
        'action': null,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {}
  }

  Future<int> countPotentiallyMissedReminders() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await _appDatabase.database.rawQuery(
      'SELECT COUNT(*) AS c FROM foc_reminder_log WHERE scheduled_for < ? AND action IS NULL',
      <Object>[now],
    );
    return (rows.isNotEmpty ? rows.first['c'] as int? : 0) ?? 0;
  }

  // --- projects ---
  static const List<String> _projectColorPalette = <String>[
    '#007AFF',
    '#34C759',
    '#AF52DE',
    '#FF9500',
    '#FF3B30',
    '#5856D6',
    '#00C7BE',
    '#FF2D55',
    '#A2845E',
    '#32ADE6',
  ];

  String _nextProjectColor() {
    final used = _projects.map((p) => p.colorHex.toUpperCase()).toSet();
    for (final color in _projectColorPalette) {
      if (!used.contains(color.toUpperCase())) return color;
    }
    return _projectColorPalette[_projects.length % _projectColorPalette.length];
  }

  Future<Project> createProject(String name, {String? colorHex}) async {
    final project = Project(
      id: newId(),
      name: name.trim(),
      colorHex: colorHex ?? _nextProjectColor(),
      createdAt: DateTime.now(),
    );
    await _projectRepository.upsert(project);
    _projects = [..._projects, project];
    notifyListeners();
    return project;
  }

  Future<void> renameProject(String id, String name) async {
    await _projectRepository.rename(id, name);
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx != -1) _projects[idx] = _projects[idx].copyWith(name: name.trim());
    notifyListeners();
  }

  Future<void> updateProject(
    String id, {
    required String name,
    String? colorHex,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _projectRepository.update(id, name: trimmed, colorHex: colorHex);
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _projects[idx] = _projects[idx].copyWith(
        name: trimmed,
        colorHex: (colorHex != null && colorHex.trim().isNotEmpty)
            ? colorHex.trim()
            : _projects[idx].colorHex,
      );
    }
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    await _projectRepository.delete(id);
    _projects = _projects.where((p) => p.id != id).toList();
    _tasks = _tasks
        .map((t) => t.projectId == id ? t.copyWith(projectId: null) : t)
        .toList();
    notifyListeners();
  }

  Future<void> archiveProject(String id, bool archived) async {
    await _projectRepository.archive(id, archived);
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _projects[idx] = _projects[idx].copyWith(archived: archived);
      notifyListeners();
    }
  }

  Future<void> mergeProjects(String sourceId, String targetId) async {
    if (sourceId == targetId) return;
    _tasks = _tasks
        .map(
          (t) => t.projectId == sourceId
              ? t.copyWith(projectId: targetId, updatedAt: DateTime.now())
              : t,
        )
        .toList();
    for (final task in _tasks.where((t) => t.projectId == targetId)) {
      await _taskRepository.save(task);
    }
    await _projectRepository.delete(sourceId);
    _projects = _projects.where((p) => p.id != sourceId).toList();
    notifyListeners();
  }

  Future<void> renameTag(String id, String name) => updateTag(id, name);

  Future<void> updateTag(String id, String name, {String? colorHex}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _tagRepository.rename(id, trimmed);
    if (colorHex != null && colorHex.trim().isNotEmpty) {
      await _tagRepository.recolor(id, colorHex);
    }
    final idx = _tags.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _tags[idx] = Tag(
        id: id,
        name: trimmed,
        colorHex: (colorHex != null && colorHex.trim().isNotEmpty)
            ? colorHex.trim()
            : _tags[idx].colorHex,
      );
    }
    notifyListeners();
  }

  Future<void> deleteTag(String id) async {
    await _tagRepository.delete(id);
    _tags = _tags.where((t) => t.id != id).toList();
    for (final taskId in _taskTagIds.keys.toList()) {
      if (_taskTagIds[taskId]?.remove(id) ?? false) {
        _taskTagIds[taskId] = List<String>.from(_taskTagIds[taskId]!);
        _rebuildTaskSearchText(taskId);
        await _syncFtsTask(taskId);
      }
    }
    notifyListeners();
  }

  // --- habits ---
  Future<Habit> createHabit(
    String title, {
    String colorHex = '#007AFF',
    int targetCount = 1,
    String period = 'day',
    String unit = 'times',
    String? fixedWeekdays,
    int? minPerWeek,
    String? memberId,
  }) async {
    final habit = Habit(
      id: newId(),
      title: title.trim(),
      colorHex: colorHex,
      createdAt: DateTime.now(),
      targetCount: targetCount,
      period: period,
      unit: unit,
      fixedWeekdays: fixedWeekdays,
      minPerWeek: minPerWeek,
      memberId: memberId,
    );
    await _habitRepository.upsert(habit);
    _habits = [..._habits, habit]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    notifyListeners();
    return habit;
  }

  Future<void> renameHabit(String id, String title) =>
      updateHabit(id, title: title);

  Future<void> updateHabit(
    String id, {
    String? title,
    String? colorHex,
    bool? archived,
    int? targetCount,
    String? period,
    String? unit,
    String? fixedWeekdays,
    int? minPerWeek,
    String? memberId,
  }) async {
    final idx = _habits.indexWhere((h) => h.id == id);
    if (idx == -1) return;
    final trimmedTitle = title == null ? _habits[idx].title : title.trim();
    if (trimmedTitle.isEmpty) return;
    final updated = _habits[idx].copyWith(
      title: trimmedTitle,
      colorHex: (colorHex == null || colorHex.trim().isEmpty)
          ? _habits[idx].colorHex
          : colorHex.trim(),
      archived: archived ?? _habits[idx].archived,
      targetCount: targetCount ?? _habits[idx].targetCount,
      period: period ?? _habits[idx].period,
      unit: unit ?? _habits[idx].unit,
      fixedWeekdays: fixedWeekdays ?? _habits[idx].fixedWeekdays,
      minPerWeek: minPerWeek ?? _habits[idx].minPerWeek,
      memberId: memberId ?? _habits[idx].memberId,
    );
    await _habitRepository.upsert(updated);
    _habits[idx] = updated;
    notifyListeners();
  }

  Future<void> archiveHabit(String id, bool value) async {
    final idx = _habits.indexWhere((h) => h.id == id);
    if (idx == -1) return;
    await _habitRepository.archive(id, value);
    _habits[idx] = _habits[idx].copyWith(archived: value);
    notifyListeners();
  }

  Future<void> deleteHabit(String id) async {
    await _habitRepository.delete(id);
    await _habitRepository.deleteCheckinsFor(id);
    _habits = _habits.where((h) => h.id != id).toList();
    _habitCheckins = _habitCheckins.where((c) => c['habit_id'] != id).toList();
    notifyListeners();
  }

  Future<void> toggleHabitCheckin(String habitId, DateTime day) async {
    await _habitRepository.toggleCheckin(habitId, day);
    _habitCheckins = await _habitRepository.allCheckins();
    notifyListeners();
  }

  /// Прогресс дня для квантованной привычки: «3 из 5 раз».
  Future<void> setHabitCheckinValue(
    String habitId,
    DateTime day,
    int value,
  ) async {
    await _habitRepository.setCheckinValue(habitId, day, value);
    _habitCheckins = await _habitRepository.allCheckins();
    notifyListeners();
  }

  /// Значения по дням для привычки (пусто — старые отметки без кванта).
  Future<Map<int, int>> habitValues(
    String habitId,
    DateTime from,
    DateTime to,
  ) {
    return _habitRepository.valuesFor(habitId, from, to);
  }

  /// Серия по периодам привычки.
  Future<int> habitPeriodStreak(String habitId) async {
    final habit = _habits.firstWhere(
      (h) => h.id == habitId,
      orElse: () => Habit(
        id: habitId,
        title: '',
        createdAt: DateTime.now(),
      ),
    );
    final today = DateTime.now();
    final values = await _habitRepository.valuesFor(
      habitId,
      today.subtract(const Duration(days: 400)),
      today,
    );
    return HabitQuantCalculator.streak(habit, values, today: today);
  }

  Future<Set<int>> habitCheckins(
    String habitId,
    DateTime from,
    DateTime to,
  ) async {
    return _habitRepository.checkinsFor(habitId, from, to);
  }

  Set<int> habitCheckinsSync(String habitId) {
    return _habitCheckins
        .where((c) => c['habit_id'] == habitId)
        .map((c) => c['day'] as int)
        .toSet();
  }

  /// Значения отметок по дням из уже загруженного кэша.
  Map<int, int> habitValuesSync(String habitId) {
    return <int, int>{
      for (final checkin in _habitCheckins)
        if (checkin['habit_id'] == habitId)
          checkin['day'] as int: (checkin['value'] as num?)?.toInt() ?? 0,
    };
  }

  // Forgiveness: daily over weeks, one miss allowed per rolling week.
  Future<int> habitStreak(String habitId) async {
    final today = DateTime.now();
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final from = normalizedToday.subtract(const Duration(days: 364));
    final checkins = await _habitRepository.checkinsFor(
      habitId,
      from,
      normalizedToday,
    );
    int count = 0;
    int missesInWindow = 0;
    DateTime? currentWeekStart;
    for (var i = 0; i < 365; i++) {
      final day = normalizedToday.subtract(Duration(days: i));
      final weekStart = day.subtract(
        Duration(days: day.weekday - DateTime.monday),
      );
      if (currentWeekStart != weekStart) {
        currentWeekStart = weekStart;
        missesInWindow = 0;
      }
      final stamp = _day(day);
      if (checkins.contains(stamp)) {
        count++;
      } else {
        if (missesInWindow < 1) {
          missesInWindow++;
        } else {
          break;
        }
      }
    }
    return count;
  }

  DateTime todayNow() => DateTime.now();
  int _day(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch;

  // --- sync ---

  /// Full local snapshot in the transport row format.
  ///
  /// Rows are read straight from the tables because the models do not carry
  /// `updated_at`/`device_id`/`deleted_at` for every table; going through them
  /// would strip the sync metadata and make deletes travel as edits.
  Future<List<Map<String, Object?>>> syncRows() async {
    final deviceId = await _syncDeviceId();
    final rows = <Map<String, Object?>>[];
    for (final entry in focusSyncTables.entries) {
      final physical = entry.value;
      final raw = await _appDatabase.database.query(physical);
      for (final source in raw) {
        final row = <String, Object?>{...source};
        final id = SyncRowApplier.rowId(
          physical,
          row,
          compositeKeys: compositeSyncKeys,
        );
        if (id == null || id.isEmpty) continue;
        row['table'] = entry.key;
        row['id'] = id;
        row['device_id'] = deviceId;
        row['updated_at'] =
            _rowEpoch(row['updated_at']) ??
            _rowEpoch(row['created_at']) ??
            _rowEpoch(row['started_at']) ??
            0;
        row['deleted'] = _rowEpoch(row['deleted_at']) != null;
        rows.add(row);
      }
    }
    return rows;
  }

  Future<String> _syncDeviceId() async {
    final cached = settings.syncDeviceId;
    if (cached != null && cached.isNotEmpty) return cached;
    return '';
  }

  static int? _rowEpoch(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Future<void> applyRemoteRows(List<Map<String, Object?>> rows) async {
    final groups = SyncRowApplier.group(rows);
    if (groups.isEmpty) return;
    await _applier.applyGroups(
      _appDatabase.database,
      groups,
      const <String, Map<String, Map<String, Object?>>>{},
    );
    await _reloadFromDatabase();
    notifyListeners();
  }

  Future<void> _reloadFromDatabase() async {
    _sessions = await _sessionRepository.getAll();
    _goals = await _goalRepository.getAll();
    _projects = await _projectRepository.getAll();
    _tasks = await _taskRepository.getAll(includeDeleted: true);
    _subtasks = await _subtaskRepository.getAll();
    _tags = await _tagRepository.getAll();
    final tagMap = await _tagRepository.tagIdsByTask();
    _taskTagIds = {
      for (final entry in tagMap.entries)
        entry.key: List<String>.from(entry.value),
    };
    for (final task in _tasks) {
      _taskTagIds.putIfAbsent(task.id, () => const <String>[]);
    }
    final memberMap = await _taskMemberRepository.allMembers();
    _taskMemberIds = {
      for (final entry in memberMap.entries)
        entry.key: List<String>.from(entry.value),
    };
    for (final task in _tasks) {
      _taskMemberIds.putIfAbsent(task.id, () => const <String>[]);
    }
    _taskReminders = await _taskReminderRepository.getAll();
    _habits = await _habitRepository.all(includeArchived: true);
    _habitCheckins = await _habitRepository.allCheckins();
    _tasksByStatusCache = null;
    _todaysTasksCache = null;
    _topTagsCache = null;
    for (final task in _tasks) {
      _rebuildTaskSearchText(task.id);
    }
    await _rebuildFtsIndex();
  }

  // --- backup ---
  Map<String, dynamic> backupData() {
    final data = <String, dynamic>{
      'format': 'focus-backup',
      'version': 1,
      'schema_version': 3,
      'exported_at': DateTime.now().toIso8601String(),
      'sessions': _sessions.map((s) => s.toMap()).toList(),
      'goals': _goals.entries
          .map((e) => {'period': e.key, 'target_minutes': e.value})
          .toList(),
      'projects': _projects.map((p) => p.toMap()).toList(),
      'tasks': _tasks.map((t) => t.toMap()).toList(),
      'subtasks': _subtasks.map((s) => s.toMap()).toList(),
      'tags': _tags.map((t) => t.toMap()).toList(),
      'task_reminders': _taskReminders.map((r) => r.toMap()).toList(),
      'habits': _habits.map((h) => h.toMap()).toList(),
      'habit_checkins': _habitCheckins,
    };
    data['manifest'] = {
      'schema_version': 3,
      'sessions': _sessions.length,
      'goals': _goals.length,
      'projects': _projects.length,
      'tasks': _tasks.length,
      'subtasks': _subtasks.length,
      'tags': _tags.length,
      'task_reminders': _taskReminders.length,
      'habits': _habits.length,
    };
    final encoded = jsonEncode(data);
    data['checksum'] = sha256.convert(utf8.encode(encoded)).toString();
    return data;
  }

  Future<RestoreResult> restoreFromBackup(Map<String, dynamic> data) async {
    try {
      if (data['format'] != 'focus-backup') {
        throw const FormatException('Это не резервная копия Focus.');
      }
      final version = data['version'];
      if (version is! int) {
        throw const FormatException('В копии нет номера версии.');
      }
      if (version > 1) {
        throw const FormatException(
          'Копия создана более новой версией приложения.',
        );
      }

      _validateFocusBackupShape(data);

      final rawSessions = data['sessions'];
      final rawGoals = data['goals'];
      final rawProjects = data['projects'];
      final rawTasks = data['tasks'];
      final rawSubtasks = data['subtasks'];
      final rawTags = data['tags'];
      final rawTaskReminders = data['task_reminders'];

      final sessions = <FocusSession>[];
      if (rawSessions is List) {
        for (final item in rawSessions) {
          if (item is Map) {
            sessions.add(FocusSession.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final goals = <String, int>{};
      if (rawGoals is List) {
        for (final item in rawGoals) {
          if (item is Map) {
            final period = item['period'];
            final target = item['target_minutes'];
            if (period is String && target is int) goals[period] = target;
          }
        }
      }
      final projects = <Project>[];
      if (rawProjects is List) {
        for (final item in rawProjects) {
          if (item is Map) {
            projects.add(Project.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final tasks = <Task>[];
      if (rawTasks is List) {
        for (final item in rawTasks) {
          if (item is Map) {
            tasks.add(Task.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final subtasks = <Subtask>[];
      if (rawSubtasks is List) {
        for (final item in rawSubtasks) {
          if (item is Map) {
            subtasks.add(Subtask.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final tags = <Tag>[];
      if (rawTags is List) {
        for (final item in rawTags) {
          if (item is Map) {
            tags.add(Tag.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final taskReminders = <TaskReminder>[];
      if (rawTaskReminders is List) {
        for (final item in rawTaskReminders) {
          if (item is Map) {
            taskReminders.add(
              TaskReminder.fromMap(Map<String, Object?>.from(item)),
            );
          }
        }
      }

      final rawHabits = data['habits'];
      final habits = <Habit>[];
      if (rawHabits is List) {
        for (final item in rawHabits) {
          if (item is Map) {
            habits.add(Habit.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final rawHabitCheckins = data['habit_checkins'];
      final habitCheckins = <Map<String, Object?>>[];
      if (rawHabitCheckins is List) {
        for (final item in rawHabitCheckins) {
          if (item is Map) {
            habitCheckins.add(Map<String, Object?>.from(item));
          }
        }
      }

      final manifest = data['manifest'];
      if (manifest is Map) {
        final expected = <String, int>{
          'sessions': sessions.length,
          'goals': goals.length,
          'projects': projects.length,
          'tasks': tasks.length,
          'subtasks': subtasks.length,
          'tags': tags.length,
          'task_reminders': taskReminders.length,
          'habits': habits.length,
        };
        for (final entry in expected.entries) {
          final raw = manifest[entry.key];
          if (raw is int && raw != entry.value) {
            throw FormatException(
              'Несовпадение manifest для ${entry.key}: в файле $raw, вычислено ${entry.value}',
            );
          }
        }
      }

      await _appDatabase.database.transaction((txn) async {
        await txn.delete('foc_sessions');
        await txn.delete('foc_focus_goals');
        await txn.delete('foc_task_tags');
        await txn.delete('foc_task_reminders');
        await txn.delete('foc_subtasks');
        await txn.delete('foc_tasks');
        await txn.delete('foc_tags');
        await txn.delete('foc_projects');
        await txn.delete('foc_habit_checkins');
        await txn.delete('foc_habits');

        final batch = txn.batch();
        for (final p in projects) {
          batch.insert('foc_projects', p.toMap());
        }
        for (final t in tasks) {
          batch.insert('foc_tasks', t.toMap());
        }
        for (final s in subtasks) {
          batch.insert('foc_subtasks', s.toMap());
        }
        for (final t in tags) {
          batch.insert('foc_tags', t.toMap());
        }
        for (final r in taskReminders) {
          batch.insert('foc_task_reminders', r.toMap());
        }
        for (final h in habits) {
          batch.insert('foc_habits', h.toMap());
        }
        for (final checkin in habitCheckins) {
          batch.insert('foc_habit_checkins', checkin);
        }
        for (final s in sessions) {
          batch.insert('foc_sessions', s.toMap());
        }
        for (final e in goals.entries) {
          batch.insert('foc_focus_goals', {
            'period': e.key,
            'target_minutes': e.value,
          });
        }
        await batch.commit(noResult: true);
      });

      await load();
      return RestoreResult(sessions: sessions.length);
    } catch (e) {
      try {
        await load();
      } catch (_) {}
      rethrow;
    }
  }

  static void _validateFocusBackupShape(Map<String, dynamic> data) {
    const sections = [
      'sessions',
      'goals',
      'projects',
      'tasks',
      'subtasks',
      'tags',
      'task_reminders',
      'habits',
      'habit_checkins',
    ];
    for (final key in sections) {
      if (!data.containsKey(key)) {
        throw FormatException(
          'Отсутствует обязательный раздел резервной копии: $key',
        );
      }
      if (data[key] is! List) {
        throw FormatException(
          'Раздел резервной копии должен быть списком: $key',
        );
      }
    }
  }

  static void validateBackupShape(Map<String, dynamic> data) =>
      _validateFocusBackupShape(data);

  static void validateFocusBackupShape(Map<String, dynamic> data) =>
      _validateFocusBackupShape(data);

  static void validateFocusBackup(Map<String, dynamic> data) {
    if (data['format'] != 'focus-backup') {
      throw const FormatException('Это не резервная копия Focus.');
    }
    final version = data['version'];
    if (version is! int) {
      throw const FormatException(
        'В резервной копии Focus отсутствует номер версии.',
      );
    }
    if (version > 1) {
      throw const FormatException(
        'Неподдерживаемая версия резервной копии Focus.',
      );
    }
    _validateFocusBackupShape(data);
  }
}

class RestoreResult {
  RestoreResult({required this.sessions});
  final int sessions;
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
