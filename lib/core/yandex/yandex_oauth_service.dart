import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class YandexOAuthTokens {
  const YandexOAuthTokens({
    required this.accessToken,
    required this.tokenType,
    this.refreshToken,
    this.expiresAt,
    this.scope,
  });

  final String accessToken;
  final String tokenType;
  final String? refreshToken;
  final DateTime? expiresAt;
  final String? scope;

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  Map<String, Object?> toJson() => <String, Object?>{
        'access_token': accessToken,
        'token_type': tokenType,
        'refresh_token': refreshToken,
        'expires_at': expiresAt?.toIso8601String(),
        'scope': scope,
      };

  static YandexOAuthTokens fromJson(Map<String, dynamic> json) {
    final expires = json['expires_at'] as String?;
    return YandexOAuthTokens(
      accessToken: json['access_token'] as String,
      tokenType: (json['token_type'] as String?) ?? 'bearer',
      refreshToken: json['refresh_token'] as String?,
      expiresAt: expires == null ? null : DateTime.tryParse(expires),
      scope: json['scope'] as String?,
    );
  }
}

class YandexProfile {
  const YandexProfile({
    required this.id,
    this.login,
    this.displayName,
    this.email,
    this.avatarId,
  });

  final String id;
  final String? login;
  final String? displayName;
  final String? email;
  final String? avatarId;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'login': login,
        'display_name': displayName,
        'email': email,
        'avatar_id': avatarId,
      };

  static YandexProfile fromJson(Map<String, dynamic> json) => YandexProfile(
        id: (json['id'] ?? json['uid'] ?? '').toString(),
        login: json['login'] as String?,
        displayName: json['display_name'] as String? ?? json['real_name'] as String?,
        email: json['default_email'] as String? ?? json['email'] as String?,
        avatarId: json['avatar_id'] as String? ?? json['default_avatar_id'] as String?,
      );
}

class YandexOAuthService {
  YandexOAuthService._(this._prefs);

  static const _clientIdKey = 'yandex_client_id';
  static const _redirectUriKey = 'yandex_redirect_uri';
  static const _scopeKey = 'yandex_scope';
  static const _tokensKey = 'yandex_tokens';
  static const _profileKey = 'yandex_profile';

  final SharedPreferences _prefs;

  static Future<YandexOAuthService> load() async {
    return YandexOAuthService._(await SharedPreferences.getInstance());
  }

  String? get clientId => _prefs.getString(_clientIdKey);
  String? get redirectUri => _prefs.getString(_redirectUriKey);
  String get scope => _prefs.getString(_scopeKey) ?? 'login:info login:email';

  set clientId(String? value) {
    if (value == null || value.trim().isEmpty) {
      _prefs.remove(_clientIdKey);
    } else {
      _prefs.setString(_clientIdKey, value.trim());
    }
  }

  set redirectUri(String? value) {
    if (value == null || value.trim().isEmpty) {
      _prefs.remove(_redirectUriKey);
    } else {
      _prefs.setString(_redirectUriKey, value.trim());
    }
  }

