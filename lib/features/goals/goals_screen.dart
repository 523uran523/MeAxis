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
        middle: const Text('Цели и накопления'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const GoalFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: store.goals.isEmpty
                ? Center(
                    child: EmptyState(
                      title: 'Нет целей',
                      message: 'Добавьте цель накопления',
                      tip: 'Цели помогают накопить.',
                      actions: [
                        PrimaryButton(
                          label: 'Создать',
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const GoalFormScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: store.goals.length,
                    itemBuilder: (context, i) {
                      final g = store.goals[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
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
                                    minimumSize: const Size(32, 32),
                                    onPressed: () =>
                                        _showGoalActions(context, store, g),
                                    child: Icon(
                                      CupertinoIcons.ellipsis,
                                      size: 18,
                                      color: colors.tertiaryLabel,
                                      semanticLabel: 'Действия с целью',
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
                              const SizedBox(height: 6),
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
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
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
                                  padding: const EdgeInsets.only(top: 6),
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
                                    padding: const EdgeInsets.only(top: 2),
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
    options: const <String>['edit', 'delete'],
    labelOf: (value) => value == 'edit' ? 'Изменить' : 'Удалить',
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
        title: 'Удалить цель?',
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
