import 'package:flutter/widgets.dart' show BuildContext;

import '../../l10n/app_localizations.dart';
import 'money_visibility.dart';

/// Вид списка. Отличаются только смыслом и иконкой — структура одна.
enum ListKind { shopping, packing, checklist, wishlist }

extension ListKindLabel on ListKind {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      ListKind.shopping => l10n.listKindShopping,
      ListKind.packing => l10n.listKindPacking,
      ListKind.checklist => l10n.listKindChecklist,
      ListKind.wishlist => l10n.listKindWishlist,
    };
  }

  String description(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      ListKind.shopping => l10n.listKindShoppingDesc,
      ListKind.packing => l10n.listKindPackingDesc,
      ListKind.checklist => l10n.listKindChecklistDesc,
      ListKind.wishlist => l10n.listKindWishlistDesc,
    };
  }

  static ListKind fromDb(String? value) => switch (value) {
    'packing' => ListKind.packing,
    'checklist' => ListKind.checklist,
    'wishlist' => ListKind.wishlist,
    _ => ListKind.shopping,
  };
}

const Object _unset = Object();

class TaskList {
  const TaskList({
    required this.id,
    required this.title,
    this.kind = ListKind.shopping,
    this.ownerMemberId,
    this.visibility = MoneyVisibility.shared,
    this.archived = false,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final ListKind kind;
  final String? ownerMemberId;
  final MoneyVisibility visibility;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  TaskList copyWith({
    Object? title = _unset,
    Object? kind = _unset,
    Object? ownerMemberId = _unset,
    Object? visibility = _unset,
    Object? archived = _unset,
    Object? updatedAt = _unset,
  }) {
    return TaskList(
      id: id,
      title: title == _unset ? this.title : title as String,
      kind: kind == _unset ? this.kind : kind as ListKind,
      ownerMemberId: ownerMemberId == _unset
          ? this.ownerMemberId
          : ownerMemberId as String?,
      visibility: visibility == _unset
          ? this.visibility
          : visibility as MoneyVisibility,
      archived: archived == _unset ? this.archived : archived as bool,
      createdAt: createdAt,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      deletedAt: deletedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'kind': kind.name,
    'owner_member_id': ownerMemberId,
    'visibility': visibility.name,
    'archived': archived ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'deleted_at': deletedAt?.millisecondsSinceEpoch,
  };

  static TaskList fromMap(Map<String, Object?> map) => TaskList(
    id: map['id'] as String,
    title: map['title'] as String,
    kind: ListKindLabel.fromDb(map['kind'] as String?),
    ownerMemberId: map['owner_member_id'] as String?,
    visibility: moneyVisibilityFromDb(map['visibility'] as String?),
    archived: (map['archived'] as num?)?.toInt() == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    deletedAt: (map['deleted_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['deleted_at'] as num).toInt(),
          ),
  );

  Map<String, Object?> toJson() => toMap();
  static TaskList fromJson(Map<String, Object?> json) => fromMap(json);
}

class TaskListItem {
  const TaskListItem({
    required this.id,
    required this.listId,
    required this.title,
    this.qty,
    this.amountMinor,
    this.categoryId,
    this.isDone = false,
    this.doneByMemberId,
    this.doneAt,
    this.note,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String listId;
  final String title;

  /// Количество строкой: `'2'`, `'1 кг'`, `'10 шт'`.
  final String? qty;

  /// Цена позиции в минорных единицах, если известна.
  final int? amountMinor;

  final String? categoryId;
  final bool isDone;
  final String? doneByMemberId;
  final DateTime? doneAt;
  final String? note;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  TaskListItem copyWith({
    Object? title = _unset,
    Object? qty = _unset,
    Object? amountMinor = _unset,
    Object? categoryId = _unset,
    Object? isDone = _unset,
    Object? doneByMemberId = _unset,
    Object? doneAt = _unset,
    Object? note = _unset,
    Object? sortOrder = _unset,
    Object? updatedAt = _unset,
  }) {
    return TaskListItem(
      id: id,
      listId: listId,
      title: title == _unset ? this.title : title as String,
      qty: qty == _unset ? this.qty : qty as String?,
      amountMinor: amountMinor == _unset
          ? this.amountMinor
          : amountMinor as int?,
      categoryId: categoryId == _unset
          ? this.categoryId
          : categoryId as String?,
      isDone: isDone == _unset ? this.isDone : isDone as bool,
      doneByMemberId: doneByMemberId == _unset
          ? this.doneByMemberId
          : doneByMemberId as String?,
      doneAt: doneAt == _unset ? this.doneAt : doneAt as DateTime?,
      note: note == _unset ? this.note : note as String?,
      sortOrder: sortOrder == _unset ? this.sortOrder : sortOrder as int,
      createdAt: createdAt,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime,
      deletedAt: deletedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'list_id': listId,
    'title': title,
    'qty': qty,
    'amount_minor': amountMinor,
    'category_id': categoryId,
    'is_done': isDone ? 1 : 0,
    'done_by_member_id': doneByMemberId,
    'done_at': doneAt?.millisecondsSinceEpoch,
    'note': note,
    'sort_order': sortOrder,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'deleted_at': deletedAt?.millisecondsSinceEpoch,
  };

  static TaskListItem fromMap(Map<String, Object?> map) => TaskListItem(
    id: map['id'] as String,
    listId: map['list_id'] as String,
    title: map['title'] as String,
    qty: map['qty'] as String?,
    amountMinor: (map['amount_minor'] as num?)?.toInt(),
    categoryId: map['category_id'] as String?,
    isDone: (map['is_done'] as num?)?.toInt() == 1,
    doneByMemberId: map['done_by_member_id'] as String?,
    doneAt: (map['done_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((map['done_at'] as num).toInt()),
    note: map['note'] as String?,
    sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (map['created_at'] as num).toInt(),
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (map['updated_at'] as num).toInt(),
    ),
    deletedAt: (map['deleted_at'] as num?) == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (map['deleted_at'] as num).toInt(),
          ),
  );

  Map<String, Object?> toJson() => toMap();
  static TaskListItem fromJson(Map<String, Object?> json) => fromMap(json);
}
