import '../../state/finance_store.dart';

class FinancialHealthSnapshot {
  const FinancialHealthSnapshot({
    required this.safetyMonths,
    required this.debtRatio,
    required this.goalsProgress,
    required this.hasData,
  });

  final double safetyMonths;    // totalBalance / avgMonthlyExpense
  final double debtRatio;       // totalDebt / monthlyIncome
  final double goalsProgress;   // avg progress of active goals (0..1)
  final bool hasData;

  String get safetyLabel {
    if (!hasData) return '—';
    final months = safetyMonths;
    if (months >= 3) return '${months.toStringAsFixed(1)} мес';
    if (months >= 1) return '${months.toStringAsFixed(1)} мес';
    return '<1 мес';
  }

  String get debtLabel {
    if (!hasData) return '—';
    return '${(debtRatio * 100).round()}%';
  }

  String get goalsLabel {
    if (!hasData) return '—';
    return '${(goalsProgress * 100).round()}%';
  }

  FinancialHealthStatus get safetyStatus {
    if (!hasData) return FinancialHealthStatus.neutral;
    if (safetyMonths >= 3) return FinancialHealthStatus.good;
    if (safetyMonths >= 1) return FinancialHealthStatus.warn;
    return FinancialHealthStatus.critical;
  }

  FinancialHealthStatus get debtStatus {
    if (!hasData) return FinancialHealthStatus.neutral;
    if (debtRatio < 0.2) return FinancialHealthStatus.good;
    if (debtRatio < 0.4) return FinancialHealthStatus.warn;
    return FinancialHealthStatus.critical;
  }

  FinancialHealthStatus get goalsStatus {
    if (!hasData) return FinancialHealthStatus.neutral;
    return FinancialHealthStatus.neutral;
  }
}

enum FinancialHealthStatus { good, warn, critical, neutral }

FinancialHealthSnapshot calculateFinancialHealth(FinanceStore finance, DateTime now) {
  // Calculate average monthly expense from last 6 months
  final cutoff = now.subtract(const Duration(days: 180));
  int totalExpense = 0;
  int monthCount = 0;
  final months = <String, int>{};

  for (final tx in finance.transactions) {
    if (tx.date.isBefore(cutoff)) continue;
    if (tx.type.name != 'expense') continue;
    final key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
    months[key] = (months[key] ?? 0) + tx.amountMinor;
  }

  if (months.isNotEmpty) {
    totalExpense = months.values.reduce((a, b) => a + b);
    monthCount = months.length;
  }

  final avgMonthlyExpense = monthCount > 0 ? totalExpense / monthCount : 0.0;

  // Total balance
  final totalBalance = finance.totalBalanceMinor.toDouble();

  // Total debt
  int totalDebt = 0;
  for (final debt in finance.debts) {
    totalDebt += debt.remainingMinor;
  }

  // Monthly income (current month)
  int monthlyIncome = 0;
  for (final tx in finance.transactions) {
    if (tx.date.year == now.year && tx.date.month == now.month) {
      if (tx.type.name == 'income') monthlyIncome += tx.amountMinor;
    }
  }
  // Fallback: if current month has no income, use average
  if (monthlyIncome == 0 && monthCount > 0) {
    int totalIncome = 0;
    for (final tx in finance.transactions) {
      if (tx.date.isBefore(cutoff)) continue;
      if (tx.type.name == 'income') totalIncome += tx.amountMinor;
    }
    monthlyIncome = (totalIncome / monthCount).round();
  }

  // Goals progress
  double goalsProgress = 0;
  int activeGoals = 0;
  for (final goal in finance.goals) {
    if (!goal.isDone && goal.targetMinor > 0) {
      goalsProgress += goal.currentMinor / goal.targetMinor;
      activeGoals++;
    }
  }
  if (activeGoals > 0) {
    goalsProgress /= activeGoals;
  }

  final hasData = finance.transactions.isNotEmpty ||
      finance.debts.isNotEmpty ||
      finance.goals.isNotEmpty;

  final safetyMonths = avgMonthlyExpense > 0 ? totalBalance / avgMonthlyExpense : 0.0;
  final debtRatio = monthlyIncome > 0 ? totalDebt / monthlyIncome : 0.0;

  return FinancialHealthSnapshot(
    safetyMonths: safetyMonths,
    debtRatio: debtRatio.clamp(0.0, 10.0),
    goalsProgress: goalsProgress.clamp(0.0, 1.0),
    hasData: hasData,
  );
}