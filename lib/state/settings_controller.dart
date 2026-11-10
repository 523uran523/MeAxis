import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../core/app_mode.dart';
import '../core/calculators/money_scope.dart';
import '../data/models/category_rule.dart';
import '../l10n/app_localizations.dart';

enum AppInterfaceMode { simple, standard, advanced }

extension AppInterfaceModeLabel on AppInterfaceMode {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppInterfaceMode.simple => l10n.amInterfaceSimple,
      AppInterfaceMode.standard => l10n.amInterfaceStandard,
      AppInterfaceMode.advanced => l10n.amInterfaceAdvanced,
    };
  }
}

enum AppThemeMode { system, light, dark }

extension AppThemeModeLabel on AppThemeMode {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppThemeMode.system => l10n.amThemeSystem,
      AppThemeMode.light => l10n.amThemeLight,
      AppThemeMode.dark => l10n.amThemeDark,
    };
  }
}

extension AppThemeModeShortLabel on AppThemeMode {
  String shortLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppThemeMode.system => l10n.amThemeSystem,
      AppThemeMode.light => l10n.amThemeLight,
      AppThemeMode.dark => l10n.amThemeDark,
    };
  }
}

class SettingsController extends ChangeNotifier {
  SettingsController._(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _onboardingKey = 'onboarding_done';
  static const _lockEnabledKey = 'app_lock_enabled';
  static const _lockPinKey = 'app_lock_pin_hash';
  static const _biometricEnabledKey = 'biometric_enabled';
  static const _reminderEnabledKey = 'reminder_enabled';
  static const _reminderHourKey = 'reminder_hour';
  static const _reminderMinuteKey = 'reminder_minute';
  static const _currencyKey = 'default_currency';
  static const _categoryRulesKey = 'category_rules';
  static const _familyPassphraseKey = 'family_passphrase';
  static const _lastAutoBackupKey = 'last_auto_backup_ms';
  static const _lastBackupAtKey = 'last_backup_at_ms';
  static const _lastImportAtKey = 'last_import_at_ms';
  static const _lastSuccessfulBackupAtKey = 'last_successful_backup_at_ms';
  static const _lastSuccessfulImportAtKey = 'last_successful_import_at_ms';
  static const _exchangeRatesKey = 'exchange_rates';
  static const _interfaceModeKey = 'interface_mode';
  static const _autoSyncRatesKey = 'auto_sync_exchange_rates';
  static const _dndEnabledKey = 'dnd_enabled';
  static const _autoBackupEnabledKey = 'auto_backup_enabled';
  static const _autoBackupHourKey = 'auto_backup_hour';
  static const _pendingQuickAddKey = 'pending_quick_add';
  static const _pendingQuickAddTextKey = 'pending_quick_add_text';
  static const _syncServerUrlKey = 'sync_server_url';
  static const _syncTokenKey = 'sync_token';
  static const _syncUserIdKey = 'sync_user_id';
  static const _syncEmailKey = 'sync_email';
  static const _syncNameKey = 'sync_name';
  static const _syncSpaceIdKey = 'sync_space_id';
  static const _syncDeviceIdKey = 'sync_device_id';
  static const _activeMemberKey = 'active_member_id';
  static const _appModeKey = 'app_mode';
  static const _moneyScopeKey = 'money_scope';
  static const _templatesAppliedKey = 'templates_applied';

  /// Default self-hosted server reachable from the home Wi-Fi network.
  static const defaultSyncServerUrl = 'http://192.168.1.112:8080';

  static Future<SettingsController> load() async {
    tzdata.initializeTimeZones();
    return SettingsController._(await SharedPreferences.getInstance());
  }

  AppThemeMode get themeMode {
    final raw = _prefs.getString(_themeKey);
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => AppThemeMode.system,
    );
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  static const _localeKey = 'app_locale';
  Locale? get preferredLocale {
    final raw = _prefs.getString(_localeKey);
    if (raw == null || raw.isEmpty) return null;
    return Locale(raw);
  }

  Future<void> setPreferredLocale(Locale? locale) async {
    if (locale == null) {
      await _prefs.remove(_localeKey);
    } else {
      await _prefs.setString(_localeKey, locale.languageCode);
    }
    notifyListeners();
  }

  bool get onboardingDone => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> resetOnboarding() async {
    await _prefs.setBool(_onboardingKey, false);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_onboardingKey, true);
    notifyListeners();
  }

