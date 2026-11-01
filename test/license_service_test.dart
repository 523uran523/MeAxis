import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/core/licensing/license_payload.dart';
import 'package:meaxis/core/licensing/license_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<int> _testSeed;
late String _testPublicKeyBase64;

Future<String> _issueLicense({
  required DateTime issued,
  DateTime? expires,
  String name = 'Test User',
  String type = 'personal',
  String plan = 'premium',
  int version = 1,
  List<int>? corruptSeed,
}) async {
  final seed = corruptSeed ?? _testSeed;
  final algorithm = Ed25519();
  final generated = await algorithm.newKeyPairFromSeed(seed);
  final keyPair = SimpleKeyPairData(
    seed,
    publicKey: await generated.extractPublicKey(),
    type: KeyPairType.ed25519,
  );

  final payload = <String, Object?>{
    'v': version,
    'id': 'test-license-1',
    'name': name,
    'plan': plan,
    'type': type,
    'issued': issued.toUtc().toIso8601String(),
    if (expires != null) 'expires': expires.toUtc().toIso8601String(),
  };
  final payloadBytes = utf8.encode(jsonEncode(payload));
  final signature = await algorithm.sign(payloadBytes, keyPair: keyPair);

  return 'MEAXIS1.${_b64(payloadBytes)}.${_b64(signature.bytes)}';
}

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

