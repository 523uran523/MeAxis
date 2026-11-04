import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/finance_store.dart';
import '../../../core/calculators/free_balance_calculator.dart';
import '../../../core/utils/app_utils.dart';

/// Widget показывает "Свободно до конца месяца" на главном экране
class FreeBalanceWidget extends StatefulWidget {
  const FreeBalanceWidget({super.key, this.compact = false});

  final bool compact;

  @override
  State<FreeBalanceWidget> createState() => _FreeBalanceWidgetState();
}

class _FreeBalanceWidgetState extends State<FreeBalanceWidget> {
  int _freeBalance = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _calculateFreeBalance();
  }

  Future<void> _calculateFreeBalance() async {
    final store = context.read<FinanceStore>();

    try {
      // 1. Получить общий баланс всех счетов
      int totalBalance = 0;
      for (final account in store.accounts) {
        totalBalance += account.balanceMinor;
      }

      // 2. Получить план месяца и рассчитать доходы/расходы
      final monthKey = _getCurrentMonthKey();
      final planData = FreeBalanceCalculator.getPlanMonthData(
        monthKey: monthKey,
        planItems: store.planItems,
      );

      // 3. Рассчитать свободно
      final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
        currentBalanceMinor: totalBalance,
        expectedIncomeUntilMonthEndMinor: planData.income,
        mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
      );

      setState(() {
        _freeBalance = freeBalance;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error calculating free balance: $e');
      setState(() => _isLoading = false);
    }
  }

  String _getCurrentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  void _showFreeBalanceDetails(BuildContext context, FinanceStore store) {
    showModalBottomSheet(
      context: context,
      builder: (context) => FreeBalanceDetailsSheet(store: store),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.blue.shade400, Colors.blue.shade700],
    );

    if (widget.compact) {
      return Card(
        elevation: 4,
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Свободно',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                formatMoney(_freeBalance),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade400, Colors.blue.shade700],
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Свободно до конца месяца',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              formatMoney(_freeBalance),
              style: Theme.of(context).textTheme.displayMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => _showFreeBalanceDetails(
                context,
                context.read<FinanceStore>(),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Разбивка',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward, color: Colors.white, size: 14),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FreeBalanceDetailsSheet extends StatelessWidget {
  final FinanceStore store;

  const FreeBalanceDetailsSheet({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    // Упрощенный расчет для деталей
    int totalBalance = 0;
    for (final account in store.accounts) {
      totalBalance += account.balanceMinor;
    }

    final monthKey = _getCurrentMonthKey();
    final planData = FreeBalanceCalculator.getPlanMonthData(
      monthKey: monthKey,
      planItems: store.planItems,
    );

    final freeBalance = FreeBalanceCalculator.calculateFreeBalance(
      currentBalanceMinor: totalBalance,
      expectedIncomeUntilMonthEndMinor: planData.income,
      mandatoryExpensesUntilMonthEndMinor: planData.mandatory,
    );

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Как считается "Свободно"',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          _buildDetailRow('Баланс на счетах', formatMoney(totalBalance)),
          const SizedBox(height: 8),
          _buildDetailRow(
            '+ Доходы по плану',
            '+${formatMoney(planData.income)}',
          ),
          const SizedBox(height: 8),
          _buildDetailRow(
            '- Обязательные расходы',
            '-${formatMoney(planData.mandatory)}',
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          _buildDetailRow(
            'Свободно до конца месяца',
            formatMoney(freeBalance),
            isBold: true,
          ),
          const SizedBox(height: 8),
          Text(
            'Это сумма, которую можно потратить без влияния на обязательные платежи',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Ясно'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 16 : 14,
          ),
        ),
      ],
    );
  }

  String _getCurrentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }
}
