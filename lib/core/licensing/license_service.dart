import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'license_payload.dart';

/// License state exposed to the UI.
enum LicenseState {
  /// The 30-day full-feature demo is running.
  demo,

  /// The demo ended and no valid license is active.
  demoExpired,

  /// A valid Premium license is active.
  premium,

  /// A license was activated but its expiry date has passed.
  premiumExpired,
}

/// Result of activating a license key.
class LicenseActivationResult {
  const LicenseActivationResult._({
    required this.success,
    this.error,
    this.payload,
  });

  factory LicenseActivationResult.success(LicensePayload payload) =>
      LicenseActivationResult._(success: true, payload: payload);

  factory LicenseActivationResult.failure(String error) =>
      LicenseActivationResult._(success: false, error: error);

  final bool success;
  final String? error;
  final LicensePayload? payload;
}

class _LicenseVerification {
  const _LicenseVerification._({this.payload, this.error});

  factory _LicenseVerification.valid(LicensePayload payload) =>
      _LicenseVerification._(payload: payload);

  factory _LicenseVerification.invalid(String error) =>
      _LicenseVerification._(error: error);

  final LicensePayload? payload;
  final String? error;
}

/// Offline license and demo manager.
///
/// - The demo lasts 30 days from the first launch.
/// - A license is a compact `MEAXIS1.<payload>.<signature>` string signed with
///   Ed25519. Only the public key is embedded here.
/// - Clock rollback is detected using the last seen wall-clock timestamp, so
///   changing the system date backwards does not extend the demo.
class LicenseService extends ChangeNotifier {
  LicenseService._(this._prefs, this._clock, String publicKeyBase64)
      : _publicKeyBytes = _tryDecodeBase64(publicKeyBase64) ?? const <int>[];

  static const String keyPrefix = 'MEAXIS1';
  static const Duration demoDuration = Duration(days: 30);
  static const Duration clockTolerance = Duration(hours: 1);

  /// Public key used to verify production license keys.
  ///
  /// The matching private key must never be committed. Use
  /// `tool/license_tool.dart` to generate and sign licenses.
  static const String defaultPublicKeyBase64 =
      'U+0nPkwuIb9q5LSP+bFSqmn8iHvQj5RxAH863/LQfPw=';

  static const String _demoStartKey = 'license_demo_started_at';
  static const String _lastSeenKey = 'license_last_seen_at';
  static const String _licenseKey = 'license_key';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  final List<int> _publicKeyBytes;

  late DateTime _demoStartedAt;
  DateTime _now = DateTime.now().toUtc();
  LicensePayload? _license;
  String? _lastError;
  bool _debugUnlocked = false;

  /// Loads persisted state and restores a previously activated license.
  static Future<LicenseService> load({
    SharedPreferences? preferences,
    DateTime Function()? clock,
    String publicKeyBase64 = defaultPublicKeyBase64,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final service = LicenseService._(
      prefs,
      clock ?? DateTime.now,
      publicKeyBase64,
    );
    await service._initialize();
    return service;
  }

  DateTime get now => _now;

  DateTime get demoStartedAt => _demoStartedAt;

  LicensePayload? get license => _license;

  String? get lastError => _lastError;

  bool get clockTampered =>
      _clock().toUtc().isBefore(_now.subtract(clockTolerance));

  bool get isPremium => _license != null && !_license!.isExpiredAt(_now);

  bool get isDemoExpired =>
      !_now.isBefore(_demoStartedAt.add(demoDuration));

  /// True when the app must be blocked behind the activation screen.
  bool get isLocked =>
      !isPremium && isDemoExpired && !_debugUnlocked;

  /// Session-only bypass for development builds.
  ///
  /// Not persisted: a restart re-checks the demo and license.
  void debugUnlock() {
    if (!kDebugMode) return;
    _debugUnlocked = true;
    notifyListeners();
  }

  int get demoDaysLeft {
    final left = demoDuration - _now.difference(_demoStartedAt);
    if (left <= Duration.zero) return 0;
    final days = (left.inSeconds / Duration.secondsPerDay).ceil();
    return days.clamp(0, demoDuration.inDays).toInt();
  }

  LicenseState get state {
    if (isPremium) return LicenseState.premium;
    if (_license != null && _license!.isExpiredAt(_now)) {
      return LicenseState.premiumExpired;
    }
    if (isDemoExpired) return LicenseState.demoExpired;
    return LicenseState.demo;
  }

  Future<void> _initialize() async {
    final wall = _clock().toUtc();
    _now = _effectiveNow(wall);

    final startMs = _prefs.getInt(_demoStartKey);
    if (startMs == null) {
      _demoStartedAt = _now;
      await _prefs.setInt(_demoStartKey, _now.millisecondsSinceEpoch);
    } else {
      _demoStartedAt = DateTime.fromMillisecondsSinceEpoch(
        startMs,
        isUtc: true,
      );
    }

    await _touchClock(wall);

    final stored = _prefs.getString(_licenseKey);
    if (stored != null && stored.trim().isNotEmpty) {
      final result = await _verifyKey(stored);
      _license = result.payload;
      _lastError = result.payload == null ? result.error : null;
    }
  }

  /// Re-evaluates the demo and license against the current clock.
  ///
  /// Call on app resume and before showing the activation gate.
  Future<void> refresh() async {
    final wall = _clock().toUtc();
    _now = _effectiveNow(wall);
    await _touchClock(wall);
    notifyListeners();
  }

  /// Validates and persists a license key.
  Future<LicenseActivationResult> activate(String rawKey) async {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      return _fail('Введите лицензионный ключ.');
    }

    final wall = _clock().toUtc();
    _now = _effectiveNow(wall);

    final result = await _verifyKey(trimmed);
    final payload = result.payload;
    if (payload == null) {
      return _fail(result.error ?? 'Ключ недействителен.');
    }

    if (payload.isExpiredAt(_now)) {
      return _fail('Срок действия ключа истёк.');
    }

    if (payload.issuedAt.isAfter(_now.add(const Duration(days: 1)))) {
      return _fail('Дата выпуска ключа находится в будущем.');
    }

    _license = payload;
    _lastError = null;
    await _prefs.setString(_licenseKey, trimmed);
    await _touchClock(wall);
    notifyListeners();
    return LicenseActivationResult.success(payload);
  }

