import 'package:flutter/cupertino.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../data/models/task.dart';
import '../tasks/task_detail_screen.dart';

class TodayTimeline extends StatefulWidget {
  const TodayTimeline({
    super.key,
    required this.tasks,
    this.onTaskTap,
    this.onTaskPlay,
  });

  final List<Task> tasks;
  final ValueChanged<Task>? onTaskTap;
  final ValueChanged<Task>? onTaskPlay;

  static const double hourHeight = 60;
  static const int startHour = 6;
  static const int endHour = 23;

  @override
  State<TodayTimeline> createState() => _TodayTimelineState();
}

class _TodayTimelineState extends State<TodayTimeline> {
  final _scrollController = ScrollController();
  bool _scrolledToNow = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToNow());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// The timeline opens near the current hour once, then keeps its position:
  /// rebuilding on every timer tick must not fight the user's scroll.
  void _scrollToNow() {
    if (_scrolledToNow || !_scrollController.hasClients) return;
    final now = DateTime.now();
    final offset = _nowLine(now) - 80;
    final max = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(offset.clamp(0.0, max));
    _scrolledToNow = true;
  }

  static double _nowLine(DateTime now) {
    final hour = now.hour.clamp(
      TodayTimeline.startHour,
      TodayTimeline.endHour - 1,
    );
    return (hour - TodayTimeline.startHour) * TodayTimeline.hourHeight +
        (now.minute / 60) * TodayTimeline.hourHeight;
  }

  List<_TimelineEntry> _entries(DateTime now) {
    final result = <_TimelineEntry>[];
    final dayStart = DateTime(now.year, now.month, now.day);
    final floor = DateTime(
      now.year,
      now.month,
      now.day,
      TodayTimeline.startHour,
    );
    for (final task in widget.tasks) {
      if (task.isDeleted || task.archived || task.status == TaskStatus.done) {
        continue;
      }
      final base = task.startAt ?? task.deadlineAt;
      var time = base == null
          ? DateTime(now.year, now.month, now.day, 9, 0)
          : DateTime(
              dayStart.year,
              dayStart.month,
              dayStart.day,
              base.hour,
              base.minute,
            );
      if (time.isBefore(floor)) time = floor;
      result.add(
        _TimelineEntry(
          task: task,
          time: time,
          minutes: task.durationMinutes ?? 25,
        ),
      );
    }
    result.sort((a, b) => a.time.compareTo(b.time));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = DateTime.now();
    final entries = _entries(now);
    final height =
        (TodayTimeline.endHour - TodayTimeline.startHour) *
        TodayTimeline.hourHeight;
    final nowLine = _nowLine(now);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.time, size: 14, color: colors.accent),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Расписание дня',
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.label,
                  ),
                ),
              ),
              Text(
                entries.length.toString(),
                style: TextStyle(
                  fontSize: AppText.footnote,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'На сегодня задач по времени нет.',
                style: TextStyle(
                  fontSize: AppText.footnote,
                  color: colors.secondaryLabel,
                ),
              ),
            )
          else
            SizedBox(
              height: 260,
              child: SingleChildScrollView(
                controller: _scrollController,
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      for (
                        var i = 0;
                        i <= TodayTimeline.endHour - TodayTimeline.startHour;
                        i++
                      )
                        Positioned(
                          top: i * TodayTimeline.hourHeight,
                          left: 0,
                          right: 0,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: Text(
                                  (i + TodayTimeline.startHour)
                                      .toString()
                                      .padLeft(2, '0'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: colors.tertiaryLabel,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 0.5,
                                  color: colors.separator,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        top: nowLine,
                        left: 38,
                        right: 0,
                        child: Container(
                          height: 1,
                          color: colors.red.withValues(alpha: 0.85),
                        ),
                      ),
                      for (final entry in entries)
                        _block(colors, entry, height),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _block(AppColors colors, _TimelineEntry entry, double height) {
    final top =
        (entry.time.hour - TodayTimeline.startHour) * TodayTimeline.hourHeight +
        (entry.time.minute / 60) * TodayTimeline.hourHeight;
    final blockHeight = (entry.minutes / 60) * TodayTimeline.hourHeight;
    final finished = entry.time
        .add(Duration(minutes: entry.minutes))
        .isBefore(DateTime.now());
    final tint = finished ? colors.secondaryLabel : colors.accent;

    return Positioned(
      top: top.clamp(0, height - 24),
      left: 38,
      right: 0,
      height: blockHeight.clamp(26, height),
      child: Semantics(
        button: true,
        label:
            '${entry.task.title}, ${entry.time.hour}:'
            '${entry.time.minute.toString().padLeft(2, '0')}',
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          pressedOpacity: 0.75,
          onPressed: () {
            widget.onTaskTap?.call(entry.task);
            Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => TaskDetailScreen(taskId: entry.task.id),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: colors.tint(tint, 0.14),
              borderRadius: BorderRadius.circular(AppRadius.chip),
              border: Border(left: BorderSide(color: tint, width: 3)),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.xxs,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppText.footnote,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: colors.label,
                    ),
                  ),
                ),
                if (widget.onTaskPlay != null)
                  Semantics(
                    button: true,
                    label: 'Начать фокус: ${entry.task.title}',
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(28, 28),
                      onPressed: () => widget.onTaskPlay!(entry.task),
                      child: Icon(
                        CupertinoIcons.play_circle_fill,
                        size: 18,
                        color: tint,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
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
