import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/goal.dart';
import '../../core/utils/app_utils.dart';
import '../goals/goal_form_screen.dart';
import '../../state/finance_store.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.goalsAndSavingsTitle),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) =>  GoalFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:  BoxConstraints(maxWidth: 800),
            child: store.goals.isEmpty
                ? Center(
                    child: EmptyState(
                      title: AppLocalizations.of(context)!.noGoalsYet,
                      message: AppLocalizations.of(context)!.addGoalGeneric,
                      tip: AppLocalizations.of(context)!.goalsHelpSave,
                      actions: [
                        PrimaryButton(
                          label: AppLocalizations.of(context)!.commonCreateAction,
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) =>  GoalFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding:  EdgeInsets.all(16),
                    itemCount: store.goals.length,
                    itemBuilder: (context, i) {
                      final g = store.goals[i];
                      return Padding(
                        padding:  EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => GoalFormScreen(goal: g),
                              fullscreenDialog: true,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      g.title,
                                      style: TextStyle(
                                        color: colors.label,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    minimumSize:  Size(32, 32),
                                    onPressed: () =>
                                        _showGoalActions(context, store, g),
                                    child: Icon(
                                      CupertinoIcons.ellipsis,
                                      size: 18,
                                      color: colors.tertiaryLabel,
                                      semanticLabel: AppLocalizations.of(context)!.actionsWithGoal,
                                    ),
                                  ),
                                  Text(
                                    '${formatMoney(g.currentMinor)} / ${formatMoney(g.targetMinor)}',
                                    style: TextStyle(
                                      color: colors.secondaryLabel,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                               SizedBox(height: 6),
                              Builder(
                                builder: (_) {
                                  final parts = <String>[];
                                  if (g.accountId != null) {
                                    final accs = store.accounts
                                        .where((a) => a.id == g.accountId)
                                        .toList();
                                    if (accs.isNotEmpty) {
                                      parts.add(accs.first.name);
                                    }
                                  }
                                  if (g.note != null &&
                                      g.note!.trim().isNotEmpty) {
                                    parts.add(g.note!.trim());
                                  }
                                  if (parts.isEmpty) {
                                    return  SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding:  EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      parts.join(' · '),
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 11,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                },
                              ),
                              ProgressBar(
                                value: g.progress,
                                semanticLabel: 'Прогресс цели ${g.title}',
                              ),
                              if (g.monthlyContributionMinor > 0) ...[
                                Padding(
                                  padding:  EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Взнос в месяц: ${formatMoney(g.monthlyContributionMinor)}',
                                    style: TextStyle(
                                      color: colors.secondaryLabel,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                if (!g.isDone)
                                  Padding(
                                    padding:  EdgeInsets.only(top: 2),
                                    child: Text(
                                      'Прогноз: ${_forecastMonths(g)} мес.',
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                              ],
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

/// Действия с целью: удаление было реализовано в сторе, но недоступно из UI.
Future<void> _showGoalActions(
  BuildContext context,
  FinanceStore store,
  Goal goal,
) async {
  final choice = await showAppActionSheet<String>(
    context,
    title: goal.title,
    options:  <String>['edit', 'delete'],
    labelOf: (value) => value == 'edit' ? AppLocalizations.of(context)!.commonEdit : AppLocalizations.of(context)!.commonDeleteCap,
  );
  if (!context.mounted) return;
  switch (choice) {
    case 'edit':
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => GoalFormScreen(goal: goal),
          fullscreenDialog: true,
        ),
      );
    case 'delete':
      final ok = await showAppConfirm(
        context,
        title: AppLocalizations.of(context)!.deleteGoalQuestion,
        message: '«${goal.title}» больше не будет учитываться в накоплениях.',
        destructive: true,
      );
      if (!ok) return;
      await store.deleteGoal(goal.id);
  }
}

int _forecastMonths(Goal g) {  final remaining = g.targetMinor - g.currentMinor;
  if (remaining <= 0) return 0;
  if (g.monthlyContributionMinor <= 0) return 0;
  return (remaining + g.monthlyContributionMinor - 1) ~/
      g.monthlyContributionMinor;
}
