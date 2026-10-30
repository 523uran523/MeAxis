import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/transaction.dart';
import '../../core/utils/app_utils.dart';
import '../recurring/recurring_form_screen.dart';
import '../../data/models/recurring_payment.dart';
import '../../state/finance_store.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Регулярные платежи'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const RecurringFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: store.recurringPayments.isEmpty
            ? Center(
                child: EmptyState(
                  title: 'Нет регулярных платежей',
                  message:
                      'Добавьте зарплату, подписки, кредиты или коммунальные',
                  actions: [
                    PrimaryButton(
                      label: 'Создать',
                      onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => const RecurringFormScreen(),
                          fullscreenDialog: true,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: store.recurringPayments.length,
                itemBuilder: (context, i) {
                  final p = store.recurringPayments[i];
                  final acc = store.accountById(p.accountId);
                  final cat = store.categoryById(p.categoryId ?? '');
                  final color = p.type == TransactionType.income
                      ? colors.green
                      : colors.red;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Dismissible(
                      key: Key(p.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: colors.red,
                        child: const Icon(CupertinoIcons.delete,
                            color: Color(0xFFFFFFFF)),
                      ),
                      confirmDismiss: (_) async {
                        return await showAppConfirm(
                          context,
                          title: 'Удалить платёж?',
                          message: 'Действие нельзя отменить.',
                          destructive: true,
                        );
                      },
                      onDismissed: (_) => store.deleteRecurring(p.id),
                      child: AppCard(
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>
                                RecurringFormScreen(payment: p),
                            fullscreenDialog: true,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.title,
                                      style: TextStyle(
                                          color: colors.label,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.frequency.label} · ${cat?.name ?? ''} · ${acc?.name ?? ''}',
                                    style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 12),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Следующее: ${formatFullDate(p.nextDueDate)}',
                                    style: TextStyle(
                                        color: colors.tertiaryLabel,
                                        fontSize: 12),
                                  ),
                                  if (!p.isActive)
                                    Text('Отключён',
                                        style: TextStyle(
                                            color: colors.red,
                                            fontSize: 12)),
                                ],
                              ),
                            ),
                            Text(
                              '${p.type == TransactionType.expense ? '-' : '+'}${formatMoney(p.amountMinor)}',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            CupertinoButton(
                              padding: const EdgeInsets.only(left: 8),
                              onPressed: () async {
                                await store.payRecurring(p.id);
                                if (context.mounted) {
                                  await showAppAlert(context, title: 'Готово', message: 'Платёж отмечен как выполненный');
                                }
                              },
                              child: const Icon(CupertinoIcons.checkmark_circle, size: 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
