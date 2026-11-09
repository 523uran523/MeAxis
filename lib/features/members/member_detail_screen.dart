import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/budget.dart';
import '../../data/models/money_visibility.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/settings_controller.dart';
import 'member_form_screen.dart';
import '../../l10n/app_localizations.dart';

/// Карточка участника: траты за месяц, открытые задачи, личные счета.
///
/// Только чтение и вход в форму редактирования — новых данных не создаёт.
class MemberDetailScreen extends StatelessWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceStore>();
    final focus = context.watch<FocusStore>();
    final settings = context.watch<SettingsController>();
    final colors = context.colors;

    final member = [
      ...finance.members,
      ...finance.archivedMembers,
    ].where((m) => m.id == memberId).firstOrNull;
    if (member == null) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar: CupertinoNavigationBar(
          middle:  Text(AppLocalizations.of(context)!.debtsMember),
          backgroundColor: colors.bar,
        ),
        child:  SafeArea(
          child: Center(child: Text(AppLocalizations.of(context)!.mdNotFound)),
        ),
      );
    }

    final now = DateTime.now();
    final monthSpent = finance.transactionsForMonth(now).where(
      (t) => t.type == TransactionType.expense && t.memberId == memberId,
    );
    final spentMinor = monthSpent.fold<int>(0, (s, t) => s + t.amountMinor);
    final recent = (finance.transactions
        .where((t) => t.memberId == memberId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date)))
        .take(8)
        .toList();
    final openTasks = focus.tasks
        .where(
          (t) =>
              t.memberId == memberId &&
              t.status != TaskStatus.done &&
              !t.archived,
        )
        .toList();
    final accounts = finance.accounts
        .where((a) => !a.isArchived && a.ownerMemberId == memberId)
        .toList();
    final isMe = settings.activeMemberId == memberId;
    final monthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    // Карманные = личный месячный лимит участника (бюджет без категории).
    final pocket = finance.budgets
        .where(
          (b) =>
              b.ownerMemberId == memberId &&
              b.period == 'month' &&
              b.periodKey == monthKey,
        )
        .fold<int>(0, (s, b) => s + b.limitAmountMinor);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(member.name),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => MemberFormScreen(member: member),
              fullscreenDialog: true,
            ),
          ),
          child: const Icon(CupertinoIcons.pencil),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxxl,
              ),
              children: [
                AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Color(member.color),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          member.name.characters.first.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.name,
                              style: TextStyle(
                                color: colors.label,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              member.isChild ? AppLocalizations.of(context)!.mdChild : AppLocalizations.of(context)!.mdAdult,
                              style: TextStyle(
                                color: colors.secondaryLabel,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isMe)  Pill(AppLocalizations.of(context)!.mdThisIsMe),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.mdSpentThisMonth,
                        style: TextStyle(color: colors.secondaryLabel),
                      ),
                      Text(
                        formatMoney(spentMinor),
                        style: TextStyle(
                          color: colors.label,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _PocketSection(
                  memberName: member.name,
                  memberId: memberId,
                  limitMinor: pocket,
                  spentMinor: spentMinor,
                ),
                if (accounts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.mdPersonalAccounts,
                    margin: EdgeInsets.zero,
                    children: [
                      for (final account in accounts)
                        AppListTile(
                          title: account.name,
                          info: formatMoney(
                            account.balanceMinor,
                            currency: account.currency,
                          ),
                          showChevron: false,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.mdOpenTasks(openTasks.length),
                  margin: EdgeInsets.zero,
                  children: [
                    if (openTasks.isEmpty)
                       AppListTile(
                        title: AppLocalizations.of(context)!.mdNoTasks,
                        showChevron: false,
                      )
                    else
                      for (final task in openTasks.take(8))
                        AppListTile(
                          title: task.title,
                          showChevron: false,
                        ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.mdRecentOps,
                  margin: EdgeInsets.zero,
                  children: [
                    if (recent.isEmpty)
                       AppListTile(
                        title: AppLocalizations.of(context)!.mdNoOps,
                        showChevron: false,
                      )
                    else
                      for (final t in recent)
                        AppListTile(
                          title: t.note?.isNotEmpty == true
                              ? t.note!
                              : (finance.categoryById(t.categoryId ?? '')?.name ??
                                    AppLocalizations.of(context)!.mdOperation),
                          subtitle: formatDay(t.date),
                          info: formatMoney(t.amountMinor),
                          showChevron: false,
                        ),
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

/// Карманные: личный месячный лимит участника и разовое начисление.
///
/// Лимит — это обычный бюджет с `ownerMemberId` (без категории), поэтому
/// прогресс считается существующим механизмом бюджетов. Начисление — доход
/// на счёт с `memberId`, чтобы сумма попала в личные деньги участника.
class _PocketSection extends StatelessWidget {
  const _PocketSection({
    required this.memberName,
    required this.memberId,
    required this.limitMinor,
    required this.spentMinor,
  });

  final String memberName;
  final String memberId;
  final int limitMinor;
  final int spentMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final leftMinor = limitMinor - spentMinor;
    return AppSection(
      title: AppLocalizations.of(context)!.mdPocketMoney,
      margin: EdgeInsets.zero,
      footer: limitMinor <= 0
          ? AppLocalizations.of(context)!.mdSetLimitDesc
          : leftMinor >= 0
          ? AppLocalizations.of(context)!.mdLeftOf(formatMoney(leftMinor), formatMoney(limitMinor))
          : AppLocalizations.of(context)!.mdOverspent(formatMoney(-leftMinor)),
      children: [
        AppListTile(
          title: AppLocalizations.of(context)!.mdMonthlyLimit,
          icon: CupertinoIcons.creditcard,
          iconColor: colors.accent,
          info: limitMinor <= 0 ? AppLocalizations.of(context)!.mdNotSet : formatMoney(limitMinor),
          onTap: () => _editLimit(context),
        ),
        AppListTile(
          title: AppLocalizations.of(context)!.mdAccrue,
          subtitle: AppLocalizations.of(context)!.mdAccrueDesc,
          icon: CupertinoIcons.plus_circle,
          iconColor: colors.green,
          onTap: () => _topUp(context),
        ),
      ],
    );
  }

  Future<String?> _askAmount(BuildContext context, String placeholder) async {
    final controller = TextEditingController();
    final text = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(placeholder),
        content: CupertinoTextField(
          controller: controller,
          placeholder: AppLocalizations.of(context)!.mdAmount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          CupertinoDialogAction(
            child:  Text(AppLocalizations.of(context)!.mdCancel),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child:  Text(AppLocalizations.of(context)!.mdOk),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    return text;
  }

  Future<void> _editLimit(BuildContext context) async {
    final store = context.read<FinanceStore>();
    final text = await _askAmount(context, AppLocalizations.of(context)!.mdPocketForMonth);
    if (text == null || !context.mounted) return;
    final limit = parseMoneyToMinor(text);
    if (limit < 0) return;
    final now = DateTime.now();
    final monthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final existing =
        store.budgets
            .where(
              (b) =>
                  b.ownerMemberId == memberId &&
                  b.categoryId == null &&
                  b.period == 'month' &&
                  b.periodKey == monthKey,
            )
            .firstOrNull;
    final budget = Budget(
      id: existing?.id ?? newId(),
      categoryId: null,
      period: 'month',
      periodKey: monthKey,
      limitAmountMinor: limit,
      ownerMemberId: memberId,
      visibility: existing?.visibility ?? MoneyVisibility.personal,
      rollover: existing?.rollover ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    if (existing == null) {
      await store.addBudget(budget);
    } else {
      await store.updateBudget(budget);
    }
  }

  Future<void> _topUp(BuildContext context) async {
    final store = context.read<FinanceStore>();
    final text = await _askAmount(context, AppLocalizations.of(context)!.mdAccrueTo(memberName));
    if (text == null || !context.mounted) return;
    final amount = parseMoneyToMinor(text);
    if (amount <= 0) return;
    final accounts = store.activeAccounts;
    if (accounts.isEmpty) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.mdNoAccount,
        message: AppLocalizations.of(context)!.mdCreateAccountFirst,
      );
      return;
    }
    final account =
        accounts.where((a) => a.ownerMemberId == memberId).firstOrNull ??
        accounts.first;
    final now = DateTime.now();
    await store.addTransaction(
      FinanceTransaction(
        id: newId(),
        type: TransactionType.income,
        amountMinor: amount,
        accountId: account.id,
        memberId: memberId,
        date: now,
        note: AppLocalizations.of(context)!.mdPocketTitle(memberName),
        tags: const ['pocket'],
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}
