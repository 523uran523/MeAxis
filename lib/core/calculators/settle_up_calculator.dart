import '../../data/models/debt.dart';

/// Итог по участнику: >0 — ему должны, <0 — он должен.
class MemberNet {
  const MemberNet({
    required this.memberId,
    required this.amountMinor,
  });

  final String memberId;
  final int amountMinor;
}

/// Один перевод, закрывающий разницу: от `fromMemberId` к `toMemberId`.
class SettleTransfer {
  const SettleTransfer({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountMinor,
  });

  final String fromMemberId;
  final String toMemberId;
  final int amountMinor;
}

/// «Кто кому должен»: сводка внутренних долгов и минимальное число переводов.
///
/// Считает только долги с `counterpartyMemberId` — они внутри семьи.
/// Наружные контрагенты (банки, друзья) в сводке не участвуют.
class SettleUpCalculator {
  const SettleUpCalculator._();

  static bool isInternal(Debt debt) => debt.counterpartyMemberId != null;

  /// Сальдо по участникам по открытым внутренним долгам.
  static List<MemberNet> nets(Iterable<Debt> debts) {
    final map = <String, int>{};
    for (final debt in debts) {
      if (!isInternal(debt) || debt.isClosed || debt.remainingMinor <= 0) {
        continue;
      }
      final owner = debt.ownerMemberId;
      final other = debt.counterpartyMemberId!;
      if (owner == null || owner == other) continue;
      // iOwe: владелец должен контрагенту; owedToMe: наоборот.
      final sign = debt.type == 'iOwe' ? 1 : -1;
      map[owner] = (map[owner] ?? 0) - sign * debt.remainingMinor;
      map[other] = (map[other] ?? 0) + sign * debt.remainingMinor;
    }
    final result = map.entries
        .where((e) => e.value != 0)
        .map((e) => MemberNet(memberId: e.key, amountMinor: e.value))
        .toList(growable: false);
    result.sort((a, b) => a.amountMinor.compareTo(b.amountMinor));
    return result;
  }

  /// Жадная сверка: самый должник платит самому кредитору.
  /// Переводов не больше N-1, сумма сальдо при этом не меняется.
  static List<SettleTransfer> minimalTransfers(List<MemberNet> nets) {
    final debtors = <_Party>[];
    final creditors = <_Party>[];
    for (final net in nets) {
      if (net.amountMinor < 0) {
        debtors.add(_Party(net.memberId, -net.amountMinor));
      } else if (net.amountMinor > 0) {
        creditors.add(_Party(net.memberId, net.amountMinor));
      }
    }
    debtors.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    creditors.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    final transfers = <SettleTransfer>[];
    var d = 0;
    var c = 0;
    while (d < debtors.length && c < creditors.length) {
      final amount = debtors[d].amountMinor < creditors[c].amountMinor
          ? debtors[d].amountMinor
          : creditors[c].amountMinor;
      if (amount > 0) {
        transfers.add(
          SettleTransfer(
            fromMemberId: debtors[d].memberId,
            toMemberId: creditors[c].memberId,
            amountMinor: amount,
          ),
        );
      }
      debtors[d] = _Party(debtors[d].memberId, debtors[d].amountMinor - amount);
      creditors[c] = _Party(
        creditors[c].memberId,
        creditors[c].amountMinor - amount,
      );
      if (debtors[d].amountMinor == 0) d++;
      if (creditors[c].amountMinor == 0) c++;
    }
    return List<SettleTransfer>.unmodifiable(transfers);
  }
}

class _Party {
  const _Party(this.memberId, this.amountMinor);

  final String memberId;
  final int amountMinor;
}
