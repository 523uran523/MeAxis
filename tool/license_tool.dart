// Offline license key tool for MeAxis.
//
// This tool is NOT part of the shipped app. It generates the Ed25519 key pair
// and signs license payloads. Keep the private key outside the repository.
//
// Usage (from the repository root):
//   dart run tool/license_tool.dart generate
//   dart run tool/license_tool.dart sign --name "Иван" --days 365
//   dart run tool/license_tool.dart sign --name "Иван" --lifetime
//   dart run tool/license_tool.dart verify <license-key>
//
// Default key directory: ../MeAxis-license-keys (outside the repo).

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

const String _prefix = 'MEAXIS1';
const String _defaultKeyDir = '../MeAxis-license-keys';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    _usage();
    exit(64);
  }

  switch (args.first) {
    case 'generate':
      await _generate(args.skip(1).toList());
    case 'sign':
      await _sign(args.skip(1).toList());
    case 'verify':
      await _verify(args.skip(1).toList());
    default:
      _usage();
      exit(64);
  }
}

void _usage() {
  stdout.writeln('''
MeAxis license tool

  generate [--out <dir>]
      Create an Ed25519 key pair. Default directory: $_defaultKeyDir
      Writes private.key (keep secret!) and public.key (embed in the app).

  sign --private <private.key> --name "Name" [options]
      Sign a license and print the key.
      Options:
        --email <email>      holder email (optional)
        --days <number>      validity in days (default 365)
        --lifetime           no expiry date
        --id <id>            custom license id
        --type <type>        personal | lifetime | subscription (default personal)

  verify <license-key> [--public <public.key>]
      Verify a license key with the public key.
''');
}

Future<void> _generate(List<String> args) async {
  final outDir = _option(args, '--out') ?? _defaultKeyDir;
  final directory = Directory(outDir);
  await directory.create(recursive: true);

  final privateFile = File(_join(directory.path, 'private.key'));
  final publicFile = File(_join(directory.path, 'public.key'));

  if (await privateFile.exists()) {
    stderr.writeln(
      'Refusing to overwrite ${privateFile.path}. '
      'Move it away or use --out with a different directory.',
    );
    exit(1);
  }

  final random = Random.secure();
  final seed = List<int>.generate(32, (_) => random.nextInt(256));
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPairFromSeed(seed);
  final publicKey = await keyPair.extractPublicKey();

  await privateFile.writeAsString(base64.encode(seed));
  await publicFile.writeAsString(base64.encode(publicKey.bytes));

  stdout.writeln('Private key: ${privateFile.path} (keep it secret!)');
  stdout.writeln('Public key:  ${publicFile.path}');
  stdout.writeln('');
  stdout.writeln('Embed this public key in the app:');
  stdout.writeln(base64.encode(publicKey.bytes));
}

Future<void> _sign(List<String> args) async {
  final privatePath =
      _option(args, '--private') ?? _join(_defaultKeyDir, 'private.key');
  final privateFile = File(privatePath);
  if (!await privateFile.exists()) {
    stderr.writeln('Private key not found: $privatePath');
    stderr.writeln('Run "generate" first.');
    exit(1);
  }

  final lifetime = args.contains('--lifetime');
  final name = _option(args, '--name') ?? 'MeAxis Premium';
  final email = _option(args, '--email');
  final type = _option(args, '--type') ?? (lifetime ? 'lifetime' : 'personal');
  final days = int.tryParse(_option(args, '--days') ?? '365') ?? 365;
  final id = _option(args, '--id') ?? _randomLicenseId();

  final issued = DateTime.now().toUtc();
  final expires = lifetime ? null : issued.add(Duration(days: days));

  final payload = <String, Object?>{
    'v': 1,
    'id': id,
    'name': name,
    if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
    'plan': 'premium',
    'type': type,
    'issued': issued.toIso8601String(),
    if (expires != null) 'expires': expires.toIso8601String(),
  };

  final payloadBytes = utf8.encode(jsonEncode(payload));
  final seed = base64.decode((await privateFile.readAsString()).trim());
  if (seed.length != 32) {
    stderr.writeln('Invalid private key: expected 32 bytes, got ${seed.length}.');
    exit(1);
  }

  final algorithm = Ed25519();
  final generated = await algorithm.newKeyPairFromSeed(seed);
  final publicKey = await generated.extractPublicKey();
  final keyPair = SimpleKeyPairData(
    seed,
    publicKey: publicKey,
    type: KeyPairType.ed25519,
  );
  final signature = await algorithm.sign(payloadBytes, keyPair: keyPair);

  final license =
      '$_prefix.${_encode(payloadBytes)}.${_encode(signature.bytes)}';

  stdout.writeln('License id: $id');
  stdout.writeln('Holder:     $name');
  stdout.writeln('Issued:     ${issued.toIso8601String()}');
  stdout.writeln(
    'Expires:    ${expires == null ? 'never (lifetime)' : expires.toIso8601String()}',
  );
  stdout.writeln('');
  stdout.writeln(license);
}

Future<void> _verify(List<String> args) async {
  final license = args.firstWhere(
    (arg) => !arg.startsWith('--'),
    orElse: () {
      stderr.writeln('Pass the license key as the first argument.');
      exit(64);
    },
  );
  final publicPath =
      _option(args, '--public') ?? _join(_defaultKeyDir, 'public.key');
  final publicFile = File(publicPath);
  if (!await publicFile.exists()) {
    stderr.writeln('Public key not found: $publicPath');
    exit(1);
  }

  final parts = license.trim().split('.');
  if (parts.length != 3 || parts[0] != _prefix) {
    stderr.writeln('Malformed license key.');
    exit(1);
  }

  final payloadBytes = _decode(parts[1]);
  final signatureBytes = _decode(parts[2]);
  if (payloadBytes == null || signatureBytes == null) {
    stderr.writeln('Malformed license key (base64).');
    exit(1);
  }

  final publicKeyBytes = base64.decode((await publicFile.readAsString()).trim());
  final algorithm = Ed25519();
  final valid = await algorithm.verify(
    payloadBytes,
    signature: Signature(
      signatureBytes,
      publicKey: SimplePublicKey(
        publicKeyBytes,
        type: KeyPairType.ed25519,
      ),
    ),
  );

  if (!valid) {
    stderr.writeln('INVALID signature.');
    exit(1);
  }

  final payload = jsonDecode(utf8.decode(payloadBytes)) as Map<String, dynamic>;
  stdout.writeln('VALID signature.');
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(payload));
}

String? _option(List<String> args, String name) {
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == name) return args[i + 1];
  }
  return null;
}

String _join(String a, String b) => '$a${Platform.pathSeparator}$b';

String _encode(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

List<int>? _decode(String value) {
  try {
    final padded = value.padRight((value.length + 3) ~/ 4 * 4, '=');
    return base64Url.decode(padded);
  } catch (_) {
    return null;
  }
}

String _randomLicenseId() {
  final random = Random.secure();
  final bytes = List<int>.generate(8, (_) => random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