  /// Removes the stored license (used for switching to another key).
  Future<void> deactivate() async {
    _license = null;
    _lastError = null;
    await _prefs.remove(_licenseKey);
    notifyListeners();
  }

  LicenseActivationResult _fail(String error) {
    _lastError = error;
    notifyListeners();
    return LicenseActivationResult.failure(error);
  }

  DateTime _effectiveNow(DateTime wall) {
    final lastMs = _prefs.getInt(_lastSeenKey);
    if (lastMs != null) {
      final lastSeen = DateTime.fromMillisecondsSinceEpoch(lastMs, isUtc: true);
      if (wall.isBefore(lastSeen.subtract(clockTolerance))) {
        // The wall clock moved backwards. Use the last known time so the demo
        // cannot be extended by changing the system date.
        return lastSeen;
      }
    }
    return wall;
  }

  Future<void> _touchClock(DateTime wall) async {
    final lastMs = _prefs.getInt(_lastSeenKey);
    final current = wall.millisecondsSinceEpoch;
    if (lastMs == null || current > lastMs) {
      await _prefs.setInt(_lastSeenKey, current);
    }
  }

  Future<_LicenseVerification> _verifyKey(String raw) async {
    final parts = raw.split('.');
    if (parts.length != 3 || parts[0] != keyPrefix) {
      return _LicenseVerification.invalid('Неверный формат ключа.');
    }

    final payloadBytes = _tryDecodeBase64Url(parts[1]);
    final signatureBytes = _tryDecodeBase64Url(parts[2]);
    if (payloadBytes == null || signatureBytes == null) {
      return _LicenseVerification.invalid('Неверный формат ключа.');
    }
    if (signatureBytes.length != 64) {
      return _LicenseVerification.invalid('Неверная длина подписи.');
    }
    if (_publicKeyBytes.length != 32) {
      return _LicenseVerification.invalid('Публичный ключ повреждён.');
    }

    bool valid;
    try {
      final algorithm = Ed25519();
      valid = await algorithm.verify(
        payloadBytes,
        signature: Signature(
          signatureBytes,
          publicKey: SimplePublicKey(
            _publicKeyBytes,
            type: KeyPairType.ed25519,
          ),
        ),
      );
    } catch (_) {
      return _LicenseVerification.invalid('Не удалось проверить подпись.');
    }

    if (!valid) {
      return _LicenseVerification.invalid('Подпись ключа недействительна.');
    }

    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(utf8.decode(payloadBytes));
      if (decoded is! Map<String, dynamic>) {
        return _LicenseVerification.invalid('Повреждённые данные лицензии.');
      }
      json = decoded;
    } catch (_) {
      return _LicenseVerification.invalid('Повреждённые данные лицензии.');
    }

    final payload = LicensePayload.fromJson(json);
    if (payload == null) {
      return _LicenseVerification.invalid('Повреждённые данные лицензии.');
    }
    if (payload.version != LicensePayload.supportedVersion) {
      return _LicenseVerification.invalid(
        'Неподдерживаемая версия лицензии.',
      );
    }
    if (payload.plan != LicensePayload.premiumPlan) {
      return _LicenseVerification.invalid('Неизвестный тариф лицензии.');
    }

    return _LicenseVerification.valid(payload);
  }

  static List<int>? _tryDecodeBase64(String value) {
    try {
      return base64.decode(value);
    } catch (_) {
      return null;
    }
  }

  static List<int>? _tryDecodeBase64Url(String value) {
    try {
      final padded = value.padRight((value.length + 3) ~/ 4 * 4, '=');
      return base64Url.decode(padded);
    } catch (_) {
      return null;
    }
  }
}
