import 'package:flutter/foundation.dart';

import '../core/sync_row_applier.dart';
import '../core/utils/app_utils.dart';
import '../data/app_database.dart';
import '../data/models/task_list.dart';
import '../data/models/transaction.dart';
import '../data/repositories/list_repository.dart';
import '../data/schema/sync_tables.dart';
import '../l10n/app_localizations_ru.dart';
import 'finance_store.dart';
import 'settings_controller.dart';

/// Списки покупок, сборов и «хочу купить».
///
/// Отдельный стор, а не часть `FocusStore`/`FinanceStore`: списки не должны
/// утяжелять уже существующие классы, а превращение списка в операцию —
/// единственная точка, где нужен `FinanceStore`.
class ListsStore extends ChangeNotifier {
  ListsStore(
    AppDatabase database, {
    required FinanceStore financeStore,
    this.settings,
  }) : _finance = financeStore,
       _database = database,
       _lists = ListRepository(database.database);

  final FinanceStore _finance;
  final SettingsController? settings;
  final ListRepository _lists;
  final AppDatabase _database;

  /// Только списки: остальные таблицы отправляют свои сторы.
  static const Map<String, String> _listSyncTables = <String, String>{
    'lists': 'foc_lists',
    'list_items': 'foc_list_items',
  };

  static const SyncRowApplier _applier = SyncRowApplier(
    tables: _listSyncTables,
    softDeleteTables: softDeleteSyncTables,
    compositeKeys: compositeSyncKeys,
  );

  List<TaskList> _allLists = const <TaskList>[];
  List<TaskListItem> _items = const <TaskListItem>[];

  bool _loaded = false;
  bool get isLoaded => _loaded;

  /// Активные (не архивные) списки.
  List<TaskList> get lists =>
      _allLists.where((list) => !list.archived).toList(growable: false);

  List<TaskList> get archivedLists =>
      _allLists.where((list) => list.archived).toList(growable: false);

  TaskList? listById(String id) {
    for (final list in _allLists) {
      if (list.id == id) return list;
    }
    return null;
  }

  List<TaskListItem> itemsOf(String listId) => _items
      .where((item) => item.listId == listId)
      .toList(growable: false)
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  int doneCountOf(String listId) =>
      itemsOf(listId).where((item) => item.isDone).length;

  /// Сумма отмеченных позиций, у которых известна цена.
  int doneTotalMinor(String listId) => itemsOf(
    listId,
  ).where((item) => item.isDone).fold(0, (sum, item) => sum + (item.amountMinor ?? 0));

  int get activeCount => lists.length;

  Future<void> load() async {
    _allLists = await _lists.allLists(includeArchived: true);
    _items = await _lists.allItems();
    _loaded = true;
    notifyListeners();
  }

  Future<TaskList> createList({
    required String title,
    ListKind kind = ListKind.shopping,
    String? ownerMemberId,
  }) async {
    final now = DateTime.now();
    final list = TaskList(
      id: newId(),
      title: title.trim(),
      kind: kind,
      ownerMemberId: ownerMemberId ?? settings?.activeMemberId,
      createdAt: now,
      updatedAt: now,
    );
    await _lists.saveList(list);
    _allLists = [list, ..._allLists];
    notifyListeners();
    return list;
  }

