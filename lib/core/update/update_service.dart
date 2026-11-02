import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  readyToInstall,
  permissionRequired,
  error,
}

class UpdateInfo {
  const UpdateInfo({
    required this.latestVersionCode,
    required this.latestVersionName,
    required this.apkUrl,
    required this.sha256,
    required this.changelog,
    required this.forceUpdate,
    required this.updateAvailable,
    required this.minSupportedVersionCode,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) => UpdateInfo(
    latestVersionCode: (json['latest_version_code'] as num?)?.toInt() ?? 0,
    latestVersionName: json['latest_version_name']?.toString() ?? '',
    apkUrl: json['apk_url']?.toString() ?? '',
    sha256: json['sha256']?.toString() ?? '',
    changelog: json['changelog']?.toString() ?? '',
    forceUpdate: json['force_update'] == true,
    updateAvailable: json['update_available'] == true,
    minSupportedVersionCode:
        (json['min_supported_version_code'] as num?)?.toInt() ?? 0,
  );

  final int latestVersionCode;
  final String latestVersionName;
  final String apkUrl;
  final String sha256;
  final String changelog;
  final bool forceUpdate;
  final bool updateAvailable;
  final int minSupportedVersionCode;
}

class UpdateService extends ChangeNotifier {
  UpdateService._();

  static final UpdateService instance = UpdateService._();

  static const primaryServerId = 'primary';
  static const secondaryServerId = 'secondary';
  static const _primaryMetadataUrl =
      'https://kzvk.212-19-134-251.sslip.io:8443/api/updates/check';
  static const _secondaryMetadataUrl = 'http://127.0.0.1:8080/update.json';
  static const _selectedServerPref = 'update.selected_server';
  String _selectedServerId = primaryServerId;
  static const _cacheBodyKey = 'update_check_cache_body';
  static const _cacheTimeKey = 'update_check_cache_time';
  static const _cacheTtl = Duration(minutes: 15);
  static const _downloadedPathKey = 'update_downloaded_path';
  static const _downloadedVersionKey = 'update_downloaded_version';

  int? _currentVersionCode;
  UpdateStatus _status = UpdateStatus.idle;
  UpdateInfo? _info;
  String? _error;
  double _downloadProgress = 0;
  String? _downloadedPath;
  DateTime? _lastCheckedAt;

  UpdateStatus get status => _status;
  UpdateInfo? get info => _info;
  String? get error => _error;
  double get downloadProgress => _downloadProgress;
  String? get downloadedPath => _downloadedPath;
  int? get currentVersionCode => _currentVersionCode;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  String get selectedUpdateServerId => _selectedServerId;
  String get updateServerLabel =>
      _selectedServerId == secondaryServerId ? 'TEST (TECNO)' : 'PRIMARY (VPS)';

  Future<void> setUpdateServer(String serverId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedServerPref, serverId);
    _selectedServerId = serverId;
    for (final key in const [
      'update_check_cache_body',
      'update_check_cache_time',
    ]) {
      await prefs.remove(key);
    }
    _status = UpdateStatus.idle;
    _info = null;
    _error = null;
    _lastCheckedAt = null;
    notifyListeners();
  }

  bool get hasUpdate =>
      _info != null && (_info!.updateAvailable || _info!.forceUpdate);
  bool get isForceUpdate =>
      _info != null &&
      (_info!.forceUpdate ||
          _currentVersionCode! < _info!.minSupportedVersionCode);