  AppInterfaceMode get interfaceMode {
    final raw = _prefs.getString(_interfaceModeKey);
    return AppInterfaceMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => AppInterfaceMode.standard,
    );
  }

  Future<void> setInterfaceMode(AppInterfaceMode mode) async {
    await _prefs.setString(_interfaceModeKey, mode.name);
    notifyListeners();
  }

  // --- Кто я и как веду дела ------------------------------------------------

  /// Участник, от имени которого работает это устройство.
  ///
  /// Хранится локально и не синхронизируется: у каждого телефона свой «я».
  /// `null` — приложение ведёт себя как соло-режим.
  String? get activeMemberId {
    final raw = _prefs.getString(_activeMemberKey);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> setActiveMember(String? id) async {
    if (id == null || id.isEmpty) {
      await _prefs.remove(_activeMemberKey);
    } else {
      await _prefs.setString(_activeMemberKey, id);
    }
    notifyListeners();
  }

  AppMode get appMode => appModeFromDb(_prefs.getString(_appModeKey));

  Future<void> setAppMode(AppMode mode) async {
    await _prefs.setString(_appModeKey, mode.name);
    notifyListeners();
  }

  /// Выбранный фильтр денег: всё / общее / личное.
  MoneyScope get moneyScope =>
      MoneyScope.values.firstWhere(
        (scope) => scope.name == _prefs.getString(_moneyScopeKey),
        orElse: () => MoneyScope.all,
      );

  Future<void> setMoneyScope(MoneyScope scope) async {
    await _prefs.setString(_moneyScopeKey, scope.name);
    notifyListeners();
  }

  bool get dndEnabled => _prefs.getBool(_dndEnabledKey) ?? false;

  Future<void> setDndEnabled(bool value) async {
    await _prefs.setBool(_dndEnabledKey, value);
    notifyListeners();
  }

  bool get pendingQuickAdd => _prefs.getBool(_pendingQuickAddKey) ?? false;

  String? get pendingQuickAddText => _prefs.getString(_pendingQuickAddTextKey);

  Future<void> setPendingQuickAddText(String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs.remove(_pendingQuickAddTextKey);
    } else {
      await _prefs.setString(_pendingQuickAddTextKey, value);
    }
    notifyListeners();
  }

  Future<void> requestQuickAdd({String? text}) async {
    await _prefs.setBool(_pendingQuickAddKey, true);
    await setPendingQuickAddText(text);
    notifyListeners();
  }

  Future<void> clearPendingQuickAdd() async {
    await _prefs.remove(_pendingQuickAddKey);
    await _prefs.remove(_pendingQuickAddTextKey);
    notifyListeners();
  }

  bool get autoBackupEnabled => _prefs.getBool(_autoBackupEnabledKey) ?? true;

  int get autoBackupHour => _prefs.getInt(_autoBackupHourKey) ?? 2;

  Future<void> setAutoBackupEnabled(bool value) async {
    await _prefs.setBool(_autoBackupEnabledKey, value);
    notifyListeners();
  }

  Future<void> setAutoBackupHour(int hour) async {
    await _prefs.setInt(_autoBackupHourKey, hour.clamp(0, 23));
    notifyListeners();
  }

  bool get reminderEnabled => _prefs.getBool(_reminderEnabledKey) ?? false;

  int get reminderHour => _prefs.getInt(_reminderHourKey) ?? 9;

  int get reminderMinute => _prefs.getInt(_reminderMinuteKey) ?? 0;

  Future<void> setReminder(bool enabled, {int? hour, int? minute}) async {
    await _prefs.setBool(_reminderEnabledKey, enabled);
    if (hour != null) await _prefs.setInt(_reminderHourKey, hour);
    if (minute != null) await _prefs.setInt(_reminderMinuteKey, minute);
    notifyListeners();
  }

  String get defaultCurrency => _prefs.getString(_currencyKey) ?? 'RUB';

  Future<void> setDefaultCurrency(String currency) async {
    await _prefs.setString(_currencyKey, currency);
    notifyListeners();
  }

  static const _reserveAnnualKey = 'reserve_annual_minor';

  int get reserveAnnualMinor => _prefs.getInt(_reserveAnnualKey) ?? 0;

  Future<void> setReserveAnnual(int amount) async {
    if (amount <= 0) {
      await _prefs.remove(_reserveAnnualKey);
    } else {
      await _prefs.setInt(_reserveAnnualKey, amount);
    }
    notifyListeners();
  }

  List<CategoryRule> get categoryRules =>
      CategoryRule.decodeList(_prefs.getString(_categoryRulesKey));  Future<void> addCategoryRule(String keyword, String categoryId) async {
    final rules = categoryRules.toList();
    rules.add(CategoryRule(keyword: keyword.trim(), categoryId: categoryId));
    await _prefs.setString(_categoryRulesKey, CategoryRule.encodeList(rules));
    notifyListeners();
  }

  Future<void> removeCategoryRuleAt(int index) async {
    final rules = categoryRules.toList();
    if (index < 0 || index >= rules.length) return;
    rules.removeAt(index);
    await _prefs.setString(_categoryRulesKey, CategoryRule.encodeList(rules));
    notifyListeners();
  }

  String? get familyPassphrase => _prefs.getString(_familyPassphraseKey);

  Future<void> setFamilyPassphrase(String? value) async {
    if (value == null || value.trim().isEmpty) {
      await _prefs.remove(_familyPassphraseKey);
    } else {
      await _prefs.setString(_familyPassphraseKey, value.trim());
    }
    notifyListeners();
  }

  bool get lockEnabled => _prefs.getBool(_lockEnabledKey) ?? false;

  String? get _pinHash => _prefs.getString(_lockPinKey);

  bool get hasPin => _pinHash != null;

  bool get biometricEnabled => _prefs.getBool(_biometricEnabledKey) ?? false;

  Future<void> setBiometricEnabled(bool value) async {
    await _prefs.setBool(_biometricEnabledKey, value);
    notifyListeners();
  }

  bool verifyPin(String pin) {
    if (_pinHash == null) return false;
    final hash = sha256.convert(utf8.encode(pin)).toString();
    return hash == _pinHash;
  }

  Future<void> setPin(String pin) async {
    final hash = sha256.convert(utf8.encode(pin)).toString();
    await _prefs.setString(_lockPinKey, hash);
    await _prefs.setBool(_lockEnabledKey, true);
    notifyListeners();
  }

  Future<void> disableLock() async {
    await _prefs.remove(_lockPinKey);
    await _prefs.setBool(_lockEnabledKey, false);
    notifyListeners();
  }

  DateTime? get lastAutoBackupAt {
    final raw = _prefs.getInt(_lastAutoBackupKey);
    if (raw == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  Future<void> markAutoBackupNow() async {
    await _prefs.setInt(
      _lastAutoBackupKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    notifyListeners();
  }

  DateTime? get lastBackupAt {
    final raw =
        _prefs.getInt(_lastBackupAtKey) ??
        _prefs.getInt(_lastSuccessfulBackupAtKey);
    if (raw == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  DateTime? get lastSuccessfulBackupAt => lastBackupAt;

  Future<void> markBackupNow() async => markBackupAt(DateTime.now());

  Future<void> markBackupAt(DateTime value) async {
    await _prefs.setInt(_lastBackupAtKey, value.millisecondsSinceEpoch);
    await _prefs.setInt(
      _lastSuccessfulBackupAtKey,
      value.millisecondsSinceEpoch,
    );
    notifyListeners();
  }

  Future<void> markLastBackup(DateTime value) async => markBackupAt(value);

  Future<void> recordSuccessfulBackup([DateTime? value]) async =>
      markBackupAt(value ?? DateTime.now());

  DateTime? get lastImportAt {
    final raw =
        _prefs.getInt(_lastImportAtKey) ??
        _prefs.getInt(_lastSuccessfulImportAtKey);
    if (raw == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  DateTime? get lastSuccessfulImportAt => lastImportAt;

  Future<void> markImportNow() async => markImportAt(DateTime.now());

  Future<void> markImportAt(DateTime value) async {
    await _prefs.setInt(_lastImportAtKey, value.millisecondsSinceEpoch);
    await _prefs.setInt(
      _lastSuccessfulImportAtKey,
      value.millisecondsSinceEpoch,
    );
    notifyListeners();
  }

  Future<void> markLastImport(DateTime value) async => markImportAt(value);

  Future<void> recordSuccessfulImport([DateTime? value]) async =>
      markImportAt(value ?? DateTime.now());

  bool get templatesApplied =>
      _prefs.getBool(_templatesAppliedKey) ?? false;

  Future<void> setTemplatesApplied(bool value) async {
    await _prefs.setBool(_templatesAppliedKey, value);
    notifyListeners();
  }

  Map<String, double> get exchangeRates {
    final defaults = <String, double>{'RUB': 1.0, 'USD': 90.0, 'EUR': 98.0};
    final raw = _prefs.getString(_exchangeRatesKey);
    if (raw == null || raw.trim().isEmpty) return defaults;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = Map<String, double>.from(defaults);
      decoded.forEach((key, value) {
        final rate = (value as num?)?.toDouble();
        if (rate != null && rate > 0) result[key] = rate;
      });
      result['RUB'] = 1.0;
      return result;
    } catch (_) {
      return defaults;
    }
  }

  Future<void> setExchangeRate(String currency, double rate) async {
    final rates = Map<String, double>.from(exchangeRates);
    if (rate <= 0) {
      rates.remove(currency);
    } else {
      rates[currency] = rate;
    }
    rates['RUB'] = 1.0;
    await _prefs.setString(_exchangeRatesKey, jsonEncode(rates));
    notifyListeners();
  }

  bool get autoSyncExchangeRates => _prefs.getBool(_autoSyncRatesKey) ?? false;

  Future<void> setAutoSyncExchangeRates(bool value) async {
    await _prefs.setBool(_autoSyncRatesKey, value);
    notifyListeners();
  }

  /// Best-effort fetch from a public rates endpoint.
  Future<bool> syncExchangeRatesFromInternet() async {
    try {
      final response = await http
          .get(Uri.parse('https://api.exchangerate-api.com/v4/latest/RUB'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return false;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final rates = decoded['rates'] as Map<String, dynamic>?;
      if (rates == null) return false;
      final current = Map<String, double>.from(exchangeRates);
      for (final currency in ['USD', 'EUR']) {
        final value = (rates[currency] as num?)?.toDouble();
        if (value != null && value > 0) {
          current[currency] = 1 / value;
        }
      }
      await _prefs.setString(_exchangeRatesKey, jsonEncode(current));
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- MeAxis sync account -------------------------------------------------

  String get syncServerUrl {
    final raw = _prefs.getString(_syncServerUrlKey)?.trim();
    if (raw == null || raw.isEmpty) return defaultSyncServerUrl;
    return raw;
  }

  Future<void> setSyncServerUrl(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _prefs.remove(_syncServerUrlKey);
    } else {
      await _prefs.setString(_syncServerUrlKey, trimmed);
    }
    notifyListeners();
  }

  String? get syncToken {
    final raw = _prefs.getString(_syncTokenKey);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  String? get syncUserId => _prefs.getString(_syncUserIdKey);

  String? get syncEmail => _prefs.getString(_syncEmailKey);

  String? get syncName => _prefs.getString(_syncNameKey);

  String? get syncSpaceId {
    final raw = _prefs.getString(_syncSpaceIdKey);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  String? get syncDeviceId {
    final raw = _prefs.getString(_syncDeviceIdKey);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> setSyncDeviceId(String value) async {
    await _prefs.setString(_syncDeviceIdKey, value);
    notifyListeners();
  }

  bool get hasSyncAccount => syncToken != null;

  Future<void> setSyncAccount({
    required String token,
    required String userId,
    String? email,
    String? name,
  }) async {
    await _prefs.setString(_syncTokenKey, token);
    await _prefs.setString(_syncUserIdKey, userId);
    if (email == null || email.isEmpty) {
      await _prefs.remove(_syncEmailKey);
    } else {
      await _prefs.setString(_syncEmailKey, email);
    }
    if (name == null || name.isEmpty) {
      await _prefs.remove(_syncNameKey);
    } else {
      await _prefs.setString(_syncNameKey, name);
    }
    notifyListeners();
  }

  Future<void> setSyncSpace(String? spaceId) async {
    if (spaceId == null || spaceId.isEmpty) {
      await _prefs.remove(_syncSpaceIdKey);
    } else {
      await _prefs.setString(_syncSpaceIdKey, spaceId);
    }
    notifyListeners();
  }

  Future<void> clearSyncAccount() async {
    await _prefs.remove(_syncTokenKey);
    await _prefs.remove(_syncUserIdKey);
    await _prefs.remove(_syncEmailKey);
    await _prefs.remove(_syncNameKey);
    await _prefs.remove(_syncSpaceIdKey);
    notifyListeners();
  }
}