  Future<void> renameList(String id, String title) async {
    final list = listById(id);
    if (list == null || title.trim().isEmpty) return;
    final updated = list.copyWith(title: title.trim(), updatedAt: DateTime.now());
    await _lists.saveList(updated);
    _allLists = _allLists
        .map((entry) => entry.id == id ? updated : entry)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> setListKind(String id, ListKind kind) async {
    final list = listById(id);
    if (list == null) return;
    final updated = list.copyWith(kind: kind, updatedAt: DateTime.now());
    await _lists.saveList(updated);
    _allLists = _allLists
        .map((entry) => entry.id == id ? updated : entry)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> archiveList(String id, bool value) async {
    final list = listById(id);
    if (list == null) return;
    await _lists.archiveList(id, value);
    final updated = list.copyWith(archived: value, updatedAt: DateTime.now());
    _allLists = _allLists
        .map((entry) => entry.id == id ? updated : entry)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> deleteList(String id) async {
    await _lists.deleteList(id);
    _allLists = _allLists.where((list) => list.id != id).toList(growable: false);
    _items = _items.where((item) => item.listId != id).toList(growable: false);
    notifyListeners();
  }

  Future<TaskListItem?> addItem(
    String listId, {
    required String title,
    String? qty,
    int? amountMinor,
    String? categoryId,
  }) async {
    if (title.trim().isEmpty) return null;
    final now = DateTime.now();
    final sortOrder = itemsOf(listId).length;
    final item = TaskListItem(
      id: newId(),
      listId: listId,
      title: title.trim(),
      qty: (qty == null || qty.trim().isEmpty) ? null : qty.trim(),
      amountMinor: amountMinor,
      categoryId: categoryId,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
    await _lists.saveItem(item);
    _items = [..._items, item];
    notifyListeners();
    return item;
  }

  Future<void> toggleItem(String itemId, {String? byMemberId}) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    final current = _items[index];
    final now = DateTime.now();
    final updated = current.isDone
        ? current.copyWith(
            isDone: false,
            doneAt: null,
            doneByMemberId: null,
            updatedAt: now,
          )
        : current.copyWith(
            isDone: true,
            doneAt: now,
            doneByMemberId: byMemberId ?? settings?.activeMemberId,
            updatedAt: now,
          );
    await _lists.saveItem(updated);
    _items = List<TaskListItem>.from(_items)..[index] = updated;
    notifyListeners();
  }

  Future<void> updateItem(
    String itemId, {
    String? title,
    String? qty,
    int? amountMinor,
    String? categoryId,
  }) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;
    final current = _items[index];
    final updated = current.copyWith(
      title: (title == null || title.trim().isEmpty) ? current.title : title.trim(),
      qty: qty,
      amountMinor: amountMinor,
      categoryId: categoryId,
      updatedAt: DateTime.now(),
    );
    await _lists.saveItem(updated);
    _items = List<TaskListItem>.from(_items)..[index] = updated;
    notifyListeners();
  }

  Future<void> deleteItem(String itemId) async {
    await _lists.deleteItem(itemId);
    _items = _items.where((item) => item.id != itemId).toList(growable: false);
    notifyListeners();
  }

  Future<void> reorderItem(String itemId, int index) async {
    final ordered = itemsOf(_items.firstWhere((i) => i.id == itemId).listId);
    final from = ordered.indexWhere((item) => item.id == itemId);
    if (from == -1) return;
    ordered.removeAt(from);
    ordered.insert(index.clamp(0, ordered.length), _items.firstWhere((i) => i.id == itemId));
    final now = DateTime.now();
    final updates = <TaskListItem>[];
    for (var i = 0; i < ordered.length; i++) {
      if (ordered[i].sortOrder == i) continue;
      updates.add(ordered[i].copyWith(sortOrder: i, updatedAt: now));
    }
    for (final item in updates) {
      await _lists.saveItem(item);
    }
    if (updates.isNotEmpty) {
      final byId = {for (final item in updates) item.id: item};
      _items = _items
          .map((item) => byId[item.id] ?? item)
          .toList(growable: false);
      notifyListeners();
    }
  }

  /// Превращает отмеченные позиции списка в одну операцию расхода.
  ///
  /// Возвращает сумму операции; `0` — превращать нечего. Позиции остаются на
  /// месте (пользователь может вернуться к списку), но отметка снимается.
  Future<int> convertDoneToTransaction({
    required String listId,
    required String accountId,
    required String? categoryId,
    DateTime? date,
  }) async {
    final done = itemsOf(listId).where((item) => item.isDone).toList();
    if (done.isEmpty) return 0;
    final total = done.fold<int>(0, (sum, item) => sum + (item.amountMinor ?? 0));
    final list = listById(listId);
    final now = DateTime.now();
    if (total > 0) {
      await _finance.addTransaction(
        FinanceTransaction(
          id: newDeterministicId('list', '$listId:${dayKey(date ?? now)}'),
          type: TransactionType.expense,
          amountMinor: total,
          accountId: accountId,
          categoryId: categoryId,
          memberId: settings?.activeMemberId,
          date: date ?? now,
          note: '${AppLocalizationsRu().lsNotePrefix}${list?.title ?? ''}',
          tags: const ['list'],
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    for (final item in done) {
      await toggleItem(item.id);
    }
    return total;
  }

  // --- sync ---

  /// Полный локальный снимок списков в формате транспорта.
  ///
  /// Строки читаются прямо из таблиц, чтобы `deleted_at` и `device_id`
  /// пережили обмен: модели эти колонки не несут.
  Future<List<Map<String, Object?>>> syncRows() async {
    final deviceId = settings?.syncDeviceId ?? '';
    final rows = <Map<String, Object?>>[];
    for (final entry in _listSyncTables.entries) {
      final raw = await _database.database.query(entry.value);
      for (final source in raw) {
        final id = source['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final row = <String, Object?>{...source};
        row['table'] = entry.key;
        row['device_id'] = deviceId;
        row['updated_at'] =
            _rowEpoch(row['updated_at']) ?? _rowEpoch(row['created_at']) ?? 0;
        row['deleted'] = _rowEpoch(row['deleted_at']) != null;
        rows.add(row);
      }
    }
    return rows;
  }

  static int? _rowEpoch(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Future<void> applyRemoteRows(List<Map<String, Object?>> rows) async {
    final groups = SyncRowApplier.group(rows)
      ..removeWhere((key, _) => !_listSyncTables.containsKey(key));
    if (groups.isEmpty) return;
    await _applier.applyGroups(
      _database.database,
      groups,
      const <String, Map<String, Map<String, Object?>>>{},
    );
    await load();
  }
}