  Future<void> init() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _currentVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;
    } catch (_) {
      _currentVersionCode = 0;
    }
    final prefs = await SharedPreferences.getInstance();
    _selectedServerId =
        prefs.getString(_selectedServerPref) ?? primaryServerId;
  }

  Future<void> check({bool force = false}) async {
    if (_status == UpdateStatus.checking ||
        _status == UpdateStatus.downloading) {
      return;
    }
    await init();
    final now = DateTime.now();
    if (!force &&
        _lastCheckedAt != null &&
        now.difference(_lastCheckedAt!) < _cacheTtl) {
      _status = hasUpdate ? UpdateStatus.available : UpdateStatus.upToDate;
      notifyListeners();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!force) {
      final cachedBody = prefs.getString(_cacheBodyKey);
      final cachedTime = prefs.getInt(_cacheTimeKey);
      if (cachedBody != null && cachedTime != null) {
        final cachedAt = DateTime.fromMillisecondsSinceEpoch(cachedTime);
        if (now.difference(cachedAt) < _cacheTtl) {
          await _applyBody(cachedBody, _currentVersionCode ?? 0);
          _lastCheckedAt = cachedAt;
          notifyListeners();
          return;
        }
      }
    }

    _status = UpdateStatus.checking;
    _error = null;
    notifyListeners();
    try {
      final prefsForServer = await SharedPreferences.getInstance();
      final server =
          prefsForServer.getString(_selectedServerPref) ??
              _selectedServerId;
      _selectedServerId = server;
      final uri = server == secondaryServerId
          ? Uri.parse(_secondaryMetadataUrl)
          : Uri.parse(
              '$_primaryMetadataUrl?app_id=${Uri.encodeComponent(await _appId())}'
              '&version_code=${_currentVersionCode ?? 0}',
            );
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final body = response.body;
      await prefs.setString(_cacheBodyKey, body);
      await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
      _lastCheckedAt = DateTime.now();
      await _applyBody(body, _currentVersionCode ?? 0);
    } catch (e) {
      _status = UpdateStatus.error;
      _error = 'Не удалось проверить обновления';
      notifyListeners();
    }
  }

  Future<String> _appId() async {
    final info = await PackageInfo.fromPlatform();
    return info.packageName;
  }

  Future<void> _applyBody(String body, int currentCode) async {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      _info = UpdateInfo.fromJson(data);
      final latest = _info!.latestVersionCode;
      final minSupported = _info!.minSupportedVersionCode;
      final serverForce = _info!.forceUpdate || _info!.updateAvailable && false;
      final force = serverForce || currentCode < minSupported;
      _info = UpdateInfo(
        latestVersionCode: _info!.latestVersionCode,
        latestVersionName: _info!.latestVersionName,
        apkUrl: _info!.apkUrl,
        sha256: _info!.sha256,
        changelog: _info!.changelog,
        forceUpdate: force,
        updateAvailable: (latest > currentCode) || force,
        minSupportedVersionCode: minSupported,
      );
      _status = (_info!.updateAvailable)
          ? UpdateStatus.available
          : UpdateStatus.upToDate;
      await _restoreDownloaded();
    } catch (e) {
      _status = UpdateStatus.error;
      _error = 'Не удалось обработать ответ сервера';
    }
    notifyListeners();
  }

  Future<void> _restoreDownloaded() async {
    final info = _info;
    if (info == null || info.apkUrl.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString(_downloadedPathKey);
      final version = prefs.getInt(_downloadedVersionKey);
      if (path == null || version != info.latestVersionCode) return;
      final file = File(path);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      final digest = sha256.convert(bytes).toString();
      if (digest.toLowerCase() != info.sha256.toLowerCase()) return;
      _downloadedPath = path;
      _status = UpdateStatus.readyToInstall;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> downloadAndInstall() async {
    final info = _info;
    if (info == null || info.apkUrl.isEmpty) return;
    if (_status == UpdateStatus.downloading ||
        _status == UpdateStatus.verifying) {
      return;
    }
    if (_downloadedPath != null) {
      final cachedFile = File(_downloadedPath!);
      if (await cachedFile.exists()) {
        try {
          final bytes = await cachedFile.readAsBytes();
          final digest = sha256.convert(bytes).toString();
          if (digest.toLowerCase() == info.sha256.toLowerCase()) {
            _status = UpdateStatus.readyToInstall;
            notifyListeners();
            final result = await _install(cachedFile.path);
            if (result == 'permission') {
              _status = UpdateStatus.permissionRequired;
            } else if (result == 'ok')
              _status = UpdateStatus.readyToInstall;
            else {
              _status = UpdateStatus.error;
              _error = 'Не удалось установить обновление';
            }
            notifyListeners();
            return;
          }
        } catch (_) {}
      }
    }
    _status = UpdateStatus.downloading;
    _downloadProgress = 0;
    _error = null;
    notifyListeners();
    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(info.apkUrl));
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final total = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final updatesDir = Directory('${dir.path}/updates');
      if (!await updatesDir.exists()) await updatesDir.create(recursive: true);
      final file = File(
        '${updatesDir.path}/meaxis-${info.latestVersionCode}.apk',
      );
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _downloadProgress = received / total;
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      client.close();

      _status = UpdateStatus.verifying;
      _downloadProgress = 1;
      notifyListeners();
      final bytes = await file.readAsBytes();
      final digest = sha256.convert(bytes).toString();
      if (digest.toLowerCase() != info.sha256.toLowerCase()) {
        await file.delete();
        _downloadedPath = null;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_downloadedPathKey);
          await prefs.remove(_downloadedVersionKey);
        } catch (_) {}
        _status = UpdateStatus.error;
        _error = 'Контрольная сумма не совпала, файл удалён';
        notifyListeners();
        return;
      }
      _downloadedPath = file.path;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_downloadedPathKey, file.path);
        await prefs.setInt(_downloadedVersionKey, info.latestVersionCode);
      } catch (_) {}
      final result = await _install(file.path);
      if (result == 'permission') {
        _status = UpdateStatus.permissionRequired;
      } else if (result == 'ok') {
        _status = UpdateStatus.readyToInstall;
      } else {
        _status = UpdateStatus.error;
        _error = 'Не удалось запустить установку';
      }
      notifyListeners();
    } catch (e) {
      _status = UpdateStatus.error;
      _error = 'Не удалось скачать обновление';
      notifyListeners();
    }
  }

  Future<String> _install(String path) async {
    const channel = MethodChannel('meaxis/update');
    try {
      final result = await channel.invokeMethod<String>('installApk', {
        'path': path,
      });
      return result ?? 'error';
    } catch (e) {
      return 'error';
    }
  }

  Future<void> openInstallPermissionSettings() async {
    _status = UpdateStatus.checking;
    notifyListeners();
    await _install(_downloadedPath ?? '');
  }
}
