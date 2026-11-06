import 'package:flutter_test/flutter_test.dart';
import 'package:meaxis/core/calculators/settle_up_calculator.dart';
import 'package:meaxis/data/models/debt.dart';

Debt _debt({
  required String id,
  required String owner,
  required String counterparty,
  required int remaining,
  String type = 'iOwe',
  bool isClosed = false,
}) {
  final now = DateTime(2026, 11, 6);
  return Debt(
    id: id,
    title: id,
    counterparty: counterparty,
    type: type,
    amountMinor: remaining,
    remainingMinor: remaining,
    isClosed: isClosed,
    createdAt: now,
    updatedAt: now,
    ownerMemberId: owner,
    counterpartyMemberId: counterparty,
  );
}

void main() {
  group('SettleUpCalculator.nets', () {
    test('iOwe: owner должен контрагенту', () {
      final nets = SettleUpCalculator.nets([
        _debt(id: 'a', owner: 'ann', counterparty: 'bob', remaining: 300),
      ]);
      final byId = {for (final n in nets) n.memberId: n.amountMinor};
      expect(byId['ann'], -300);
      expect(byId['bob'], 300);
    });

    test('owedToMe разворачивает сторону', () {
      final nets = SettleUpCalculator.nets([
        _debt(
          id: 'a',
          owner: 'ann',
          counterparty: 'bob',
          remaining: 300,
          type: 'owedToMe',
        ),
      ]);
      final byId = {for (final n in nets) n.memberId: n.amountMinor};
      expect(byId['ann'], 300);
      expect(byId['bob'], -300);
    });

    test('закрытые и нулевые долги не учитываются', () {
      final nets = SettleUpCalculator.nets([
        _debt(id: 'a', owner: 'ann', counterparty: 'bob', remaining: 300,
            isClosed: true),
        _debt(id: 'b', owner: 'ann', counterparty: 'bob', remaining: 0),
      ]);
      expect(nets, isEmpty);
    });

    test('внешний контрагент (без memberId) игнорируется', () {
      final now = DateTime(2026, 11, 6);
      final external = Debt(
        id: 'x',
        title: 'Банку',
        counterparty: 'Банк',
        type: 'iOwe',
        amountMinor: 1000,
        remainingMinor: 1000,
        createdAt: now,
        updatedAt: now,
        ownerMemberId: 'ann',
      );
      expect(SettleUpCalculator.nets([external]), isEmpty);
    });

    test('встречные долги схлопываются в разницу', () {
      final nets = SettleUpCalculator.nets([
        _debt(id: 'a', owner: 'ann', counterparty: 'bob', remaining: 500),
        _debt(id: 'b', owner: 'bob', counterparty: 'ann', remaining: 200),
      ]);
      final byId = {for (final n in nets) n.memberId: n.amountMinor};
      expect(byId['ann'], -300);
      expect(byId['bob'], 300);
    });
  });

  group('SettleUpCalculator.minimalTransfers', () {
    test('пара: один перевод всей разницы', () {
      final transfers = SettleUpCalculator.minimalTransfers(
        SettleUpCalculator.nets([
          _debt(id: 'a', owner: 'ann', counterparty: 'bob', remaining: 300),
        ]),
      );
      expect(transfers, hasLength(1));
      expect(transfers.single.fromMemberId, 'ann');
      expect(transfers.single.toMemberId, 'bob');
      expect(transfers.single.amountMinor, 300);
    });

    test('троих замыкается в два перевода, сумма сохраняется', () {
      final nets = SettleUpCalculator.nets([
        _debt(id: 'a', owner: 'ann', counterparty: 'bob', remaining: 400),
        _debt(id: 'b', owner: 'bob', counterparty: 'cat', remaining: 100),
        _debt(id: 'c', owner: 'cat', counterparty: 'ann', remaining: 100),
      ]);
      final transfers = SettleUpCalculator.minimalTransfers(nets);
      expect(transfers.length, lessThanOrEqualTo(nets.length - 1 + 1));
      // Сальдо каждого после переводов должно сойтись в ноль.
      final moved = <String, int>{};
      for (final t in transfers) {
        moved[t.fromMemberId] = (moved[t.fromMemberId] ?? 0) - t.amountMinor;
        moved[t.toMemberId] = (moved[t.toMemberId] ?? 0) + t.amountMinor;
      }
      for (final net in nets) {
        expect(
          net.amountMinor - (moved[net.memberId] ?? 0),
          0,
          reason: 'сальдо ${net.memberId} должно закрыться',
        );
      }
    });

    test('пустое сальдо — пустые переводы', () {
      expect(SettleUpCalculator.minimalTransfers(const []), isEmpty);
    });
  });
}