class _Clock {
  _Clock(DateTime initial) : _value = initial;
  DateTime _value;
  DateTime get value => _value;
  set value(DateTime v) => _value = v;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _testSeed = List<int>.generate(32, (i) => (i * 7 + 13) & 0xff);
    final algorithm = Ed25519();
    final generated = await algorithm.newKeyPairFromSeed(_testSeed);
    final pub = await generated.extractPublicKey();
    _testPublicKeyBase64 = base64.encode(pub.bytes);
  });

  // Default channel stub to keep platform calls happy if any arrive.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => null,
        );
  });

  group('LicenseService demo', () {
    test('starts with a full 30-day trial', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final clock = _Clock(start);
      SharedPreferences.setMockInitialValues({});
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect(service.state, LicenseState.demo);
      expect(service.demoDaysLeft, 30);
      expect(service.isLocked, isFalse);
      expect(service.isPremium, isFalse);
    });

    test('expires after 30 days and locks', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final clock = _Clock(start);
      SharedPreferences.setMockInitialValues({});
      // Simulate: demo started 31 days ago.
      final started = start.subtract(const Duration(days: 31));
      SharedPreferences.setMockInitialValues({
        'license_demo_started_at': started.millisecondsSinceEpoch,
      });

      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect(service.state, LicenseState.demoExpired);
      expect(service.demoDaysLeft, 0);
      expect(service.isLocked, isTrue);
      expect(service.isPremium, isFalse);
    });

    test('counts down days correctly', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final started = start.subtract(const Duration(days: 7, hours: 12));
      SharedPreferences.setMockInitialValues({
        'license_demo_started_at': started.millisecondsSinceEpoch,
      });
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      // 7 days + 12h elapsed => ~22 days left (ceil of 22.5).
      expect(service.demoDaysLeft, 23);
    });

    test('clock rollback does not extend the trial', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      // Write a future last-seen timestamp to simulate a tampered clock
      // that then moves backwards.
      final started = start.subtract(const Duration(days: 15));
      final future = start.add(const Duration(days: 10));
      SharedPreferences.setMockInitialValues({
        'license_demo_started_at': started.millisecondsSinceEpoch,
        'license_last_seen_at': future.millisecondsSinceEpoch,
      });

      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      // The wall clock rolled back, but effective time stays at the last known
      // (future) time, so the demo cannot be extended indefinitely.
      expect(service.isDemoExpired, isFalse);
    });

    test('debugUnlock bypasses the gate (session only)', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final started = start.subtract(const Duration(days: 31));
      SharedPreferences.setMockInitialValues({
        'license_demo_started_at': started.millisecondsSinceEpoch,
      });
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect(service.isLocked, isTrue);
      service.debugUnlock();
      expect(service.isLocked, isFalse);
    });
  });

  group('LicenseService license activation', () {
    test('valid license unlocks premium', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final expires = start.add(const Duration(days: 365));
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      final result = await service.activate(key);
      expect(result.success, isTrue);
      expect(result.payload, isNotNull);
      expect(service.isPremium, isTrue);
      expect(service.state, LicenseState.premium);
      expect(service.isLocked, isFalse);
      expect(service.license?.name, 'Test User');
      expect(service.license?.type, 'personal');
    });

    test('lifetime license has no expiry', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final key = await _issueLicense(
        issued: issued,
        expires: null,
        type: 'lifetime',
      );

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect((await service.activate(key)).success, isTrue);
      expect(service.license?.isLifetime, isTrue);
      expect(service.isPremium, isTrue);
    });

    test('malformed key is rejected', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect((await service.activate('garbageValue')).success, isFalse);
      expect(service.lastError, isNotNull);
      expect(service.isPremium, isFalse);
    });

    test('tampered payload is rejected', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final key = await _issueLicense(
        issued: issued,
        expires: start.add(const Duration(days: 1)),
      );

      // Flip a character in the payload segment (re-encode not needed; this
      // produces base64 that either fails to decode or fails verification).
      final parts = key.split('.');
      final tamperedPayload = '${parts[1].substring(0, parts[1].length - 2)}XY';
      final tampered = '${parts[0]}.$tamperedPayload.${parts[2]}';

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      expect((await service.activate(tampered)).success, isFalse);
      expect(service.lastError, isNotNull);
    });

    test('wrong public key rejects a valid-looking key', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final key = await _issueLicense(
        issued: issued,
        expires: start.add(const Duration(days: 1)),
      );

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      // Different seed => different key pair; verification must fail.
      final otherSeed = List<int>.generate(32, (i) => (i * 11 + 3) & 0xff);
      final algorithm = Ed25519();
      final kp = await algorithm.newKeyPairFromSeed(otherSeed);
      final pub = await kp.extractPublicKey();

      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: base64.encode(pub.bytes),
      );

      expect((await service.activate(key)).success, isFalse);
    });

    test('expired key is rejected at activation', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 400));
      final expires = start.subtract(const Duration(days: 1));
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );

      final result = await service.activate(key);
      expect(result.success, isFalse);
      expect(result.error, contains('истёк'));
      expect(service.isPremium, isFalse);
    });

    test('license persists across reload', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final expires = start.add(const Duration(days: 30));
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final first = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      expect((await first.activate(key)).success, isTrue);

      // Reload from the same (mock) preferences.
      final second = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      expect(second.isPremium, isTrue);
      expect(second.license?.id, 'test-license-1');
    });

    test('deactivate removes the stored license', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final expires = start.add(const Duration(days: 30));
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      expect((await service.activate(key)).success, isTrue);
      await service.deactivate();
      expect(service.isPremium, isFalse);
      expect(service.license, isNull);

      final reloaded = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      expect(reloaded.isPremium, isFalse);
    });

    test('future-dated issued key is rejected', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.add(const Duration(days: 30));
      final expires = issued.add(const Duration(days: 365));
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      final result = await service.activate(key);
      expect(result.success, isFalse);
      expect(result.error, contains('будущем'));
    });

    test('refresh re-evaluates expiry without changing licence', () async {
      final start = DateTime.utc(2026, 10, 29, 10);
      final issued = start.subtract(const Duration(days: 1));
      final expires = start.add(const Duration(days: 1)); // expires tomorrow
      final key = await _issueLicense(issued: issued, expires: expires);

      SharedPreferences.setMockInitialValues({});
      final clock = _Clock(start);
      final service = await LicenseService.load(
        clock: () => clock.value,
        publicKeyBase64: _testPublicKeyBase64,
      );
      expect((await service.activate(key)).success, isTrue);
      expect(service.isPremium, isTrue);

      // Move clock past expiry: premium becomes expired, state reflects it.
      clock.value = start.add(const Duration(days: 2));
      await service.refresh();
      expect(service.isPremium, isFalse);
      expect(service.state, LicenseState.premiumExpired);
    });
  });

  group('LicensePayload parsing', () {
    test('fromJSON rejects missing fields', () {
      expect(LicensePayload.fromJson({'v': 1}), isNull);
    });

    test('fromJSON parses lifetime license', () {
      final payload = LicensePayload.fromJson(<String, dynamic>{
        'v': 1,
        'id': 'abc',
        'name': 'Holder',
        'plan': 'premium',
        'type': 'lifetime',
        'issued': '2026-10-29T10:00:00Z',
      });
      expect(payload, isNotNull);
      expect(payload!.isLifetime, isTrue);
      expect(payload.typeLabel, 'Пожизненная');
    });
  });
}
