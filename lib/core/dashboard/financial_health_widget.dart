import 'package:flutter/cupertino.dart';

import '../../app/ui.dart';
import '../../app/theme/app_theme.dart';
import 'financial_health_card.dart';

class FinancialHealthCard extends StatelessWidget {
  const FinancialHealthCard({super.key, required this.snapshot});

  final FinancialHealthSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    if (!snapshot.hasData) return const SizedBox.shrink();

    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Финансовое здоровье',
            style: TextStyle(
              fontSize: AppText.subhead,
              fontWeight: FontWeight.w600,
              color: colors.label,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _HealthIndicator(
                label: 'Подушка',
                value: snapshot.safetyLabel,
                status: snapshot.safetyStatus,
                icon: CupertinoIcons.shield_fill,
              ),
              const SizedBox(width: AppSpacing.md),
              _HealthIndicator(
                label: 'Долговая нагрузка',
                value: snapshot.debtLabel,
                status: snapshot.debtStatus,
                icon: CupertinoIcons.creditcard,
              ),
              const SizedBox(width: AppSpacing.md),
              _HealthIndicator(
                label: 'Прогресс целей',
                value: snapshot.goalsLabel,
                status: snapshot.goalsStatus,
                icon: CupertinoIcons.flag,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthIndicator extends StatelessWidget {
  const _HealthIndicator({
    required this.label,
    required this.value,
    required this.status,
    required this.icon,
  });

  final String label;
  final String value;
  final FinancialHealthStatus status;
  final IconData icon;

  Color _statusColor(AppColors colors, FinancialHealthStatus status) =>
      switch (status) {
        FinancialHealthStatus.good => colors.green,
        FinancialHealthStatus.warn => colors.orange,
        FinancialHealthStatus.critical => colors.red,
        FinancialHealthStatus.neutral => colors.secondaryLabel,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final indicatorColor = _statusColor(colors, status);

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: indicatorColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: AppText.title,
              fontWeight: FontWeight.w700,
              color: indicatorColor,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}