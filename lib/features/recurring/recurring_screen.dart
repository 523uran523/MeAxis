import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/recurring_payment.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../recurring/recurring_form_screen.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';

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
        middle:  Text(AppLocalizations.of(context)!.recurrPaymentsTitle),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) =>  RecurringFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: emptyStore
            ? Center(
                child: EmptyState(
                  title: AppLocalizations.of(context)!.recurrNoPayments,
                  message:
                      AppLocalizations.of(context)!.recurrAddDesc,
                  tip: AppLocalizations.of(context)!.recurrIncomeExpenseNote,
                  actions: [
                    PrimaryButton(
                      label: AppLocalizations.of(context)!.commonCreateAction,
                      onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) =>  RecurringFormScreen(),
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
                    padding:  EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: CupertinoSearchTextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  Padding(
                    padding:  EdgeInsets.symmetric(horizontal: 16),
                    child: CupertinoButton(
                      color: colors.cardElevated,
                      borderRadius: BorderRadius.circular(10),
                      onPressed: () async {
                        final picked = await showCupertinoModalPopup<int>(
                          context: context,
                          barrierColor: colors.background,
                          builder: (mc) => CupertinoActionSheet(
                            actions: [
                              CupertinoActionSheetAction(
                                onPressed: () => Navigator.of(mc).pop(0),
                                child: Text('\u0412\u0441\u0435'),
                              ),
                              CupertinoActionSheetAction(
                                onPressed: () => Navigator.of(mc).pop(1),
                                child: Text(
                                  '\u0414\u043e\u0445\u043e\u0434\u044b',
                                ),
                              ),
                              CupertinoActionSheetAction(
                                onPressed: () => Navigator.of(mc).pop(2),
                                child: Text(
                                  '\u0420\u0430\u0441\u0445\u043e\u0434\u044b',
                                ),
                              ),
                            ],
                            cancelButton: CupertinoActionSheetAction(
                              onPressed: () => Navigator.of(mc).pop(),
                              isDestructiveAction: true,
                              child: Text(
                                '\u041e\u0442\u043c\u0435\u043d\u0430',
                              ),
                            ),
                          ),
                        );
                        if (picked == null) return;
                        setState(() {
                          _typeFilter = switch (picked) {
                            1 => TransactionType.income,
                            2 => TransactionType.expense,
                            _ => null,
                          };
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _typeFilter == null
                                ? '\u0412\u0441\u0435'
                                : (_typeFilter == TransactionType.income
                                      ? '\u0414\u043e\u0445\u043e\u0434\u044b'
                                      : '\u0420\u0430\u0441\u0445\u043e\u0434\u044b'),
                          ),
                          Icon(
                            CupertinoIcons.chevron_down,
                            size: 14,
                            color: colors.secondaryLabel,
                          ),
                        ],
                      ),
                    ),
                  ),
                   SizedBox(height: 6),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: EmptyState(
                              title: AppLocalizations.of(context)!.commonNothingFound,
                              message: AppLocalizations.of(context)!.commonChangeQuery,
                              actions: [
                                PrimaryButton(
                                  label: AppLocalizations.of(context)!.commonResetFilter,
                                  onPressed: () => setState(() {
                                    _query = '';
                                    _typeFilter = null;
                                    _search.clear();
                                  }),
                                ),
                              ],
                            ),
                          )
                        : ListView(
                            padding:  EdgeInsets.all(12),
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
      padding:  EdgeInsets.only(bottom: 6),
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
                 SizedBox(width: 8),
                Text(
                  widget.frequency.label(context),
                  style: TextStyle(
                    color: colors.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                 SizedBox(width: 6),
                Text(
                  '(${widget.payments.length})',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_expanded) ...[
             SizedBox(height: 6),
            for (final p in widget.payments)
              _RecurringTile(payment: p, store: store),
          ],
        ],
      ),
    );
  }
}

