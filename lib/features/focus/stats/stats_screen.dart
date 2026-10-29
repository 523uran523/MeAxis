import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/utils/app_utils.dart';
import '../../../state/focus_store.dart';
import '../settings/settings_screen.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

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
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Итоги'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context, rootNavigator: true).push(
            CupertinoPageRoute(builder: (_) => const SettingsScreen()),
          ),
          child: const Icon(CupertinoIcons.gear),
        ),
      ),
      child: ListView(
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
                    Text('Прогресс',
                        style: TextStyle(color: colors.secondaryLabel)),
                    const Spacer(),
                    Text('$weekMinutes / $weekGoal мин',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 8),
                ProgressBar(value: weekProgress),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionLabel('Время по задачам'),
          AppCard(
            child: Builder(builder: (context) {
              final ranked = store.tasks
                  .where((t) => !t.archived)
                  .map((t) => MapEntry(t, store.minutesForTask(t.id)))
                  .where((e) => e.value > 0)
                  .toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final top = ranked.take(5).toList();
              if (top.isEmpty) {
                return Text('Нет данных',
                    style: TextStyle(color: colors.secondaryLabel));
              }
              return Column(
                children: top.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(e.key.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        Text(formatMinutes(e.value),
                            style: TextStyle(
                                color: colors.accent, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  );
                }).toList(),
              );
            }),
          ),
          const SizedBox(height: 16),
          SectionLabel('Топ тегов'),
          AppCard(
            child: tags.isEmpty
                ? Text('Нет данных', style: TextStyle(color: colors.secondaryLabel))
                : Column(
                    children: tags.entries.map((e) {
                      final fraction = maxTag > 0 ? e.value / maxTag : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(e.key,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500)),
                                const Spacer(),
                                Text(formatMinutes(e.value),
                                    style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 13)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ProgressBar(
                              value: fraction,
                              color: colors.purple,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}