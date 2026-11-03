import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Error returned by the MeAxis sync server.
class MeAxisApiException implements Exception {
  MeAxisApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  bool get isUnauthorized => statusCode == 401;

  bool get isOffline =>
      statusCode == null &&
      (message.contains('SocketException') ||
          message.contains('Failed host lookup') ||
          message.contains('Connection refused') ||
          message.contains('timed out') ||
          message.contains('TimeoutException'));

  @override
  String toString() => message;
}

class MeAxisUser {
  const MeAxisUser({required this.id, required this.email, this.name = ''});

  final String id;
  final String email;
  final String name;

  String get displayName => name.trim().isEmpty ? email : name.trim();

  factory MeAxisUser.fromJson(Map<String, dynamic> json) => MeAxisUser(
    id: (json['id'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
  );
}

class MeAxisSpace {
  const MeAxisSpace({
    required this.id,
    required this.name,
    this.inviteCode = '',
    this.members = 1,
    this.ownerId = '',
  });

  final String id;
  final String name;
  final String inviteCode;
  final int members;
  final String ownerId;

  factory MeAxisSpace.fromJson(Map<String, dynamic> json) => MeAxisSpace(
    id: (json['id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    inviteCode: (json['invite_code'] ?? '').toString(),
    members: (json['members'] as num?)?.toInt() ?? 1,
    ownerId: (json['owner_id'] ?? '').toString(),
  );
}

class MeAxisSession {
  const MeAxisSession({
    required this.token,
    required this.user,
    this.expiresAt,
  });

  final String token;
  final MeAxisUser user;
  final DateTime? expiresAt;

  factory MeAxisSession.fromJson(Map<String, dynamic> json) {
    final expires = (json['expires_at'] as num?)?.toInt();
    return MeAxisSession(
      token: (json['token'] ?? '').toString(),
      user: MeAxisUser.fromJson(
        Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
      ),
      expiresAt: expires == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(expires),
    );
  }
}

/// Result of a push call: how many rows the server accepted plus the
/// server-side versions of rows that lost the last-write-wins comparison.
class MeAxisPushResponse {
  const MeAxisPushResponse({
    this.applied = 0,
    this.seq = 0,
    this.conflicts = const <Map<String, Object?>>[],
  });

  final int applied;
  final int seq;
  final List<Map<String, Object?>> conflicts;
}

class MeAxisPullResponse {
  const MeAxisPullResponse({
    this.rows = const <Map<String, Object?>>[],
    this.next = 0,
    this.latest = 0,
    this.more = false,
    this.reset = false,
  });

  final List<Map<String, Object?>> rows;
  final int next;
  final int latest;
  final bool more;
  final bool reset;
}

/// Thin HTTP client for the self-hosted MeAxis sync server.
class MeAxisApi {
  MeAxisApi({required String baseUrl, http.Client? client})
    : _baseUrl = _normalize(baseUrl),
      _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 25);

  String get baseUrl => _baseUrl;

  static String _normalize(String value) {
    var url = value.trim();
    if (url.isEmpty) return url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  Map<String, String> _headers(String? token) => <String, String>{
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    String? token,
    Object? body,
    Map<String, String>? query,
  }) async {
    final request = http.Request(method, _uri(path, query));
    request.headers.addAll(_headers(token));
    if (body != null) {
      request.body = jsonEncode(body);
    }
    http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw MeAxisApiException('Сервер не отвечает (таймаут)');
    } catch (error) {
      throw MeAxisApiException('Нет связи с сервером: $error');
    }
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    Map<String, dynamic> decoded = const <String, dynamic>{};
    if (text.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(text);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {
        // Non-JSON body: keep the raw text for the error message.
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    final message =
        (decoded['error'] as String?)?.trim().isNotEmpty == true
        ? decoded['error'] as String
        : text.trim().isEmpty
        ? 'HTTP ${response.statusCode}'
        : text.trim();
    throw MeAxisApiException(
      message,
      statusCode: response.statusCode,
      code: decoded['code'] as String?,
    );
  }

  Future<Map<String, dynamic>> health() => _send('GET', '/api/health');

  Future<MeAxisSession> signUp({
    required String email,
    required String password,
    String? name,
  }) async {
    final json = await _send(
      'POST',
      '/api/auth/signup',
      body: <String, Object?>{
        'email': email.trim(),
        'password': password,
        'name': name?.trim() ?? '',
      },
    );
    return MeAxisSession.fromJson(json);
  }

  Future<MeAxisSession> signIn({
    required String email,
    required String password,
  }) async {
    final json = await _send(
      'POST',
      '/api/auth/signin',
      body: <String, Object?>{'email': email.trim(), 'password': password},
    );
    return MeAxisSession.fromJson(json);
  }

  Future<void> signOut(String token) async {
    await _send('POST', '/api/auth/signout', token: token);
  }

  Future<({MeAxisUser user, List<MeAxisSpace> spaces})> me(String token) async {
    final json = await _send('GET', '/api/auth/me', token: token);
    final spaces = <MeAxisSpace>[];
    final rawSpaces = json['spaces'];
    if (rawSpaces is List) {
      for (final item in rawSpaces) {
        if (item is Map) {
          spaces.add(MeAxisSpace.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return (
      user: MeAxisUser.fromJson(
        Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
      ),
      spaces: spaces,
    );
  }

  Future<List<MeAxisSpace>> spaces(String token) async {
    final json = await _send('GET', '/api/spaces', token: token);
    final result = <MeAxisSpace>[];
    final raw = json['spaces'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          result.add(MeAxisSpace.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return result;
  }

  Future<MeAxisSpace> createSpace(String token, String name) async {
    final json = await _send(
      'POST',
      '/api/spaces',
      token: token,
      body: <String, Object?>{'name': name.trim()},
    );
    return MeAxisSpace.fromJson(
      Map<String, dynamic>.from((json['space'] as Map?) ?? const {}),
    );
  }

  Future<MeAxisSpace> joinSpace(String token, String inviteCode) async {
    final json = await _send(
      'POST',
      '/api/spaces/join',
      token: token,
      body: <String, Object?>{'invite_code': inviteCode.trim().toUpperCase()},
    );
    return MeAxisSpace.fromJson(
      Map<String, dynamic>.from((json['space'] as Map?) ?? const {}),
    );
  }

  Future<void> leaveSpace(String token, String spaceId) async {
    await _send('DELETE', '/api/spaces/$spaceId', token: token);
  }

  Future<Map<String, dynamic>> spaceStats(String token, String spaceId) =>
      _send('GET', '/api/spaces/$spaceId/stats', token: token);

  Future<MeAxisPushResponse> push({
    required String token,
    required String spaceId,
    required List<Map<String, Object?>> rows,
  }) async {
    final json = await _send(
      'POST',
      '/api/sync/push',
      token: token,
      body: <String, Object?>{'space_id': spaceId, 'rows': rows},
    );
    final conflicts = <Map<String, Object?>>[];
    final rawConflicts = json['conflicts'];
    if (rawConflicts is List) {
      for (final item in rawConflicts) {
        if (item is Map) {
          conflicts.add(Map<String, Object?>.from(item));
        }
      }
    }
    return MeAxisPushResponse(
      applied: (json['applied'] as num?)?.toInt() ?? 0,
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      conflicts: conflicts,
    );
  }

  Future<MeAxisPullResponse> pull({
    required String token,
    required String spaceId,
    required int since,
    int limit = 500,
  }) async {
    final json = await _send(
      'GET',
      '/api/sync/pull',
      token: token,
      query: <String, String>{
        'space_id': spaceId,
        'since': '$since',
        'limit': '$limit',
      },
    );
    final rows = <Map<String, Object?>>[];
    final rawRows = json['rows'];
    if (rawRows is List) {
      for (final item in rawRows) {
        if (item is Map) {
          rows.add(Map<String, Object?>.from(item));
        }
      }
    }
    return MeAxisPullResponse(
      rows: rows,
      next: (json['next'] as num?)?.toInt() ?? since,
      latest: (json['latest'] as num?)?.toInt() ?? since,
      more: json['more'] == true,
      reset: json['reset'] == true,
    );
  }

  void dispose() => _client.close();
}
