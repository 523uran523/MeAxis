import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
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

    // Group filtered payments by frequency, preserving enum order.
    final grouped = <PaymentFrequency, List<RecurringPayment>>{};
    for (final p in filtered) {
      grouped.putIfAbsent(p.frequency, () => <RecurringPayment>[]).add(p);
    }
    final sections = PaymentFrequency.values
        .where((f) => grouped.containsKey(f))
        .toList();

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
                  tip: 'Здесь регулярные доходы и расходы.',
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
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              for (final freq in sections)
                                _FrequencySection(
                                  key: ValueKey(freq),
                                  frequency: freq,
                                  payments: grouped[freq]!,
                                  store: store,
                                ),
                            ],
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FrequencySection extends StatefulWidget {
  const _FrequencySection({
    super.key,
    required this.frequency,
    required this.payments,
    required this.store,
  });

  final PaymentFrequency frequency;
  final List<RecurringPayment> payments;
  final FinanceStore store;

  @override
  State<_FrequencySection> createState() => _FrequencySectionState();
}

class _FrequencySectionState extends State<_FrequencySection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = widget.store;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                Icon(
                  _expanded
                      ? CupertinoIcons.chevron_down
                      : CupertinoIcons.chevron_right,
                  size: 16,
                  color: colors.secondaryLabel,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.frequency.label,
                  style: TextStyle(
                    color: colors.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '(${widget.payments.length})',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 8),
            for (final p in widget.payments)
              _RecurringTile(payment: p, store: store),
          ],
        ],
      ),
    );
  }
}

class _RecurringTile extends StatelessWidget {
  const _RecurringTile({required this.payment, required this.store});

  final RecurringPayment payment;
  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    final p = payment;
    final colors = context.colors;
    final store = this.store;
    final cat = store.categoryById(p.categoryId ?? '');
    final color = p.type == TransactionType.income ? colors.green : colors.red;
    final typeLabel = p.type == TransactionType.income ? 'Доход' : 'Расход';
    final next = DateFormat('dd.MM', 'ru').format(p.nextDueDate);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: Key(p.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          color: colors.red,
          child: const Icon(CupertinoIcons.delete, color: Color(0xFFFFFFFF)),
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
              builder: (_) => RecurringFormScreen(payment: p),
              fullscreenDialog: true,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${p.type == TransactionType.expense ? '-' : '+'}${formatMoney(p.amountMinor)}',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          typeLabel,
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${cat?.name ?? 'Без категории'} · ${p.frequency.label}',
                      style: TextStyle(
                        color: colors.secondaryLabel,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'след. $next',
                          style: TextStyle(
                            color: colors.tertiaryLabel,
                            fontSize: 12,
                          ),
                        ),
                        if (!p.isActive) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.tertiaryLabel.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Пауза',
                              style: TextStyle(
                                color: colors.tertiaryLabel,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ] else if (p.remind) ...[
                          const SizedBox(width: 8),
                          Icon(
                            CupertinoIcons.bell,
                            size: 16,
                            color: colors.accent,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (!p.isActive)
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      onPressed: () async {
                        await store.updateRecurring(p.copyWith(isActive: true));
                      },
                      child: const Text(
                        'Возобновить',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else ...[
                    if (p.remind) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Icon(
                          CupertinoIcons.bell,
                          size: 18,
                          color: colors.accent,
                        ),
                      ),
                    ],
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
