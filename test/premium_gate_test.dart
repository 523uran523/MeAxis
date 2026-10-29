import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/app/theme/app_theme.dart';
import 'package:meaxis/core/licensing/license_service.dart';
import 'package:meaxis/features/licensing/premium_gate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<int> _seed;
late String _publicKeyBase64;

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

Future<String> _issuePremium({
  required DateTime issued,
  required DateTime expires,
}) async {
  final algorithm = Ed25519();
  final generated = await algorithm.newKeyPairFromSeed(_seed);
  final keyPair = SimpleKeyPairData(
    _seed,
    publicKey: await generated.extractPublicKey(),
    type: KeyPairType.ed25519,
  );
  final payload = <String, Object?>{
    'v': 1,
    'id': 'widget-test',
    'name': 'Widget Test',
    'plan': 'premium',
    'type': 'personal',
    'issued': issued.toUtc().toIso8601String(),
    'expires': expires.toUtc().toIso8601String(),
  };
  final bytes = utf8.encode(jsonEncode(payload));
  final signature = await algorithm.sign(bytes, keyPair: keyPair);
  return 'MEAXIS1.${_b64(bytes)}.${_b64(signature.bytes)}';
}

Widget _host(LicenseService license, Widget child) {
  return ChangeNotifierProvider<LicenseService>.value(
    value: license,
    child: CupertinoApp(
      theme: buildCupertinoTheme(Brightness.light),
      home: CupertinoPageScaffold(
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final algorithm = Ed25519();
    final pair = await algorithm.newKeyPair();
    _seed = await pair.extractPrivateKeyBytes();
    _publicKeyBase64 = base64Encode((await pair.extractPublicKey()).bytes);
  });

  testWidgets('demo unlocks the feature', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final license = await LicenseService.load(
      publicKeyBase64: _publicKeyBase64,
    );

    await tester.pumpWidget(
      _host(
        license,
        const PremiumGate(child: Text('PREMIUM-CONTENT')),
      ),
    );
    await tester.pump();

    expect(find.text('PREMIUM-CONTENT'), findsOneWidget);
    expect(find.text('Возможность Premium'), findsNothing);
  });

  testWidgets('expired demo hides the feature', (tester) async {
    final now = DateTime.now().toUtc();
    SharedPreferences.setMockInitialValues({
      'license_demo_started_at':
          now.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
      'license_last_seen_at': now.millisecondsSinceEpoch,
    });
    final license = await LicenseService.load(
      preferences: await SharedPreferences.getInstance(),
      clock: () => now,
      publicKeyBase64: _publicKeyBase64,
    );

    await tester.pumpWidget(
      _host(
        license,
        const PremiumGate(child: Text('PREMIUM-CONTENT')),
      ),
    );
    await tester.pump();

    expect(find.text('PREMIUM-CONTENT'), findsNothing);
    expect(find.text('Возможность Premium'), findsOneWidget);
    expect(find.text('Открыть лицензию'), findsOneWidget);
  });

  testWidgets('active premium license unlocks the feature', (tester) async {
    final now = DateTime.now().toUtc();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final key = await _issuePremium(
      issued: now.subtract(const Duration(days: 1)),
      expires: now.add(const Duration(days: 365)),
    );
    await prefs.setString('license_key', key);

    final license = await LicenseService.load(
      preferences: prefs,
      clock: () => now,
      publicKeyBase64: _publicKeyBase64,
    );

    await tester.pumpWidget(
      _host(
        license,
        const PremiumGate(child: Text('PREMIUM-CONTENT')),
      ),
    );
    await tester.pump();

    expect(license.isPremium, isTrue);
    expect(find.text('PREMIUM-CONTENT'), findsOneWidget);
  });
}
