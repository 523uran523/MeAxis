import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/loan_calculator.dart';
import '../../core/utils/app_utils.dart';
import '../loans/loan_detail_screen.dart';
import '../loans/loan_form_screen.dart';
import '../../state/finance_store.dart';

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.loansTitle),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) =>  LoanFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:  BoxConstraints(maxWidth: 800),
            child: store.loans.isEmpty
                ? Center(
                    child: EmptyState(
                      title: AppLocalizations.of(context)!.loansNone,
                      message: AppLocalizations.of(context)!.loansAddDesc,
                      tip: AppLocalizations.of(context)!.loansScheduleCalc,
                      actions: [
                        PrimaryButton(
                          label: AppLocalizations.of(context)!.commonCreateLabel,
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) =>  LoanFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding:  EdgeInsets.all(16),
                    itemCount: store.loans.length,
                    itemBuilder: (context, i) {
                      final l = store.loans[i];
                      final sched = LoanCalculator.schedule(
                        principalMinor: l.principalMinor,
                        annualRatePercent: l.annualRatePercent,
                        termMonths: l.termMonths,
                        startDate: l.startDate,
                        type: l.loanType,
                      );
                      final monthly = sched.isNotEmpty
                          ? sched.first.paymentMinor
                          : 0;
                      return Padding(
                        padding:  EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => LoanDetailScreen(loanId: l.id),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.title,
                                      style: TextStyle(
                                        color: colors.label,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Остаток: ${formatMoney(l.remainingMinor)}  платёж: ${formatMoney(monthly)}',
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (l.isClosed)
                                Icon(
                                  CupertinoIcons.check_mark_circled,
                                  color: colors.green,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
