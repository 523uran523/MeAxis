import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/goal.dart';
import '../../data/models/task.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../focus/tasks/task_detail_screen.dart';
import '../transactions/transaction_form_screen.dart';
import '../../l10n/app_localizations.dart';

/// Global search across both modules: tasks, money movements and goals.
class UnifiedSearchScreen extends StatefulWidget {
  const UnifiedSearchScreen({super.key});

  @override
  State<UnifiedSearchScreen> createState() => _UnifiedSearchScreenState();
}

class _UnifiedSearchScreenState extends State<UnifiedSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusStore>();
    final finance = context.watch<FinanceStore>();
    final q = _query.trim().toLowerCase();

    final tasks = q.isEmpty
        ? <Task>[]
        : focus.tasks
              .where((t) {
                if (t.title.toLowerCase().contains(q)) return true;
                if (t.description.toLowerCase().contains(q)) return true;
                final project = focus.projectById(t.projectId);
                if (project != null && project.name.toLowerCase().contains(q)) {
                  return true;
                }
                final tagIds = focus.taskTagIdsForTask(t.id);
                if (focus.tags.any(
                  (tag) =>
                      tagIds.contains(tag.id) &&
                      tag.name.toLowerCase().contains(q),
                )) {
                  return true;
                }
                if (t.memberId != null) {
                  final members = finance.members;
                  if (members.any(
                    (m) =>
                        m.id == t.memberId && m.name.toLowerCase().contains(q),
                  )) {
                    return true;
                  }
                }
                return false;
              })
              .take(30)
              .toList();

    final transactions = q.isEmpty
        ? <FinanceTransaction>[]
        : finance.transactions
              .where((t) {
                if ((t.note ?? '').toLowerCase().contains(q)) return true;
                final category = t.categoryId == null
                    ? null
                    : finance.categoryById(t.categoryId!);
                if (category != null &&
                    category.name.toLowerCase().contains(q)) {
                  return true;
                }
                final account = finance.accountById(t.accountId);
                if (account != null && account.name.toLowerCase().contains(q)) {
                  return true;
                }
                if (t.memberId != null) {
                  if (finance.members.any(
                    (m) =>
                        m.id == t.memberId && m.name.toLowerCase().contains(q),
                  )) {
                    return true;
                  }
                }
                if (t.type.name.toLowerCase().contains(q)) return true;
                return false;
              })
              .take(30)
              .toList();

    final goals = q.isEmpty
        ? <Goal>[]
        : finance.goals
              .where(
                (g) =>
                    g.title.toLowerCase().contains(q) ||
                    (g.note ?? '').toLowerCase().contains(q),
              )
              .take(20)
              .toList();

    final total = tasks.length + transactions.length + goals.length;

    return CupertinoPageScaffold(
      navigationBar:  CupertinoNavigationBar(middle: Text(AppLocalizations.of(context)!.usSearch)),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: CupertinoSearchTextField(
                controller: _controller,
                autofocus: true,
                placeholder: AppLocalizations.of(context)!.usHint,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: q.isEmpty
                  ? _Hint(
                      icon: CupertinoIcons.search,
                      title: AppLocalizations.of(context)!.usEmptyTitle,
                      subtitle: AppLocalizations.of(context)!.usEmptyDesc,
                    )
                  : total == 0
                  ? _Hint(
                      icon: CupertinoIcons.search,
                      title: AppLocalizations.of(context)!.usNothingFound,
                      subtitle: AppLocalizations.of(context)!.usTryOther,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        if (tasks.isNotEmpty) ...[
                          _SectionHeader(title: AppLocalizations.of(context)!.usTasks, count: tasks.length),
                          ...tasks.map(
                            (t) => _ResultTile(
                              icon: CupertinoIcons.checkmark_square,
                              title: t.title,
                              subtitle: t.description.isEmpty
                                  ? AppLocalizations.of(context)!.usTask
                                  : t.description,
                              onTap: () =>
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>
                                          TaskDetailScreen(taskId: t.id),
                                    ),
                                  ),
                            ),
                          ),
                        ],
                        if (transactions.isNotEmpty) ...[
                          _SectionHeader(
                            title: AppLocalizations.of(context)!.usOperations,
                            count: transactions.length,
                          ),
                          ...transactions.map(
                            (t) => _ResultTile(
                              icon: t.type == TransactionType.income
                                  ? CupertinoIcons.arrow_down_left
                                  : CupertinoIcons.arrow_up_right,
                              title: t.note?.isNotEmpty == true
                                  ? t.note!
                                  : (t.type == TransactionType.income
                                        ? AppLocalizations.of(context)!.usIncome
                                        : AppLocalizations.of(context)!.usExpense),
                              subtitle:
                                  '${DateFormat('d MMM yyyy', 'ru_RU').format(t.date)} · '
                                  '${formatMoney(t.amountMinor)}',
                              onTap: () =>
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    CupertinoPageRoute(
                                      builder: (_) =>
                                          TransactionFormScreen(transaction: t),
                                    ),
                                  ),
                            ),
                          ),
                        ],
                        if (goals.isNotEmpty) ...[
                          _SectionHeader(title: AppLocalizations.of(context)!.usGoals, count: goals.length),
                          ...goals.map(
                            (g) => _ResultTile(
                              icon: CupertinoIcons.flag,
                              title: g.title,
                              subtitle: g.note?.isNotEmpty == true
                                  ? g.note!
                                  : AppLocalizations.of(context)!.usGoal,
                              onTap: () => Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pop(),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(fontSize: 11.5, color: colors.tertiaryLabel),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.secondaryLabel),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: colors.label,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.secondaryLabel,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: colors.tertiaryLabel),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.label,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: colors.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
