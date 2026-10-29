import 'package:flutter/cupertino.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../data/models/task.dart';
import '../tasks/task_detail_screen.dart';

class TodayTimeline extends StatelessWidget {
  const TodayTimeline({super.key, required this.tasks, this.onTaskTap});

  final List<Task> tasks;
  final ValueChanged<Task>? onTaskTap;

  static const double hourHeight = 60;

  List<_TimelineEntry> _entries() {
    final result = <_TimelineEntry>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final task in tasks) {
      if (task.isDeleted || task.archived || task.status == TaskStatus.done) {
        continue;
      }
      final base = task.startAt ?? task.deadlineAt;
      DateTime time;
      if (base != null) {
        time = DateTime(
          today.year,
          today.month,
          today.day,
          base.hour,
          base.minute,
        );
      } else {
        time = DateTime(today.year, today.month, today.day, 9, 0);
      }
      if (time.isBefore(DateTime(today.year, today.month, today.day, 6, 0))) {
        time = DateTime(today.year, today.month, today.day, 6, 0);
      }
      result.add(
        _TimelineEntry(
          task: task,
          time: time,
          minutes: task.durationMinutes ?? 25,
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final entries = _entries();
    final height = 17 * hourHeight;
    final nowLine = (DateTime.now().hour.clamp(6, 22) - 6) * hourHeight +
        ((DateTime.now().minute / 60) * hourHeight);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Временная лента',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text(
              'Нет задач на сегодня.',
              style: TextStyle(color: colors.secondaryLabel),
            )
          else
            SizedBox(
              height: 260,
              child: SingleChildScrollView(
                controller: ScrollController(
                  initialScrollOffset:
                      (nowLine - 80).clamp(0, height - 240),
                ),
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      ...List.generate(
                        17,
                        (i) => Positioned(
                          top: i * hourHeight,
                          left: 0,
                          right: 0,
                          child: Container(height: 1, color: colors.separator),
                        ),
                      ),
                      ...List.generate(
                        17,
                        (i) => Positioned(
                          top: i * hourHeight,
                          left: 0,
                          child: Text(
                            '${(i + 6).toString().padLeft(2, '0')}:00',
                            style: TextStyle(
                              color: colors.tertiaryLabel,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: nowLine,
                        left: 28,
                        right: 0,
                        child: Container(height: 1, color: colors.red),
                      ),
                      ...entries.map((entry) {
                        final blockTop =
                            (entry.time.hour - 6) * hourHeight +
                                (entry.time.minute / 60) * hourHeight;
                        final blockHeight = (entry.minutes / 60) * hourHeight;
                        return Positioned(
                          top: blockTop.clamp(0, height - 20),
                          left: 40,
                          right: 8,
                          height: blockHeight.clamp(24, height),
                          child: GestureDetector(
                            onTap: () {
                              onTaskTap?.call(entry.task);
                              Navigator.of(context).push(
                                CupertinoPageRoute(
                                  builder: (_) => TaskDetailScreen(
                                    taskId: entry.task.id,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                                border: Border(
                                  left: BorderSide(
                                    color: colors.accent,
                                    width: 3,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.all(4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        onTaskTap?.call(entry.task),
                                    child: const Icon(
                                      CupertinoIcons.play_fill,
                                      size: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimelineEntry {
  const _TimelineEntry({
    required this.task,
    required this.time,
    required this.minutes,
  });

  final Task task;
  final DateTime time;
  final int minutes;
}
