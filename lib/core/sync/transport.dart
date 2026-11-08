import 'dart:async';

import '../sync/snapshot_crypto.dart';

/// Result of a sync operation.
class SyncResult {
  const SyncResult({
    required this.success,
    this.message,
    this.bytesTransferred = 0,
  });

  final bool success;
  final String? message;
  final int bytesTransferred;

  factory SyncResult.ok({String? message, int bytes = 0}) =>
      SyncResult(success: true, message: message, bytesTransferred: bytes);

  factory SyncResult.fail(String message) => SyncResult(success: false, message: message);
}

/// Discovered peer device.
class SyncPeer {
  const SyncPeer({
    required this.id,
    required this.name,
    required this.transportType,
    this.metadata = const {},
  });

  final String id;
  final String name;
  final SyncTransportType transportType;
  final Map<String, dynamic> metadata;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncPeer && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Transport type identifier.
enum SyncTransportType {
  file,
  bluetooth,
  lan,
  yandexDisk,
}

/// Abstract transport for snapshot sync.
abstract class SyncTransport {
  /// Unique transport identifier.
  String get id;

  /// Human-readable name.
  String get displayName;

  /// Transport type.
  SyncTransportType get type;

  /// Whether this transport is available on current platform.
  Future<bool> get isAvailable;

  /// Start discovery/advertising.
  /// Returns stream of discovered peers.
  Stream<SyncPeer> discover({Duration? timeout});

  /// Stop discovery.
  Future<void> stopDiscovery();

  /// Send snapshot to a peer.
  /// [plainSnapshot] is the decrypted snapshot map.
  /// [passphrase] is used to encrypt before sending.
  Future<SyncResult> sendSnapshot({
    required SyncPeer peer,
    required Map<String, dynamic> plainSnapshot,
    required String passphrase,
  });

  /// Listen for incoming snapshot.
  /// Returns stream of (peer, encryptedSnapshotJson, passphraseEnteredByUser).
  /// The passphrase must be provided by user via UI when receiving.
  Stream<({SyncPeer peer, String encryptedSnapshot, String passphrase})> receive();

  /// Cancel any ongoing operation.
  Future<void> cancel();

  /// Clean up resources.
  Future<void> dispose();
}

/// Helper to create encrypted envelope for transport.
String createTransportEnvelope(Map<String, dynamic> plain, String passphrase) {
  return SnapshotCrypto.encryptSnapshot(plain, passphrase);
}

/// Helper to parse received envelope.
Map<String, dynamic> parseTransportEnvelope(String envelope, String passphrase) {
  return SnapshotCrypto.readSnapshot(envelope, passphrase: passphrase);
}