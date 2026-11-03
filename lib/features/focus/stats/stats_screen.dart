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

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final now = DateTime.now();
    final today = store.minutesForDay(now);
    final weekMinutes = List.generate(7, (i) {
      final day = now.subtract(Duration(days: i));
      return store.minutesForDay(day);
    }).fold<int>(0, (s, v) => s + v);
    final weekGoal = store.goalFor('week');
    final weekProgress = weekGoal > 0
        ? (weekMinutes / weekGoal).clamp(0.0, 1.0)
        : 0.0;
    final streak = store.streakDays();
    final tags = store.topTags();
    final maxTag = tags.isEmpty
        ? 1
        : tags.values.reduce((a, b) => a > b ? a : b);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Статистика и история'),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Stats section (П. 22: Добавить Play кнопку)
          // Stat tiles
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Сегодня',
                  value: formatMinutes(today),
                  icon: CupertinoIcons.timer,
                  tint: colors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'За неделю',
                  value: formatMinutes(weekMinutes),
                  icon: CupertinoIcons.calendar,
                  tint: colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Серия',
                  value: '$streak',
                  unit: 'дней подряд',
                  icon: CupertinoIcons.flame_fill,
                  tint: colors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Сессий',
                  value: '${store.sessions.length}',
                  unit: 'всего',
                  icon: CupertinoIcons.checkmark_circle,
                  tint: colors.purple,
                ),
              ),
            ],
          ),
          // Play button for quick focus session (П. 22)
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Старт фокуса',
            icon: CupertinoIcons.play_fill,
            onPressed: () {
              Navigator.of(
                context,
                rootNavigator: true,
              ).pop(); // go back to today
            },
          ),
          const SizedBox(height: 16),
          // Weekly goal
          SectionLabel('Недельная цель'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Сессий всего')),
                    Text(
                      '${store.sessions.length}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (weekGoal > 0) ...[
                  const SizedBox(height: 8),
                  _ProgressBar(
                    value: weekProgress,
                    backgroundColor: colors.separator,
                    semanticLabel: 'Прогресс к недельной цели',
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${(weekProgress * 100).toInt()}% от цели',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Tags
          if (tags.isNotEmpty) ...[
            SectionLabel('Топ тегов'),
            ...tags.entries.map((e) {
              final pct = e.value / maxTag;
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(e.key)),
                      SizedBox(
                        width: 110,
                        height: 6,
                        child: _ProgressBar(
                          value: pct,
                          backgroundColor: colors.separator,
                        ),
                      ),
                      Text('${e.value}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              );
            }),
            const SizedBox(height: 16),
          ],
          // History section (П. 31-32)
          SectionLabel('История сессий'),
          _HistoryContent(store: store),
        ],
      ),
    );
  }
}

class _StatsContent extends StatelessWidget {
  const _StatsContent({
    required this.colors,
    required this.store,
    required this.today,
    required this.weekMinutes,
    required this.weekGoal,
    required this.weekProgress,
    required this.streak,
    required this.tags,
    required this.maxTag,
  });

  final AppColors colors;
  final FocusStore store;
  final int today;
  final int weekMinutes;
  final int weekGoal;
  final double weekProgress;
  final int streak;
  final Map<String, int> tags;
  final int maxTag;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Сегодня',
                value: formatMinutes(today),
                icon: CupertinoIcons.timer,
                tint: colors.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(
                label: 'За неделю',
                value: formatMinutes(weekMinutes),
                icon: CupertinoIcons.calendar,
                tint: colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Серия',
                value: '$streak',
                unit: 'дней подряд',
                icon: CupertinoIcons.flame_fill,
                tint: colors.orange,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(
                label: 'Сессий',
                value: '${store.sessions.length}',
                unit: 'всего',
                icon: CupertinoIcons.checkmark_circle,
                tint: colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionLabel('Недельная цель'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Сессий всего')),
                  Text(
                    '${store.sessions.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (weekGoal > 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: CupertinoSlider(
                        value: weekMinutes.toDouble(),
                        min: 0,
                        max: weekGoal.toDouble(),
                        divisions: weekGoal,
                        onChanged: null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${weekMinutes ~/ 60} ч ${weekMinutes % 60} мин / '
                      '${weekGoal ~/ 60} ч ${weekGoal % 60} мин',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ProgressBar(
                  value: weekProgress,
                  backgroundColor: colors.separator,
                  semanticLabel: 'Прогресс к недельной цели',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${(weekProgress * 100).toInt()}% от цели',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (tags.isNotEmpty) ...[
          SectionLabel('Топ тегов'),
          ...tags.entries.map((e) {
            final pct = e.value / maxTag;
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(e.key)),
                    SizedBox(
                      width: 110,
                      height: 6,
                      child: _ProgressBar(
                        value: pct,
                        backgroundColor: colors.separator,
                      ),
                    ),
                    Text('${e.value}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
              ],
            );
          }),
        ],
      ],
    );
  }
}