  YandexOAuthTokens? get tokens {
    final raw = _prefs.getString(_tokensKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return YandexOAuthTokens.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  YandexProfile? get profile {
    final raw = _prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return YandexProfile.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  bool get isSignedIn => tokens != null && !(tokens!.isExpired);

  String? get authorizationHeader =>
      tokens == null ? null : 'OAuth ${tokens!.accessToken}';

  String createCodeVerifier() {
    final random = Random.secure();
    final bytes = List<int>.generate(64, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String createCodeChallenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  Uri buildAuthorizeUri({
    required String clientId,
    required String redirectUri,
    required String codeChallenge,
    String state = '',
    String scope = 'login:info login:email',
  }) {
    return Uri.https('oauth.yandex.ru', '/authorize', <String, String>{
      'response_type': 'code',
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'scope': scope,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      if (state.isNotEmpty) 'state': state,
    });
  }

  Future<YandexOAuthTokens> exchangeCode({
    required String code,
    required String codeVerifier,
    String? clientSecret,
  }) async {
    if (clientId == null || redirectUri == null) {
      throw StateError('Yandex app is not configured');
    }
    final body = <String, String>{
      'grant_type': 'authorization_code',
      'code': code,
      'client_id': clientId!,
      'redirect_uri': redirectUri!,
      'code_verifier': codeVerifier,
    };
    if (clientSecret != null && clientSecret.trim().isNotEmpty) {
      body['client_secret'] = clientSecret.trim();
    }

    final response = await http.post(
      Uri.https('oauth.yandex.ru', '/token'),
      headers: <String, String>{
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Yandex token exchange failed: ${response.statusCode} ${response.body}',
      );
    }

    final json = Map<String, dynamic>.from(
      jsonDecode(response.body) as Map,
    );
    final expiresIn = (json['expires_in'] as num?)?.toInt();
    final token = YandexOAuthTokens(
      accessToken: json['access_token'] as String,
      tokenType: (json['token_type'] as String?) ?? 'bearer',
      refreshToken: json['refresh_token'] as String?,
      expiresAt: expiresIn == null
          ? null
          : DateTime.now().add(Duration(seconds: expiresIn)),
      scope: json['scope'] as String?,
    );
    await _saveTokens(token);
    return token;
  }

  Future<YandexOAuthTokens?> refresh() async {
    final current = tokens;
    if (current?.refreshToken == null || clientId == null) return null;

    final response = await http.post(
      Uri.https('oauth.yandex.ru', '/token'),
      headers: <String, String>{
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: <String, String>{
        'grant_type': 'refresh_token',
        'refresh_token': current!.refreshToken!,
        'client_id': clientId!,
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final json = Map<String, dynamic>.from(
      jsonDecode(response.body) as Map,
    );
    final expiresIn = (json['expires_in'] as num?)?.toInt();
    final token = YandexOAuthTokens(
      accessToken: json['access_token'] as String,
      tokenType: (json['token_type'] as String?) ?? current.tokenType,
      refreshToken: (json['refresh_token'] as String?) ?? current.refreshToken,
      expiresAt: expiresIn == null
          ? current.expiresAt
          : DateTime.now().add(Duration(seconds: expiresIn)),
      scope: (json['scope'] as String?) ?? current.scope,
    );
    await _saveTokens(token);
    return token;
  }

  Future<YandexProfile> fetchProfile({String? clientSecret}) async {
    final token = tokens;
    if (token == null) {
      throw StateError('Yandex account is not connected');
    }
    var workingToken = token;
    if (workingToken.isExpired) {
      workingToken = await refresh() ?? workingToken;
    }

    final response = await http.get(
      Uri.https('login.yandex.ru', '/info', <String, String>{
        'oauth_token': workingToken.accessToken,
      }),
      headers: <String, String>{
        'Authorization': 'OAuth ${workingToken.accessToken}',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Yandex profile fetch failed: ${response.statusCode} ${response.body}',
      );
    }

    final profile = YandexProfile.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
    await _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    return profile;
  }

  Future<void> handleCallbackUri(Uri uri, String codeVerifier) async {
    final code = uri.queryParameters['code'];
    final error = uri.queryParameters['error'];
    if (error != null && error.isNotEmpty) {
      throw StateError('Yandex OAuth error: $error');
    }
    if (code == null || code.isEmpty) {
      throw StateError('Yandex OAuth code is missing');
    }
    await exchangeCode(code: code, codeVerifier: codeVerifier);
    await fetchProfile();
  }

  Future<void> launchAuthorize(String codeChallenge, {String state = ''}) async {
    if (clientId == null || redirectUri == null) {
      throw StateError('Yandex app is not configured');
    }
    final uri = buildAuthorizeUri(
      clientId: clientId!,
      redirectUri: redirectUri!,
      codeChallenge: codeChallenge,
      state: state,
      scope: scope,
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      throw StateError('Could not launch Yandex OAuth URL');
    }
  }

  Future<void> signOut() async {
    await _prefs.remove(_tokensKey);
    await _prefs.remove(_profileKey);
  }

  Future<void> _saveTokens(YandexOAuthTokens token) async {
    await _prefs.setString(_tokensKey, jsonEncode(token.toJson()));
  }

  String statusMessage() {
    if (clientId == null || redirectUri == null) {
      return 'Вход не настроен: задайте client_id и redirect_uri';
    }
    if (!isSignedIn) {
      return 'Яндекс не подключён';
    }
    final p = profile;
    return p == null
        ? 'Яндекс подключён'
        : 'Яндекс: ${p.displayName ?? p.login ?? p.email ?? p.id}';
  }
}