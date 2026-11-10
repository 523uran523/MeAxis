import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../core/loan_calculator.dart';
import 'loan_form_screen.dart';
import '../../data/models/loan.dart';
import '../../data/models/loan_payment.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class LoanDetailScreen extends StatefulWidget {
  const LoanDetailScreen({super.key, required this.loanId});

  final String loanId;

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  List<LoanPayment> payments = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = context.read<FinanceStore>();
    final p = await store.loanPayments(widget.loanId);
    if (mounted) setState(() => payments = p);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final loan = store.loans.firstWhere(
      (l) => l.id == widget.loanId,
      orElse: () => store.loans.first,
    );
    final now = DateTime.now();
    final colors = context.colors;
    final payments = this.payments;
    final monthsLeft = (loan.termMonths - payments.length).clamp(
      1,
      loan.termMonths,
    );
    final sched = loan.remainingMinor <= 0
        ? const <LoanScheduleEntry>[]
        : LoanCalculator.schedule(
            principalMinor: loan.remainingMinor,
            annualRatePercent: loan.annualRatePercent,
            termMonths: monthsLeft,
            startDate: DateTime(now.year, now.month, loan.startDate.day),
            type: loan.loanType,
          );
    final hasMore = loan.remainingMinor > 0 && monthsLeft > 0;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(loan.title),
        backgroundColor: colors.bar,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.pencil, size: 18),
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => LoanFormScreen(loan: loan),
                  fullscreenDialog: true,
                ),
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(
                CupertinoIcons.delete,
                size: 18,
                color: CupertinoColors.destructiveRed,
              ),
              onPressed: () async {
                final ok = await showAppConfirm(
                  context,
                  title: AppLocalizations.of(context)!.loanDetailDeleteQ,
                  message: AppLocalizations.of(context)!.loanDetailCannotUndo,
                  destructive: true,
                  confirmLabel: AppLocalizations.of(context)!.loanDetailDelete,
                );
                if (!ok) return;
                await store.deleteLoan(loan.id);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row(
                        AppLocalizations.of(context)!.loanDetailAmount,
                        formatMoney(loan.principalMinor),
                        colors,
                      ),
                      _row(AppLocalizations.of(context)!.loanDetailRemaining, formatMoney(loan.remainingMinor), colors),
                      _row(
                        AppLocalizations.of(context)!.loanDetailRate,
                        '${loan.annualRatePercent.toStringAsFixed(2)}%',
                        colors,
                      ),
                      _row(AppLocalizations.of(context)!.loanDetailTerm, '${loan.termMonths} мес.', colors),
                      _row(
                        AppLocalizations.of(context)!.loanDetailType,
                        loan.loanType == 'annuity'
                            ? AppLocalizations.of(context)!.loanDetailAnnuity
                            : AppLocalizations.of(context)!.loanDetailDifferential,
                        colors,
                      ),
                      _row(
                        AppLocalizations.of(context)!.loanDetailOverpayment,
                        formatMoney(
                          LoanCalculator.totalOverpayment(
                            sched,
                            loan.principalMinor,
                          ),
                        ),
                        colors,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (hasMore)
                  PrimaryButton(
                    label: AppLocalizations.of(context)!.loanDetailMarkPayment,
                    onPressed: () async {
                      final e = sched.first;
                      final payment = LoanPayment(
                        id: newId(),
                        loanId: loan.id,
                        date: e.date,
                        amountMinor: e.paymentMinor,
                        principalMinor: e.principalMinor,
                        interestMinor: e.interestMinor,
                        remainingMinor: e.remainingMinor,
                        createdAt: DateTime.now(),
                      );
                      await store.addLoanPayment(
                        payment,
                        loan.copyWith(
                          remainingMinor: e.remainingMinor,
                          updatedAt: DateTime.now(),
                        ),
                      );
                      await _load();
                    },
                  ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: AppLocalizations.of(context)!.loanDetailEarlyRepay,
                  onPressed: () => _prepay(store, loan),
                ),
                const SizedBox(height: 12),
                SectionLabel(AppLocalizations.of(context)!.loanDetailSchedule),
                ...sched.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Text(
                            '#${e.index}',
                            style: TextStyle(color: colors.secondaryLabel),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${formatNumberShort(e.date)}  ${AppLocalizations.of(context)!.loanDetailPayment(formatMoney(e.paymentMinor))}',
                              style: TextStyle(
                                color: colors.label,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            AppLocalizations.of(context)!.loanDetailPrincipalInterest(
                              formatMoney(e.principalMinor),
                              formatMoney(e.interestMinor),
                            ),
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (payments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SectionLabel(AppLocalizations.of(context)!.loanDetailMadePayments),
                  ...payments.map((p) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          AppLocalizations.of(context)!.loanDetailPaidLine(
                            formatFullDate(p.date),
                            formatMoney(p.amountMinor),
                            formatMoney(p.principalMinor),
                            formatMoney(p.interestMinor),
                          ),
                          style: TextStyle(color: colors.label, fontSize: 13),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _prepay(FinanceStore store, Loan loan) async {
    final controller = TextEditingController();
    final text = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(AppLocalizations.of(context)!.loanDetailEarlyRepay),
        content: CupertinoTextField(
          controller: controller,
          placeholder: AppLocalizations.of(context)!.loanDetailAmountPlaceholder,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          CupertinoDialogAction(
            child: Text(AppLocalizations.of(context)!.commonCancel),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: Text(AppLocalizations.of(context)!.commonApply),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null) return;
    final amount = parseMoneyToMinor(text);
    if (amount <= 0) return;
    final now = DateTime.now();
    final lastDate = payments.isEmpty ? loan.startDate : payments.last.date;
    final days = now.difference(lastDate).inDays.clamp(0, 36500);
    final interest =
        (loan.remainingMinor * loan.annualRatePercent / 100 * days / 365)
            .round();
    var principal = amount - interest;
    if (principal < 0) {
      principal = 0;
    }
    final actualAmount = principal + interest;
    if (actualAmount > amount) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.loanDetailAmountTooSmall,
        message:
            AppLocalizations.of(context)!.loanDetailMinAmount(formatMoney(interest)),
      );
      return;
    }
    final payment = LoanPayment(
      id: newId(),
      loanId: loan.id,
      date: now,
      amountMinor: actualAmount,
      principalMinor: principal,
      interestMinor: interest,
      remainingMinor: (loan.remainingMinor - principal)
          .clamp(0, loan.remainingMinor)
          .toInt(),
      createdAt: now,
    );
    await store.addLoanPayment(
      payment,
      loan.copyWith(
        remainingMinor: (loan.remainingMinor - principal)
            .clamp(0, loan.remainingMinor)
            .toInt(),
        updatedAt: DateTime.now(),
      ),
    );
    await _load();
  }

  Widget _row(String label, String value, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: colors.secondaryLabel)),
          Text(
            value,
            style: TextStyle(color: colors.label, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String formatNumberShort(DateTime d) {
    return '${d.day}.${d.month}.${d.year}';
  }
}
