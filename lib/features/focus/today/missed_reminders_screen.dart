import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/task_reminder_service.dart';
import '../../../data/models/task.dart';
import '../../../data/models/task_reminder.dart';
import '../../../state/focus_store.dart';
import '../settings/reminder_diagnostics_screen.dart';
import '../tasks/task_detail_screen.dart';
import '../../../l10n/app_localizations.dart';

class MissedRemindersScreen extends StatelessWidget {
  const MissedRemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();
    final colors = context.colors;
    final missed = _missedReminders(store);
    return CupertinoPageScaffold(
      navigationBar:  CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.mrTitle),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            AppCard(
              child: Text(
                missed.isEmpty
                    ? AppLocalizations.of(context)!.mrEmpty
                    : 'Найдено ${missed.length}: эти напоминания уже прошли. '
                          'Их можно отложить, перенести или удалить.',
                style: TextStyle(color: colors.secondaryLabel),
              ),
            ),
            if (missed.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: AppLocalizations.of(context)!.mrSnoozeAll,
                      icon: CupertinoIcons.bell,
                      onPressed: () async {
                        for (final item in missed) {
                          await store.snoozeReminder(
                            item.reminder.id,
                            const Duration(minutes: 10),
                          );
                          await TaskReminderService.scheduleAll(store);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SecondaryButton(
                      label: AppLocalizations.of(context)!.mrDeleteAll,
                      icon: CupertinoIcons.delete,
                      onPressed: () async {
                        final confirmed = await showAppConfirm(
                          context,
                          title: AppLocalizations.of(context)!.mrDeleteQ,
                          message: AppLocalizations.of(context)!.mrDeleteDesc,
                          confirmLabel: AppLocalizations.of(context)!.mrDelete,
                          destructive: true,
                        );
                        if (!confirmed) return;
                        for (final item in missed) {
                          await store.deleteTaskReminder(item.reminder.id);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
               SectionLabel(AppLocalizations.of(context)!.mrList),
              ...missed.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.task.title ?? AppLocalizations.of(context)!.mrTaskDeleted,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.label,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)!.mrWas(DateFormat('d MMM, HH:mm', 'ru').format(item.when)),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.secondaryLabel,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SmallAction(
                              label: AppLocalizations.of(context)!.mrOpen,
                              icon: CupertinoIcons.arrow_right,
                              onPressed: () =>
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    CupertinoPageRoute(
                                      builder: (_) => TaskDetailScreen(
                                        taskId: item.task.id,
                                      ),
                                    ),
                                  ),
                            ),
                            _SmallAction(
                              label: AppLocalizations.of(context)!.mrSnooze10,
                              icon: CupertinoIcons.time,
                              onPressed: () async {
                                await store.snoozeReminder(
                                  item.reminder.id,
                                  const Duration(minutes: 10),
                                );
                                await TaskReminderService.scheduleAll(store);
                              },
                            ),
                            _SmallAction(
                              label: AppLocalizations.of(context)!.mrSnooze30,
                              icon: CupertinoIcons.time,
                              onPressed: () async {
                                await store.snoozeReminder(
                                  item.reminder.id,
                                  const Duration(minutes: 30),
                                );
                                await TaskReminderService.scheduleAll(store);
                              },
                            ),
                            _SmallAction(
                              label: AppLocalizations.of(context)!.mrDelete,
                              icon: CupertinoIcons.delete,
                              onPressed: () =>
                                  store.deleteTaskReminder(item.reminder.id),
                              destructive: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SecondaryButton(
              label: AppLocalizations.of(context)!.mrDiagnostics,
              icon: CupertinoIcons.wrench,
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                CupertinoPageRoute(
                  builder: (_) => const ReminderDiagnosticsScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<_MissedReminder> _missedReminders(FocusStore store) {
    final now = DateTime.now();
    final result = <_MissedReminder>[];
    for (final reminder in store.taskReminders) {
      final task = store.taskById(reminder.taskId);
      if (task == null || task.isDeleted || task.status == TaskStatus.done)
        continue;
      final when = reminder.snoozedUntil ?? reminder.triggerAt;
      if (when.isBefore(now)) {
        result.add(_MissedReminder(reminder: reminder, task: task, when: when));
      }
    }
    result.sort((a, b) => a.when.compareTo(b.when));
    return result;
  }
}

class _MissedReminder {
  const _MissedReminder({
    required this.reminder,
    required this.task,
    required this.when,
  });

  final TaskReminder reminder;
  final Task task;
  final DateTime when;
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.label,
    required this.icon,
    this.onPressed,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = destructive ? colors.red : colors.accent;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colors.cardElevated,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: tint),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: tint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
