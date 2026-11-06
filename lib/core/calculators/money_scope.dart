import '../../data/models/money_visibility.dart';

/// Что именно считать: всё, только общее или только личное.
///
/// Введено, чтобы «Котёл / Личное» не ломало существующие суммы: по
/// умолчанию везде используется [MoneyScope.all], а старое поведение
/// `totalBalanceMinor` не меняется вовсе.
enum MoneyScope { all, shared, personal }

extension MoneyScopeLabel on MoneyScope {
  String get label => switch (this) {
    MoneyScope.all => 'Всё',
    MoneyScope.shared => 'Общее',
    MoneyScope.personal => 'Личное',
  };
}

/// Правило отбора денежной сущности по владельцу и видимости.
class MoneyScopeFilter {
  const MoneyScopeFilter._();

  /// Подходит ли сущность под [scope].
  ///
  /// Записи, созданные до появления владения, читаются как `shared` (это
  /// значение по умолчанию в схеме), поэтому апгрейд не меняет суммы.
  /// `hidden` входит в `personal`: для расчётов это тоже «моё».
  static bool matches({
    required String? ownerMemberId,
    required MoneyVisibility visibility,
    required MoneyScope scope,
    required String? activeMemberId,
  }) {
    switch (scope) {
      case MoneyScope.all:
        return true;
      case MoneyScope.shared:
        return visibility == MoneyVisibility.shared;
      case MoneyScope.personal:
        if (visibility == MoneyVisibility.shared) return false;
        if (activeMemberId == null) return false;
        return ownerMemberId == null || ownerMemberId == activeMemberId;
    }
  }

  /// Инвариант `all == shared + personal` держится на этом предикате:
  /// `hidden` не попадает ни в `shared`, ни дважды в `personal`.
  static bool countsAsShared(MoneyVisibility visibility) =>
      visibility == MoneyVisibility.shared;

  static bool countsAsPersonal(
    MoneyVisibility visibility,
    String? ownerMemberId,
    String? activeMemberId,
  ) =>
      visibility != MoneyVisibility.shared &&
      activeMemberId != null &&
      (ownerMemberId == null || ownerMemberId == activeMemberId);
}