class _HistoryContent extends StatefulWidget {
  const _HistoryContent({required this.store});

  final FocusStore store;

  @override
  State<_HistoryContent> createState() => _HistoryContentState();
}

class _HistoryContentState extends State<_HistoryContent> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = widget.store;
    final sessions = Limits.historyWindow(
      context,
      store.sessions,
      (s) => s.startedAt,
    );
    final licensed = context.watch<LicenseService>().isPremium;
    final trimmed = store.sessions.length - sessions.length;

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

    return sessions.isEmpty
        ? EmptyState(
            title: 'Пока нет сессий',
            message: 'Запустите таймер на вкладке «Сегодня».',
            art: Icon(
              CupertinoIcons.timer,
              size: 48,
              color: colors.tertiaryLabel,
            ),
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
                  onDelete: () => setState(() {}),
                ),
              ),
            ],
          )
        : _HistoryList(
            groups: groups,
            sortedDays: sortedDays,
            store: store,
            onDelete: () => setState(() {}),
          );
  }
}

class _HistoryLimitBanner extends StatelessWidget {
  const _HistoryLimitBanner({required this.hidden});

  final int hidden;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
                  builder: (_) =>
                      PaywallScreen(service: context.read<LicenseService>()),
                ),
              ),
              child: const Text('Премиум'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends StatefulWidget {
  const _HistoryList({
    required this.groups,
    required this.sortedDays,
    required this.store,
    required this.onDelete,
  });

  final Map<DateTime, List<FocusSession>> groups;
  final List<DateTime> sortedDays;
  final FocusStore store;
  final VoidCallback onDelete;

  @override
  State<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<_HistoryList> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: widget.sortedDays.length,
      itemBuilder: (context, dayIdx) {
        final day = widget.sortedDays[dayIdx];
        final sessions = widget.groups[day]!
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        final label = DateFormat('dd.MM, EEEE', 'ru_RU').format(day);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.clock,
                    size: 16,
                    color: colors.tertiaryLabel,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.secondaryLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ...sessions.map((session) {
              return Dismissible(
                key: ValueKey(session.id),
                background: Container(
                  color: colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(
                    CupertinoIcons.delete,
                    color: CupertinoColors.white,
                  ),
                ),
                onDismissed: (_) async {
                  await widget.store.deleteSession(session.id);
                  if (!mounted) return;
                  widget.onDelete();
                },
                child: CupertinoListTile(
                  leading: ClipOval(
                    child: Container(
                      width: 32,
                      height: 32,
                      color: colors.accent.withValues(alpha: 0.12),
                      alignment: Alignment.center,
                      child: Icon(
                        CupertinoIcons.timer,
                        size: 16,
                        color: colors.accent,
                      ),
                    ),
                  ),
                  title: Text(
                    session.title ?? 'Фокус',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    '${DateFormat('HH:mm').format(session.startedAt)}'
                    '${session.tag != null ? ' • ${session.tag}' : ''}'
                    '${session.taskId == null ? '' : (widget.store.taskById(session.taskId!) != null ? ' • ${widget.store.taskById(session.taskId!)!.title}' : '')}',
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 13,
                    ),
                  ),
                  trailing: Text(
                    '${session.durationMinutes ~/ 60} ч ${session.durationMinutes % 60} мин',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );
            }),
            if (dayIdx == widget.sortedDays.length - 1)
              const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.value,
    required this.backgroundColor,
    this.semanticLabel,
  });

  final double value;
  final Color backgroundColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Stack(
          children: [
            Container(color: backgroundColor),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: Container(color: context.colors.accent),
            ),
          ],
        ),
      ),
    );
    if (semanticLabel == null) return bar;
    return Semantics(
      label: semanticLabel,
      value: '${(value.clamp(0.0, 1.0) * 100).round()}%',
      child: bar,
    );
  }
}
