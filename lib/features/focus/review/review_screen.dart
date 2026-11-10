import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/task.dart';
import '../../../state/focus_store.dart';
import '../../../../l10n/app_localizations.dart';

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final tasks = store.tasks.where((t) => !t.archived && !t.isDeleted);
    final doneToday = tasks
        .where(
          (t) =>
              t.status == TaskStatus.done &&
              t.completedAt != null &&
              t.completedAt!.isAfter(today),
        )
        .length;
    final overdue = tasks.where((t) {
      final d = t.deadlineAt;
      if (d == null || t.status == TaskStatus.done) return false;
      return d.isBefore(today);
    }).toList();
    final inbox = tasks
        .where(
          (t) =>
              t.deadlineAt == null &&
              t.projectId == null &&
              t.status != TaskStatus.done,
        )
        .toList();
    final dueToday = tasks.where((t) {
      final d = t.deadlineAt;
      if (d == null || t.status == TaskStatus.done) return false;
      return d.year == today.year &&
          d.month == today.month &&
          d.day == today.day;
    }).toList();
    final dueTomorrow = tasks.where((t) {
      final d = t.deadlineAt;
      if (d == null || t.status == TaskStatus.done) return false;
      return d.year == tomorrow.year &&
          d.month == tomorrow.month &&
          d.day == tomorrow.day;
    }).toList();
    final focusMinutes = store.minutesForDay(now);

    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final focusWeek = List.generate(
      7,
      (i) => store.minutesForDay(weekStart.add(Duration(days: i))),
    ).fold<int>(0, (s, v) => s + v);
    final doneWeek = tasks
        .where(
          (t) =>
              t.status == TaskStatus.done &&
              t.completedAt != null &&
              t.completedAt!.isAfter(weekStart),
        )
        .length;
    final recommendations = <String>[];
    if (overdue.isNotEmpty)
      recommendations.add(
        AppLocalizations.of(context)!.rvTipOverdue(overdue.length),
      );
    if (inbox.isNotEmpty)
      recommendations.add(
        AppLocalizations.of(context)!.rvTipInbox(inbox.length),
      );
    if (focusMinutes < 25)
      recommendations.add(
        AppLocalizations.of(context)!.rvTipFocus,
      );
    if (doneToday > 0)
      recommendations.add(
        AppLocalizations.of(context)!.rvTipDone(doneToday),
      );

    return CupertinoPageScaffold(
      navigationBar:  CupertinoNavigationBar(middle: Text(AppLocalizations.of(context)!.rvTitle)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.rvToday,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.rvDoneTasks(doneToday),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                Text(
                  AppLocalizations.of(context)!.rvOverdue(overdue.length),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                Text(
                  AppLocalizations.of(context)!.rvInbox(inbox.length),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                Text(
                  AppLocalizations.of(context)!.rvFocus(formatMinutes(context, focusMinutes)),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              ],
            ),
          ),
          if (overdue.isNotEmpty) ...[
            const SizedBox(height: 12),
            SecondaryButton(
              label: AppLocalizations.of(context)!.rvMoveOverdue,
              icon: CupertinoIcons.forward,
              onPressed: () async {
                for (final t in overdue) {
                  await store.updateTask(
                    t.copyWith(
                      deadlineAt: DateTime(
                        tomorrow.year,
                        tomorrow.month,
                        tomorrow.day,
                        18,
                        0,
                      ),
                    ),
                  );
                }
                if (context.mounted) {
                  await showAppAlert(
                    context,
                    title: AppLocalizations.of(context)!.rvDone,
                    message: AppLocalizations.of(context)!.rvMovedDesc,
                  );
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(
                  AppLocalizations.of(context)!.rvWeek,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.rvWeekFocus(formatMinutes(context, focusWeek)),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                Text(
                  AppLocalizations.of(context)!.rvWeekDone(doneWeek),
                  style: TextStyle(color: colors.secondaryLabel),
                ),
                if (recommendations.isNotEmpty) ...[
                  const SizedBox(height: 8),
                   Text(
                    AppLocalizations.of(context)!.rvRecommendations,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  ...recommendations.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $r',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionLabel(AppLocalizations.of(context)!.rvToday),
          ...dueToday.map((t) => _ReviewTask(task: t)),
          if (dueToday.isEmpty)
            Text(
              AppLocalizations.of(context)!.rvNoTasksToday,
              style: TextStyle(color: colors.secondaryLabel),
            ),
          const SizedBox(height: 12),
          SectionLabel(AppLocalizations.of(context)!.rvEveningRitual),
          ...dueToday
              .take(5)
              .map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.updateTask(
                              t.copyWith(
                                deadlineAt: DateTime(
                                  tomorrow.year,
                                  tomorrow.month,
                                  tomorrow.day,
                                  18,
                                  0,
                                ),
                              ),
                            );
                          },
                          child:  Text(AppLocalizations.of(context)!.rvTomorrow),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            await store.deleteTask(t.id);
                          },
                          child:  Text(AppLocalizations.of(context)!.rvDiscard),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          if (dueToday.isEmpty)
            Text(
              AppLocalizations.of(context)!.rvNothingToSort,
              style: TextStyle(color: colors.secondaryLabel),
            ),
          const SizedBox(height: 12),
          SectionLabel(AppLocalizations.of(context)!.rvTomorrow),
          ...dueTomorrow.map((t) => _ReviewTask(task: t)),
          if (dueTomorrow.isEmpty)
            Text(
              AppLocalizations.of(context)!.rvNothingPlanned,
              style: TextStyle(color: colors.secondaryLabel),
            ),
        ],
      ),
    );
  }
}

class _ReviewTask extends StatelessWidget {
  const _ReviewTask({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (task.deadlineAt != null)
              Text(
                DateFormat('HH:mm').format(task.deadlineAt!),
                style: TextStyle(
                  color: context.colors.secondaryLabel,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
