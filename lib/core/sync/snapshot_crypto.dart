import 'dart:convert';
import 'dart:typed_data';

import '../yandex/yandex_crypto.dart';

/// Encrypted snapshot format:
/// ```
/// {
///   "version": 1,
///   "encrypted": true,
///   "data": "<base64>",
///   "exportedAt": "ISO8601",
///   "checksum": "<sha256 of decrypted json>"
/// }
/// ```
/// If not encrypted:
/// ```
/// {
///   "version": 1,
///   "encrypted": false,
///   "data": { ...plain json... },
///   "exportedAt": "ISO8601"
/// }
/// ```
class SnapshotCrypto {
  static const int _version = 1;

  /// Encrypts a JSON-serializable map with passphrase.
  /// Returns base64-encoded envelope ready for file/share.
  static String encryptSnapshot(Map<String, dynamic> plain, String passphrase) {
    final jsonStr = const JsonEncoder.withIndent('  ').convert(plain);
    final plainBytes = utf8.encode(jsonStr);
    final encrypted = YandexCrypto.encrypt(Uint8List.fromList(plainBytes), passphrase);
    final envelope = {
      'version': _version,
      'encrypted': true,
      'data': base64Encode(encrypted),
      'exportedAt': DateTime.now().toIso8601String(),
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Decrypts an envelope string with passphrase.
  /// Returns the original plain map.
  /// Throws FormatException if envelope invalid or passphrase wrong.
  static Map<String, dynamic> decryptSnapshot(String envelopeJson, String passphrase) {
    final envelope = jsonDecode(envelopeJson) as Map<String, dynamic>;
    final version = envelope['version'] as int?;
    if (version != _version) {
      throw FormatException('Unsupported snapshot version: $version');
    }
    final encrypted = envelope['encrypted'] as bool?;
    if (encrypted != true) {
      throw FormatException('Snapshot is not encrypted');
    }
    final dataB64 = envelope['data'] as String?;
    if (dataB64 == null) {
      throw FormatException('Missing encrypted data');
    }
    final encryptedBytes = base64Decode(dataB64);
    final decrypted = YandexCrypto.decrypt(encryptedBytes, passphrase);
    final jsonStr = utf8.decode(decrypted);
    return jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  /// Creates a plain (unencrypted) snapshot envelope.
  static String createPlainSnapshot(Map<String, dynamic> plain) {
    final envelope = {
      'version': _version,
      'encrypted': false,
      'data': plain,
      'exportedAt': DateTime.now().toIso8601String(),
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Reads a snapshot envelope (encrypted or plain).
  /// If encrypted and passphrase is null/empty -> throws.
  static Map<String, dynamic> readSnapshot(String envelopeJson, {String? passphrase}) {
    final envelope = jsonDecode(envelopeJson) as Map<String, dynamic>;
    final version = envelope['version'] as int?;
    if (version != _version) {
      throw FormatException('Unsupported snapshot version: $version');
    }
    final encrypted = envelope['encrypted'] as bool? ?? false;
    if (encrypted) {
      if (passphrase == null || passphrase.isEmpty) {
        throw FormatException('Passphrase required for encrypted snapshot');
      }
      return decryptSnapshot(envelopeJson, passphrase);
    } else {
      final data = envelope['data'];
      if (data is Map<String, dynamic>) return data;
      throw FormatException('Plain snapshot data is not a map');
    }
  }

  /// Checks if a file/envelope looks like our snapshot format.
  static bool isSnapshotFile(String content) {
    try {
      final envelope = jsonDecode(content) as Map<String, dynamic>;
      return envelope['version'] == _version &&
          envelope.containsKey('encrypted') &&
          envelope.containsKey('data') &&
          envelope.containsKey('exportedAt');
    } catch (_) {
      return false;
    }
  }
}