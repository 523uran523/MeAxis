import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../finance/quick_entry/quick_entry_screen.dart';
import '../focus/tasks/tasks_screen.dart';
import 'financial_tasks_screen.dart';
import 'unified_search_screen.dart';
import '../focus/today/today_screen.dart';
import '../transactions/transactions_screen.dart';

class CommandPaletteAction {
  final String title;
  final String subtitle;
  final IconData icon;
  final Future<void> Function(BuildContext context) run;

  const CommandPaletteAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.run,
  });
}

class CommandPalette {
  static List<CommandPaletteAction> actions(BuildContext context) {
    final finance = context.read<FinanceStore>();
    final focus = context.read<FocusStore>();
    return <CommandPaletteAction>[
      CommandPaletteAction(
        title: 'Быстрый поиск',
        subtitle: 'Задачи, операции, цели',
        icon: CupertinoIcons.search,
        run: (ctx) async {
          Navigator.of(ctx, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const UnifiedSearchScreen()),
          );
        },
      ),
      CommandPaletteAction(
        title: 'Новая задача',
        subtitle: 'Добавить за секунду',
        icon: CupertinoIcons.add,
        run: (ctx) async {
          Navigator.of(ctx, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const TasksScreen()),
          );
        },
      ),
      CommandPaletteAction(
        title: 'Добавить расход',
        subtitle: 'Сумма и категория',
        icon: CupertinoIcons.money_dollar_circle,
        run: (ctx) async {
          showCupertinoModalPopup<void>(
            context: ctx,
            builder: (_) => QuickEntrySheet(),
          );
        },
      ),
      CommandPaletteAction(
        title: 'Операции',
        subtitle: 'История транзакций',
        icon: CupertinoIcons.list_bullet,
        run: (ctx) async {
          Navigator.of(ctx, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const TransactionsScreen()),
          );
        },
      ),
      CommandPaletteAction(
        title: 'Бюджет задач',
        subtitle: 'Связь денег и задач',
        icon: CupertinoIcons.briefcase,
        run: (ctx) async {
          Navigator.of(ctx, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const FinancialTasksScreen()),
          );
        },
      ),
    ];
  }

  static Future<void> show(BuildContext context) async {
    final paletteActions = actions(context);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        return CupertinoActionSheet(
          title: const Text('Быстрые действия'),
          message: const Text('Выберите команду'),
          actions: [
            for (final action in paletteActions)
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  action.run(context);
                },
                child: Row(
                  children: [
                    Icon(action.icon, size: 18, color: context.colors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(action.title, style: const TextStyle(fontSize: 15)),
                          Text(
                            action.subtitle,
                            style: TextStyle(
                                fontSize: 11.5,
                                color: context.colors.secondaryLabel),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            isDestructiveAction: true,
            child: const Text('Отмена'),
          ),
        );
      },
    );
  }
}
