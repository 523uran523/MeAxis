import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/recurring_payment.dart';
import '../../data/models/transaction.dart';
import '../recurring/recurring_form_screen.dart';
import '../../state/finance_store.dart';

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  TransactionType? _typeFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<RecurringPayment> get _filtered {
    final store = context.read<FinanceStore>();
    final q = _query.trim().toLowerCase();
    return store.recurringPayments.where((p) {
      if (_typeFilter != null && p.type != _typeFilter) return false;
      if (q.isNotEmpty) {
        final title = p.title.toLowerCase();
        final note = (p.note ?? '').toLowerCase();
        final cat = (store.categoryById(p.categoryId ?? '')?.name ?? '')
            .toLowerCase();
        final acc = (store.accountById(p.accountId)?.name ?? '').toLowerCase();
        if (!title.contains(q) &&
            !note.contains(q) &&
            !cat.contains(q) &&
            !acc.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final filtered = _filtered;

    final bool emptyStore = store.recurringPayments.isEmpty;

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
        child: emptyStore
            ? Center(
                child: EmptyState(
                  title: 'Нет регулярных платежей',
                  message:
                      'Добавьте зарплату, подписки, кредиты или коммунальные',
                  tip: 'Регулярные платежи будут создавать операции автоматически',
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
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: CupertinoSearchTextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: CupertinoSlidingSegmentedControl<int>(
                      groupValue: _typeFilter == null
                          ? 0
                          : (_typeFilter == TransactionType.income ? 1 : 2),
                      onValueChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _typeFilter = switch (v) {
                            1 => TransactionType.income,
                            2 => TransactionType.expense,
                            _ => null,
                          };
                        });
                      },
                      children: const {
                        0: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Text('Все'),
                        ),
                        1: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Text('Доход'),
                        ),
                        2: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Text('Расход'),
                        ),
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: EmptyState(
                              title: 'Ничего не найдено',
                              message: 'Измените запрос или фильтр типа',
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            itemBuilder: (context, i) {
                              final p = filtered[i];
                              final acc = store.accountById(p.accountId);
                              final cat = store.categoryById(
                                p.categoryId ?? '',
                              );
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
                                    child: const Icon(
                                      CupertinoIcons.delete,
                                      color: Color(0xFFFFFFFF),
                                    ),
                                  ),
                                  confirmDismiss: (_) async {
                                    return await showAppConfirm(
                                      context,
                                      title: 'Удалить платёж?',
                                      message: 'Действие нельзя отменить.',
                                      destructive: true,
                                    );
                                  },
                                  onDismissed: (_) =>
                                      store.deleteRecurring(p.id),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.title,
                                                style: TextStyle(
                                                  color: colors.label,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${p.frequency.label} · ${cat?.name ?? ''} · ${acc?.name ?? ''}',
                                                style: TextStyle(
                                                  color: colors.secondaryLabel,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Следующее: ${formatFullDate(p.nextDueDate)}',
                                                style: TextStyle(
                                                  color: colors.tertiaryLabel,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (!p.isActive)
                                                Text(
                                                  'Отключён',
                                                  style: TextStyle(
                                                    color: colors.red,
                                                    fontSize: 12,
                                                  ),
                                                ),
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
                                          padding: const EdgeInsets.only(
                                            left: 8,
                                          ),
                                          onPressed: () async {
                                            await store.payRecurring(p.id);
                                            if (context.mounted) {
                                              await showAppAlert(
                                                context,
                                                title: 'Готово',
                                                message: 'Платёж отмечен как выполненный',
                                              );
                                            }
                                          },
                                          child: const Icon(
                                            CupertinoIcons.checkmark_circle,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