class _RecurringTile extends StatefulWidget {
  const _RecurringTile({required this.payment, required this.store});

  final RecurringPayment payment;
  final FinanceStore store;

  @override
  State<_RecurringTile> createState() => _RecurringTileState();
}

class _RecurringTileState extends State<_RecurringTile> {
  RecurringPayment get p => widget.payment;
  FinanceStore get store => widget.store;

  int _daysUntilDue() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      p.nextDueDate.year,
      p.nextDueDate.month,
      p.nextDueDate.day,
    );
    return due.difference(today).inDays;
  }

  String? _statusLabel() {
    if (!p.isActive) return AppLocalizations.of(context)!.recurrPause;
    final days = _daysUntilDue();
    if (days < 0) return AppLocalizations.of(context)!.recurringOverdue;
    if (days == 0) return AppLocalizations.of(context)!.todayScreenAll;
    if (days <= 7) return AppLocalizations.of(context)!.thisWeek;
    return AppLocalizations.of(context)!.later;
  }

  Color _statusColor() {
    if (!p.isActive) return context.colors.tertiaryLabel;
    final days = _daysUntilDue();
    if (days < 0) return context.colors.red;
    if (days <= 7) return context.colors.orange;
    return context.colors.accent;
  }

  Future<void> _snooze(int days) async {
    final now = DateTime.now();
    final updated = p.copyWith(
      nextDueDate: p.nextDueDate.add(Duration(days: days)),
      updatedAt: now,
    );
    await store.updateRecurring(updated);
    if (mounted) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.commonFinish,
        message: AppLocalizations.of(context)!.recurrPostponed(days),
      );
    }
  }

  Future<void> _pay() async {
    await store.payRecurring(p.id);
    if (mounted) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.commonFinish,
        message: AppLocalizations.of(context)!.paymentMarkedDone,
      );
    }
  }

  Future<void> _showActions() async {
    final result = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => CupertinoActionSheet(
        actions: [
          if (!p.autoPost)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('pay'),
              child:  Text(AppLocalizations.of(context)!.recurrMarkPaid),
            ),
          if (p.isSubscription) ...[
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(mc).pop('cancel'),
              child:  Text(AppLocalizations.of(context)!.commonUnsubscribe),
            ),
            if (p.cancelDeadline != null)
              CupertinoActionSheetAction(
                onPressed: () => Navigator.of(mc).pop('remind_cancel'),
                child: Text(
                  AppLocalizations.of(context)!.recurrRemindCancelBy(
                    formatDay(p.cancelDeadline!),
                  ),
                ),
              ),
          ],
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('snooze_1'),
            child:  Text(AppLocalizations.of(context)!.postpone1Day),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(mc).pop('snooze_7'),
            child:  Text(AppLocalizations.of(context)!.postpone7Days),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(mc).pop(),
          isDestructiveAction: true,
          child:  Text(AppLocalizations.of(context)!.commonCancel),
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (result == 'pay') await _pay();
    if (result == 'cancel') await _cancelSubscription();
    if (result == 'remind_cancel') await _remindCancel();
    if (result == 'snooze_1') await _snooze(1);
    if (result == 'snooze_7') await _snooze(7);
  }

  Future<void> _cancelSubscription() async {
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.commonUnsubscribeQuestion,
      message: AppLocalizations.of(context)!.recurrUnsubscribeMsg(p.title),
      confirmLabel: AppLocalizations.of(context)!.commonUnsubscribe,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await store.updateRecurring(p.copyWith(isActive: false, updatedAt: DateTime.now()));
    if (mounted) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.commonFinish, message: AppLocalizations.of(context)!.commonUnsubscribeDone);
    }
  }

  Future<void> _remindCancel() async {
    final focus = context.read<FocusStore>();
    if (p.cancelDeadline == null) return;
    // Проверяем, нет ли уже задачи
    final existing = focus.tasks.where((t) {
      return t.description.contains('remind_cancel:${p.id}');
    }).firstOrNull;
    if (existing != null) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.commonFinish, message: AppLocalizations.of(context)!.commonReminderAlready);
      return;
    }
    await focus.createTask(
      title: AppLocalizations.of(context)!.recurrCancelTaskTitle(p.title),
      priority: TaskPriority.high,
      deadlineAt: p.cancelDeadline,
      description:
          '${AppLocalizations.of(context)!.recurrCancelTaskDesc(formatMoney(p.amountMinor))}'
          'remind_cancel:${p.id}',
    );
    if (mounted) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.commonFinish, message: AppLocalizations.of(context)!.commonReminderCreated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cat = store.categoryById(p.categoryId ?? '');
    final color = p.type == TransactionType.income ? colors.green : colors.red;
    final typeLabel = p.type == TransactionType.income ? AppLocalizations.of(context)!.commonIncome : AppLocalizations.of(context)!.rx_commonExpense;
    final next = DateFormat('dd.MM', 'ru').format(p.nextDueDate);
    final status = _statusLabel();

    return Padding(
      padding:  EdgeInsets.only(bottom: 6),
      child: Dismissible(
        key: Key(p.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding:  EdgeInsets.only(right: 20),
          color: colors.red,
          child:  Icon(CupertinoIcons.delete, color: Color(0xFFFFFFFF)),
        ),
        confirmDismiss: (_) async {
          return await showAppConfirm(
            context,
            title: AppLocalizations.of(context)!.recurrDeletePayment,
            message: AppLocalizations.of(context)!.historyActionCannotUndo,
            destructive: true,
          );
        },
        onDismissed: (_) => store.deleteRecurring(p.id),
        child: GestureDetector(
          onLongPress: _showActions,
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
                              fontSize: 16,
                            ),
                          ),
                           SizedBox(width: 4),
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
                       SizedBox(height: 6),
                      Text(
                        '${cat?.name ?? AppLocalizations.of(context)!.rpNoCategory} · ${p.frequency.label(context)}',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 13,
                        ),
                      ),
                       SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.recurrNextShort(next),
                            style: TextStyle(
                              color: colors.tertiaryLabel,
                              fontSize: 12,
                            ),
                          ),
                          if (!p.isActive)
                            Container(
                              padding:  EdgeInsets.symmetric(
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
                                AppLocalizations.of(context)!.recurrPause,
                                style: TextStyle(
                                  color: colors.tertiaryLabel,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else if (status != null) ...[
                            Pill(status, color: _statusColor()),
                          ],
                          if (p.isSubscription)
                            Pill(
                              AppLocalizations.of(context)!.commonSubscription,
                              color: p.autoRenew ? colors.purple : colors.orange,
                            ),
                          if (p.isSubscription &&
                              p.isActive &&
                              p.cancelDeadline != null)
                            Pill(
                              AppLocalizations.of(context)!.recurrCancelBy(
                                formatDay(p.cancelDeadline!),
                              ),
                              color: colors.orange,
                            ),
                          if (p.remind && p.isActive)
                            Icon(
                              CupertinoIcons.bell,
                              size: 16,
                              color: colors.accent,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                 SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!p.isActive)
                      CupertinoButton(
                        padding:  EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        onPressed: () async {
                          await store.updateRecurring(
                            p.copyWith(isActive: true),
                          );
                        },
                        child:  Text(
                          AppLocalizations.of(context)!.commonResume,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else ...[
                      CupertinoButton(
                        padding:  EdgeInsets.symmetric(horizontal: 6),
                        onPressed: _showActions,
                        child:  Icon(CupertinoIcons.ellipsis, size: 20),
                      ),
                      if (!p.autoPost) ...[
                        CupertinoButton(
                          padding:  EdgeInsets.symmetric(horizontal: 8),
                          onPressed: _pay,
                          child:  Text(
                            AppLocalizations.of(context)!.recurrMarkPaid,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
