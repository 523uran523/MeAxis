import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../sync_transport.dart';
import '../../data/models/sync_outbox_item.dart';
import '../../data/repositories/sync_repository.dart';
import 'yandex_crypto.dart';
import 'yandex_oauth_service.dart';

class YandexDiskTransport implements SyncTransport {
  YandexDiskTransport({
    required this.oauth,
    required this.repository,
    this.remotePath = 'disk:/finance_sync.json',
  });

  final YandexOAuthService oauth;
  final SyncRepository repository;
  final String remotePath;

  @override
  Future<Map<String, dynamic>> Function()? backupProvider;
  String? Function()? passphraseProvider;

  String? get _token => oauth.tokens?.accessToken;

  bool _isSignedIn() => oauth.isSignedIn && _token != null;

  @override
  String? get currentUserId =>
      oauth.profile?.id ?? (oauth.tokens?.accessToken.hashCode.toString());

  @override
  bool get isSignedIn => _isSignedIn();

  @override
  bool get pushAlways => false;

  @override
  Future<void> signIn({required String email, required String password}) async {
    // Yandex browser login is performed via YandexOAuthService.launchAuthorize.
    // This transport only validates existing OAuth tokens.
    if (!_isSignedIn()) {
      throw StateError('Yandex account is not connected');
    }
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    await signIn(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    await oauth.signOut();
  }

  @override
  Future<SyncPushResult> push(List<SyncOutboxItem> items) async {
    if (!_isSignedIn()) {
      return const SyncPushResult(failed: <String, String>{});
    }

    final token = _token!;
    final data = backupProvider == null ? null : await backupProvider!();
    if (data == null) {
      return const SyncPushResult();
    }

    try {
      // 1. Ask Yandex for an upload URL.
      final encodedPath = Uri.encodeQueryComponent(remotePath);
      final uploadInfoResponse = await http.get(
        Uri.parse(
          'https://cloud-api.yandex.net/v1/disk/resources/upload'
          '?path=$encodedPath&overwrite=true',
        ),
        headers: <String, String>{'Authorization': 'OAuth $token'},
      );

      if (uploadInfoResponse.statusCode < 200 ||
          uploadInfoResponse.statusCode >= 300) {
        throw StateError(
          'Yandex upload URL failed: ${uploadInfoResponse.statusCode} '
          '${uploadInfoResponse.body}',
        );
      }

      final uploadInfo =
          jsonDecode(uploadInfoResponse.body) as Map<String, dynamic>;
      final uploadUrl = uploadInfo['href'] as String?;
      if (uploadUrl == null || uploadUrl.isEmpty) {
        throw StateError('Yandex upload URL is empty');
      }

      // 2. Encode (and optionally encrypt) JSON backup.
      final jsonBytes = utf8.encode(jsonEncode(data));
      final passphrase = passphraseProvider?.call();
      final bytes = passphrase == null || passphrase.trim().isEmpty
          ? jsonBytes
          : YandexCrypto.encrypt(
              Uint8List.fromList(jsonBytes),
              passphrase.trim(),
            );

      final uploadResponse = await http.put(
        Uri.parse(uploadUrl),
        headers: <String, String>{'Content-Type': 'application/octet-stream'},
        body: bytes,
      );

      if (uploadResponse.statusCode < 200 || uploadResponse.statusCode >= 300) {
        throw StateError(
          'Yandex upload failed: ${uploadResponse.statusCode} '
          '${uploadResponse.body}',
        );
      }

      return SyncPushResult(
        acceptedIds: items.map((item) => item.id).toList(growable: false),
      );
    } catch (error) {
      return SyncPushResult(
        failed: <String, String>{
          for (final item in items) item.id: error.toString(),
        },
      );
    }
  }

  @override
  Future<SyncPullResult> pull({String? cursor}) async {
    if (!_isSignedIn()) {
      return const SyncPullResult();
    }

    final token = _token!;
    try {
      // 1. Ask Yandex for a download URL.
      final encodedPath = Uri.encodeQueryComponent(remotePath);
      final downloadInfoResponse = await http.get(
        Uri.parse(
          'https://cloud-api.yandex.net/v1/disk/resources/download'
          '?path=$encodedPath',
        ),
        headers: <String, String>{'Authorization': 'OAuth $token'},
      );

      if (downloadInfoResponse.statusCode == 404) {
        return const SyncPullResult();
      }
      if (downloadInfoResponse.statusCode < 200 ||
          downloadInfoResponse.statusCode >= 300) {
        throw StateError(
          'Yandex download URL failed: ${downloadInfoResponse.statusCode} '
          '${downloadInfoResponse.body}',
        );
      }

      final downloadInfo =
          jsonDecode(downloadInfoResponse.body) as Map<String, dynamic>;
      final downloadUrl = downloadInfo['href'] as String?;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        return const SyncPullResult();
      }

      // 2. Download (and optionally decrypt) JSON backup.
      final fileResponse = await http.get(Uri.parse(downloadUrl));
      if (fileResponse.statusCode < 200 || fileResponse.statusCode >= 300) {
        throw StateError(
          'Yandex download failed: ${fileResponse.statusCode} '
          '${fileResponse.body}',
        );
      }

      final rawBytes = fileResponse.bodyBytes;
      final passphrase = passphraseProvider?.call();
      final jsonBytes =
          passphrase != null &&
              passphrase.trim().isNotEmpty &&
              YandexCrypto.isEncrypted(rawBytes)
          ? YandexCrypto.decrypt(rawBytes, passphrase.trim())
          : rawBytes;
      final data = Map<String, dynamic>.from(
        jsonDecode(utf8.decode(jsonBytes)) as Map,
      );

      return SyncPullResult(
        rows: _backupToRows(data),
        nextCursor: (data['exportedAt'] as String?) ?? cursor,
      );
    } catch (_) {
      return const SyncPullResult();
    }
  }

  @override
  void dispose() {}

  List<Map<String, Object?>> _backupToRows(Map<String, dynamic> data) {
    final rows = <Map<String, Object?>>[];

    void addRows(String table, List<dynamic>? list) {
      if (list == null) return;
      for (final raw in list) {
        final map = Map<String, Object?>.from(raw as Map);
        map['table'] = table;
        rows.add(map);
      }
    }

    addRows('accounts', data['accounts'] as List<dynamic>?);
    addRows('categories', data['categories'] as List<dynamic>?);
    addRows('members', data['members'] as List<dynamic>?);
    addRows('transactions', data['transactions'] as List<dynamic>?);
    addRows('budgets', data['budgets'] as List<dynamic>?);
    addRows('recurring_payments', data['recurringPayments'] as List<dynamic>?);
    addRows('plan_items', data['planItems'] as List<dynamic>?);
    addRows('loans', data['loans'] as List<dynamic>?);
    addRows('loan_payments', data['loanPayments'] as List<dynamic>?);
    addRows('debts', data['debts'] as List<dynamic>?);
    addRows('goals', data['goals'] as List<dynamic>?);

    return rows;
  }
}
