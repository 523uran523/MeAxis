import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/focus_session.dart';
import '../../../state/focus_store.dart';

class HistoryScreen extends StatelessWidget {
   HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final sessions = store.sessions;

    final groups = <DateTime, List<FocusSession>>{};
    for (final s in sessions) {
      final day = DateTime(
        s.startedAt.year,
        s.startedAt.month,
        s.startedAt.day,
      );
      groups.putIfAbsent(day, () => []).add(s);
    }
    final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle:  Text(AppLocalizations.of(context)!.historyTitle)),
      child: sessions.isEmpty
          ? EmptyState(
              title: AppLocalizations.of(context)!.historyNoSessions,
              message: AppLocalizations.of(context)!.historyStartTimerToday,
              art: Icon(
                CupertinoIcons.timer,
                size: 48,
                color: colors.tertiaryLabel,
              ),
            )
          : ListView.builder(
              padding:  EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: sortedDays.length,
              itemBuilder: (context, dayIndex) {
                final day = sortedDays[dayIndex];
                final list = groups[day]!;
                final dayMinutes = list.fold<int>(
                  0,
                  (sum, s) => sum + s.durationMinutes,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:  EdgeInsets.only(top: 8, bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            formatFullDate(day),
                            style:  TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                           Spacer(),
                          Text(
                            formatMinutes(dayMinutes),
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...list.map(
                      (session) => Padding(
                        padding:  EdgeInsets.only(bottom: 8),
                        child: Dismissible(
                          key: ValueKey(session.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding:  EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              color: colors.red.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              CupertinoIcons.delete,
                              color: colors.red,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            return await showAppConfirm(
                              context,
                              title: AppLocalizations.of(context)!.historyDeleteSession,
                              message: AppLocalizations.of(context)!.historyActionCannotUndo,
                              destructive: true,
                              confirmLabel: AppLocalizations.of(context)!.commonDeleteCap,
                            );
                          },
                          onDismissed: (_) => context
                              .read<FocusStore>()
                              .deleteSession(session.id),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        session.title ?? AppLocalizations.of(context)!.tabFocus,
                                        style:  TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      formatMinutes(session.durationMinutes),
                                      style: TextStyle(
                                        color: colors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                 SizedBox(height: 4),
                                Text(
                                  '${DateFormat('HH:mm').format(session.startedAt)}'
                                  '${session.tag != null ? ' • ${session.tag}' : ''}'
                                  '${session.taskId == null ? '' : (store.taskById(session.taskId!) != null ? ' • ${store.taskById(session.taskId!)!.title}' : '')}',
                                  style: TextStyle(
                                    color: colors.secondaryLabel,
                                    fontSize: 13,
                                  ),
                                ),
                                if ((session.note ?? '').isNotEmpty) ...[
                                   SizedBox(height: 6),
                                  Text(
                                    session.note!,
                                    style: TextStyle(
                                      color: colors.secondaryLabel,
                                      fontSize: 13,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
