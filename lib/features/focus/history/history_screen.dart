import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/licensing/license_service.dart';
import '../../../data/models/focus_session.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import '../../licensing/paywall_screen.dart';
import '../settings/settings_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final sessions = Limits.historyWindow(
      context,
      store.sessions,
      (s) => s.startedAt,
    );
    final licensed = context.watch<LicenseService>().isPremium;
    final trimmed = store.sessions.length - sessions.length;

    final groups = <DateTime, List<FocusSession>>{};
    for (final s in sessions) {
      final day =
          DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day);
      groups.putIfAbsent(day, () => []).add(s);
    }
    final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('История'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const SettingsScreen()),
          ),
          child: const Icon(CupertinoIcons.gear),
        ),
      ),
      child: sessions.isEmpty
          ? EmptyState(
              title: 'Пока нет сессий',
              message: 'Запустите таймер на вкладке «Сегодня».',
              art: Icon(CupertinoIcons.timer,
                  size: 48, color: colors.tertiaryLabel),
            )
          : trimmed > 0 && !licensed
              ? Column(
                  children: [
                    _HistoryLimitBanner(hidden: trimmed),
                    Expanded(
                      child: _HistoryList(
                        groups: groups,
                        sortedDays: sortedDays,
                        store: store,
                      ),
                    ),
                  ],
                )
              : _HistoryList(
                  groups: groups,
                  sortedDays: sortedDays,
                  store: store,
                ),
    );
  }
}

class _HistoryLimitBanner extends StatelessWidget {
  const _HistoryLimitBanner({required this.hidden});

  final int hidden;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final license = context.watch<LicenseService>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: AppCard(
        child: Row(
          children: [
            Icon(CupertinoIcons.lock, size: 18, color: colors.secondaryLabel),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Скрыто $hidden сессий старше 30 дней. '
                'Premium открывает всю историю.',
                style: TextStyle(fontSize: 12.5, color: colors.secondaryLabel),
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                CupertinoPageRoute(
                  builder: (_) => PaywallScreen(service: license),
                ),
              ),
              child: const Text('Premium'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.groups,
    required this.sortedDays,
    required this.store,
  });

  final Map<DateTime, List<FocusSession>> groups;
  final List<DateTime> sortedDays;
  final FocusStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: sortedDays.length,
              itemBuilder: (context, dayIndex) {
                final day = sortedDays[dayIndex];
                final list = groups[day]!;
                final dayMinutes =
                    list.fold<int>(0, (sum, s) => sum + s.durationMinutes);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Row(
                        children: [
                          Text(formatFullDate(day),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 15)),
                          const Spacer(),
                          Text(formatMinutes(dayMinutes),
                              style: TextStyle(
                                  color: colors.secondaryLabel, fontSize: 13)),
                        ],
                      ),
                    ),
                    ...list.map((session) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Dismissible(
                            key: ValueKey(session.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              decoration: BoxDecoration(
                                color: colors.red.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child:
                                  Icon(CupertinoIcons.delete, color: colors.red),
                            ),
                            confirmDismiss: (_) async {
                              return await showAppConfirm(
                                context,
                                title: 'Удалить сессию?',
                                message: 'Действие нельзя отменить.',
                                destructive: true,
                                confirmLabel: 'Удалить',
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
                                          session.title ?? 'Фокус',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16),
                                        ),
                                      ),
                                      Text(
                                        formatMinutes(session.durationMinutes),
                                        style: TextStyle(
                                            color: colors.accent,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${DateFormat('HH:mm').format(session.startedAt)}'
                                    '${session.tag != null ? ' • ${session.tag}' : ''}'
                                    '${session.taskId == null ? '' : (store.taskById(session.taskId!) != null ? ' • ${store.taskById(session.taskId!)!.title}' : '')}',
                                    style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 13),
                                  ),
                                  if ((session.note ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      session.note!,
                                      style: TextStyle(
                                          color: colors.secondaryLabel,
                                          fontSize: 13,
                                          height: 1.25),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        )),
                  ],
                );
              },
            );
  }
}