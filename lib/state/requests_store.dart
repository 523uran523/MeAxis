import 'package:flutter/foundation.dart';

import '../core/sync_row_applier.dart';
import '../core/utils/app_utils.dart';
import '../data/app_database.dart';
import '../data/models/spending_request.dart';
import '../data/models/transaction.dart';
import '../data/repositories/spending_request_repository.dart';
import '../data/schema/sync_tables.dart';
import 'finance_store.dart';
import 'settings_controller.dart';

/// Запросы-одобрения («мама, можно купить?»).
///
/// Отдельный стор: `FinanceStore` уже большой, а логика одобрения — это
/// создание ровно одной операции на один запрос.
class RequestsStore extends ChangeNotifier {
  RequestsStore(
    AppDatabase database, {
    required FinanceStore financeStore,
    this.settings,
  }) : _finance = financeStore,
       _database = database,
       _requests = SpendingRequestRepository(database.database);

  final FinanceStore _finance;
  final SettingsController? settings;
  final SpendingRequestRepository _requests;
  final AppDatabase _database;

  static const Map<String, String> _requestSyncTables = <String, String>{
    'spending_requests': 'fin_spending_requests',
  };

  static const SyncRowApplier _applier = SyncRowApplier(
    tables: _requestSyncTables,
    softDeleteTables: softDeleteSyncTables,
    compositeKeys: compositeSyncKeys,
  );
  List<SpendingRequest> _all = const <SpendingRequest>[];
  bool _loaded = false;

  bool get isLoaded => _loaded;

  List<SpendingRequest> get pending =>
      _all.where((request) => request.isPending).toList(growable: false);

  List<SpendingRequest> get decided =>
      _all.where((request) => !request.isPending).toList(growable: false);

  List<SpendingRequest> get all => List.unmodifiable(_all);

  /// Запросы, которые ждут решения текущего пользователя.
  List<SpendingRequest> get pendingForMe {
    final me = settings?.activeMemberId;
    if (me == null) return pending;
    return pending
        .where((request) => request.requestedByMemberId != me)
        .toList(growable: false);
  }

  int get pendingCount => pendingForMe.length;

  Future<void> load() async {
    _all = await _requests.getAll();
    _loaded = true;
    notifyListeners();
  }

  Future<SpendingRequest?> create({
    required String title,
    required int amountMinor,
    String? categoryId,
    String? accountId,
    String? note,
  }) async {
    if (amountMinor <= 0) return null;
    final now = DateTime.now();
    final request = SpendingRequest(
      id: newId(),
      requestedByMemberId: settings?.activeMemberId ?? '',
      amountMinor: amountMinor,
      categoryId: categoryId,
      accountId: accountId ?? _finance.activeAccounts.firstOrNull?.id,
      title: title.trim().isEmpty ? 'Покупка' : title.trim(),
      note: note,
      createdAt: now,
      updatedAt: now,
    );
    await _requests.save(request);
    _all = [request, ..._all];
    notifyListeners();
    return request;
  }

  /// Одобрение: ровно одна операция на запрос.
  ///
  /// Повторный вызов ничего не делает — иначе баланс уедет дважды.
  Future<bool> approve(String requestId, {String? accountId}) async {
    final index = _all.indexWhere((request) => request.id == requestId);
    if (index == -1) return false;
    final request = _all[index];
    if (!request.isPending) return false;
    final targetAccountId =
        accountId ?? request.accountId ?? _finance.activeAccounts.firstOrNull?.id;
    if (targetAccountId == null) return false;
    final now = DateTime.now();
    final transactionId = newDeterministicId('request', request.id);
    await _finance.addTransaction(
      FinanceTransaction(
        id: transactionId,
        type: TransactionType.expense,
        amountMinor: request.amountMinor,
        accountId: targetAccountId,
        categoryId: request.categoryId,
        memberId: request.requestedByMemberId.isEmpty
            ? null
            : request.requestedByMemberId,
        date: now,
        note: request.title,
        tags: const ['request'],
        createdAt: now,
        updatedAt: now,
      ),
    );
    final updated = request.copyWith(
      status: SpendingRequestStatus.approved,
      decidedByMemberId: settings?.activeMemberId,
      transactionId: transactionId,
      accountId: targetAccountId,
      updatedAt: now,
    );
    await _requests.save(updated);
    _all = List<SpendingRequest>.from(_all)..[index] = updated;
    notifyListeners();
    return true;
  }

  Future<void> decline(String requestId) async {
    final index = _all.indexWhere((request) => request.id == requestId);
    if (index == -1) return;
    final request = _all[index];
    if (!request.isPending) return;
    final updated = request.copyWith(
      status: SpendingRequestStatus.declined,
      decidedByMemberId: settings?.activeMemberId,
      updatedAt: DateTime.now(),
    );
    await _requests.save(updated);
    _all = List<SpendingRequest>.from(_all)..[index] = updated;
    notifyListeners();
  }

  Future<void> cancel(String requestId) async {
    final index = _all.indexWhere((request) => request.id == requestId);
    if (index == -1) return;
    final request = _all[index];
    if (!request.isPending) return;
    final updated = request.copyWith(
      status: SpendingRequestStatus.cancelled,
      updatedAt: DateTime.now(),
    );
    await _requests.save(updated);
    _all = List<SpendingRequest>.from(_all)..[index] = updated;
    notifyListeners();
  }

  Future<void> reload() => load();

  // --- sync ---

  Future<List<Map<String, Object?>>> syncRows() async {
    final deviceId = settings?.syncDeviceId ?? '';
    final rows = <Map<String, Object?>>[];
    for (final entry in _requestSyncTables.entries) {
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
      ..removeWhere((key, _) => !_requestSyncTables.containsKey(key));
    if (groups.isEmpty) return;
    await _applier.applyGroups(
      _database.database,
      groups,
      const <String, Map<String, Map<String, Object?>>>{},
    );
    await load();
  }
}
