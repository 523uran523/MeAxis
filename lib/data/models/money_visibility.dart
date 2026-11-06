/// Видимость денежной сущности внутри семьи.
///
/// `shared` — видно всем, участвует в семейных агрегатах.
/// `personal` — моё, в семейные агрегаты не входит, но видно партнёру в списке.
/// `hidden` — моё, скрыто из отчётов (подарки, сюрпризы). Входит в `personal`.
enum MoneyVisibility { shared, personal, hidden }

extension MoneyVisibilityLabel on MoneyVisibility {
  String get label => switch (this) {
    MoneyVisibility.shared => 'Общее',
    MoneyVisibility.personal => 'Личное',
    MoneyVisibility.hidden => 'Скрытое',
  };

  String get description => switch (this) {
    MoneyVisibility.shared => 'Видно всем в семье',
    MoneyVisibility.personal => 'Моё, в общее не входит',
    MoneyVisibility.hidden => 'Моё, не видно в семейных отчётах',
  };
}

/// Старые записи без колонки читаются как «общее».
MoneyVisibility moneyVisibilityFromDb(String? value) => switch (value) {
  'personal' => MoneyVisibility.personal,
  'hidden' => MoneyVisibility.hidden,
  _ => MoneyVisibility.shared,
};
