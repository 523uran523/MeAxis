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
  String get label => switch (this) {
    AppMode.solo => 'Только я',
    AppMode.familyShared => 'Семья, общий бюджет',
    AppMode.familySplit => 'Семья, раздельные деньги',
  };

  String get shortLabel => switch (this) {
    AppMode.solo => 'Соло',
    AppMode.familyShared => 'Семья · общий',
    AppMode.familySplit => 'Семья · раздельно',
  };

  String get description => switch (this) {
    AppMode.solo => 'Задачи, привычки, деньги',
    AppMode.familyShared => 'Всё общее, видно всем',
    AppMode.familySplit => 'Общее + личное у каждого',
  };

  /// Показывать ли блоки «Участники», «Котёл / Личное», «Запросы».
  bool get isFamily => this != AppMode.solo;

  /// Нужен ли выбор «кто я» и фильтры «Моё / Общее».
  bool get needsActiveMember => this != AppMode.solo;

  /// Есть ли отдельные личные деньги у участников.
  bool get hasPersonalMoney => this == AppMode.familySplit;
}
