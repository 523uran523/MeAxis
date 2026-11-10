import 'package:flutter/widgets.dart' show BuildContext;

import '../l10n/app_localizations.dart';

/// Как пользователь ведёт дела. Режим — это набор дефолтных фильтров и
/// видимости блоков, а не права доступа: переключение ничего не меняет и не
/// удаляет.
enum AppMode { solo, familyShared, familySplit }

/// Разбор значения из настроек. Неизвестное значение — соло-режим.
AppMode appModeFromDb(String? value) => switch (value) {
  'familyShared' => AppMode.familyShared,
  'familySplit' => AppMode.familySplit,
  _ => AppMode.solo,
};

extension AppModeLabel on AppMode {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppMode.solo => l10n.amSoloLabel,
      AppMode.familyShared => l10n.amSharedLabel,
      AppMode.familySplit => l10n.amSplitLabel,
    };
  }

  String shortLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppMode.solo => l10n.amSoloShort,
      AppMode.familyShared => l10n.amSharedShort,
      AppMode.familySplit => l10n.amSplitShort,
    };
  }

  String description(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      AppMode.solo => l10n.amSoloDesc,
      AppMode.familyShared => l10n.amSharedDesc,
      AppMode.familySplit => l10n.amSplitDesc,
    };
  }

  /// Показывать ли блоки «Участники», «Котёл / Личное», «Запросы».
  bool get isFamily => this != AppMode.solo;

  /// Нужен ли выбор «кто я» и фильтры «Моё / Общее».
  bool get needsActiveMember => this != AppMode.solo;

  /// Есть ли отдельные личные деньги у участников.
  bool get hasPersonalMoney => this == AppMode.familySplit;
}
