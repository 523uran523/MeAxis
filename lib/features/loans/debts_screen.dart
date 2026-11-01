import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/debt.dart';
import '../loans/debt_form_screen.dart';
import '../../state/finance_store.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Долги'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const DebtFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: store.debts.isEmpty
                ? Center(
                    child: EmptyState(
                      title: 'Нет долгов',
                      message: 'Добавьте «я должен» или «мне должны»',
                      tip: 'Долг учитывает частичные погашения',
                      actions: [
                        PrimaryButton(
                          label: 'Создать',
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const DebtFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: store.debts.length,
                    itemBuilder: (context, i) {
                      final d = store.debts[i];
                      final isIOwe = d.type == 'iOwe';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => DebtFormScreen(debt: d),
                              fullscreenDialog: true,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.title,
                                      style: TextStyle(
                                        color: colors.label,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${d.counterparty} · ${isIOwe ? "я должен" : "мне должны"}',
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Builder(
                                      builder: (ctx) {
                                        final parts = <String>[];
                                        if (d.accountId != null) {
                                          final accs = store.accounts
                                              .where((a) => a.id == d.accountId)
                                              .toList();
                                          if (accs.isNotEmpty) {
                                            parts.add(accs.first.name);
                                          }
                                        }
                                        if (d.note != null &&
                                            d.note!.trim().isNotEmpty) {
                                          parts.add(d.note!.trim());
                                        }
                                        if (parts.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        return Text(
                                          parts.join(' · '),
                                          style: TextStyle(
                                            color: colors.secondaryLabel,
                                            fontSize: 11,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatMoney(d.remainingMinor),
                                style: TextStyle(
                                  color: isIOwe ? colors.red : colors.green,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (!d.isClosed)
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  child: const Icon(
                                    CupertinoIcons.money_dollar,
                                    size: 18,
                                  ),
                                  onPressed: () => _payDebt(context, store, d),
                                ),
                              if (d.isClosed)
                                Icon(
                                  CupertinoIcons.check_mark_circled,
                                  color: colors.green,
                                  size: 18,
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

Future<void> _payDebt(
  BuildContext context,
  FinanceStore store,
  Debt debt,
) async {
  final controller = TextEditingController();
  final text = await showCupertinoDialog<String>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: const Text('Частичное погашение'),
      content: CupertinoTextField(
        controller: controller,
        placeholder: 'Сумма',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        CupertinoDialogAction(
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          child: const Text('Применить'),
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
        ),
      ],
    ),
  );
  controller.dispose();
  if (text == null) return;
  final amount = parseMoneyToMinor(text);
  if (amount <= 0) return;
  await store.payDebt(debt, amount);
  if (context.mounted) {
    await showAppAlert(
      context,
      title: 'Готово',
      message: 'Долг уменьшен на ${formatMoney(amount)}',
    );
  }
}
