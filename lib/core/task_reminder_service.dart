import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_database.dart';
import '../data/models/task.dart';
import '../state/focus_store.dart';

class TaskReminderService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<bool> areNotificationsEnabled() async {
    final impl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (impl == null) return true;
    return await impl.areNotificationsEnabled() ?? true;
  }

  static Future<int> countPotentiallyMissed(FocusStore store) async {
    final now = DateTime.now();
    int missed = 0;
    for (final reminder in store.taskReminders) {
      final task = store.taskById(reminder.taskId);
      if (task == null || task.isDeleted || task.status == TaskStatus.done)
        continue;
      final at = reminder.snoozedUntil ?? reminder.triggerAt;
      if (at.isBefore(now)) missed += 1;
    }
    return missed;
  }

  static Future<void> scheduleTestReminder() async {
    final now = DateTime.now().add(const Duration(minutes: 1));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'focus Reminder diagnostics',
        'Диагностика напоминаний',
        channelDescription: 'Тестовые уведомления Focus',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      999999,
      'Focus: тест напоминания',
      'Если вы видите это через минуту, напоминания работают.',
      tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
      ),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _backgroundHandler,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static int _notificationId(String reminderId) {
    final base = reminderId.hashCode.abs();
    return base == 0 ? 1 : base;
  }

  static Future<void> scheduleAll(FocusStore store) async {
    for (final reminder in store.taskReminders) {
      await _plugin.cancel(_notificationId(reminder.id));
      for (var i = 1; i <= 3; i++) {
        await _plugin.cancel(_notificationId(reminder.id) + (i * 1000));
      }
    }

    final now = tz.TZDateTime.now(tz.local);
    for (final reminder in store.taskReminders) {
      final task = store.taskById(reminder.taskId);
      if (task == null || task.isDeleted || task.status == TaskStatus.done) {
        continue;
      }
      final at = reminder.snoozedUntil ?? reminder.triggerAt;
      final scheduled = tz.TZDateTime(
        tz.local,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
        at.second,
      );
      if (scheduled.isBefore(now)) continue;

      await _plugin.zonedSchedule(
        _notificationId(reminder.id),
        'Focus: ${task.title}',
        task.description.isNotEmpty ? task.description : 'Напоминание о задаче',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'focus_task_reminders',
            'Напоминания задач',
            channelDescription: 'Напоминания о задачах Focus',
            importance: Importance.high,
            priority: Priority.high,
            actions: <AndroidNotificationAction>[
              AndroidNotificationAction('complete', 'Готово'),
              AndroidNotificationAction('snooze_10', 'Отложить 10 мин'),
            ],
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'reminder:${reminder.id}|task:${task.id}',
      );
      await store.logReminderScheduled(
        reminder.id,
        reminder.taskId,
        scheduled.toLocal(),
      );

      // Persistent mode for urgent tasks: repeat every 5 minutes three times.
      if (task.priority == TaskPriority.urgent ||
          task.priority == TaskPriority.high) {
        for (var i = 1; i <= 3; i++) {
          final followup = scheduled.add(Duration(minutes: 5 * i));
          if (followup.isBefore(tz.TZDateTime.now(tz.local))) continue;
          await _plugin.zonedSchedule(
            _notificationId(reminder.id) + (i * 1000),
            'Focus: ${task.title}',
            task.description.isNotEmpty
                ? task.description
                : 'Напоминание по задаче',
            followup,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'focus_task_reminders',
                'Напоминания по задачам',
                channelDescription: 'Напоминания по задачам: Focus',
                importance: Importance.high,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'reminder:${reminder.id}|task:${task.id}',
          );
        }
      }
    }
  }

  static void _onNotificationResponse(NotificationResponse response) {
    _handleNotificationAction(response);
  }

  @pragma('vm:entry-point')
  static Future<void> _backgroundHandler(NotificationResponse response) async {
    await _handleNotificationAction(response);
  }

  static Future<void> _handleNotificationAction(
    NotificationResponse response,
  ) async {
    final payload = response.payload;
    if (payload == null) return;
    final parts = payload.split('|');
    String? reminderId;
    String? taskId;
    for (final part in parts) {
      if (part.startsWith('reminder:'))
        reminderId = part.substring('reminder:'.length);
      if (part.startsWith('task:')) taskId = part.substring('task:'.length);
    }
    if (taskId == null) return;

    final db = await AppDatabase.open();
    final now = DateTime.now();
    if (response.actionId == 'complete') {
      await db.database.update(
        'foc_tasks',
        {
          'status': TaskStatus.done.dbValue,
          'completed_at': now.millisecondsSinceEpoch,
          'updated_at': now.millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [taskId],
      );
      if (reminderId != null) {
        await db.database.update(
          'foc_reminder_log',
          {'fired_at': now.millisecondsSinceEpoch, 'action': 'done'},
          where: 'id = ?',
          whereArgs: [reminderId],
        );
      }
    } else if (response.actionId == 'snooze_10') {
      if (reminderId != null) {
        final rows = await db.database.query(
          'foc_task_reminders',
          where: 'id = ?',
          whereArgs: [reminderId],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          final current =
              rows.first['trigger_at'] as int? ?? now.millisecondsSinceEpoch;
          final next = DateTime.fromMillisecondsSinceEpoch(current)
              .add(const Duration(minutes: 10));
          await db.database.update(
            'foc_task_reminders',
            {'trigger_at': next.millisecondsSinceEpoch},
            where: 'id = ?',
            whereArgs: [reminderId],
          );
          await db.database.update(
            'foc_reminder_log',
            {'fired_at': now.millisecondsSinceEpoch, 'action': 'snoozed'},
            where: 'id = ?',
            whereArgs: [reminderId],
          );
        }
      }
    }
    await db.close();
  }
}
