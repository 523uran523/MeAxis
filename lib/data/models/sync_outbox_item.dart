class SyncOutboxItem {
  const SyncOutboxItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    this.payloadJson,
    required this.idempotencyKey,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String? payloadJson;
  final String idempotencyKey;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'operation': operation,
        'payload_json': payloadJson,
        'idempotency_key': idempotencyKey,
        'created_at': createdAt.millisecondsSinceEpoch,
        'attempts': attempts,
        'last_error': lastError,
      };

  static SyncOutboxItem fromMap(Map<String, Object?> map) => SyncOutboxItem(
        id: map['id'] as String,
        entityType: map['entity_type'] as String,
        entityId: map['entity_id'] as String,
        operation: map['operation'] as String,
        payloadJson: map['payload_json'] as String?,
        idempotencyKey: map['idempotency_key'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['created_at'] as num).toInt(),
        ),
        attempts: (map['attempts'] as num?)?.toInt() ?? 0,
        lastError: map['last_error'] as String?,
      );
}