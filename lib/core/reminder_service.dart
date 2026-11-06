import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/debt.dart';
import '../data/models/recurring_payment.dart';
import 'utils/app_utils.dart';

class ReminderService {
  static const int _dailyId = 0;

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static Future<void> scheduleDaily(int hour, int minute) async {
    // Only the daily reading reminder lives under id 0. Cancelling everything
    // would silently drop task, payment and debt notifications.
    await _plugin.cancel(_dailyId);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      0,
      'Время читать',
      'Пару страниц — и день станет лучше.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reading_reminder',
          'Напоминания',
          channelDescription: 'Ежедневное напоминание о чтении',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel() async {
    await _plugin.cancelAll();
  }

  static Future<void> showImmediate(int id, String title, String body) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'finance_payments',
        'Платежи',
        channelDescription: 'Напоминания о регулярных платежах',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(id, title, body, details);
  }

  static Future<void> schedulePaymentReminder(RecurringPayment payment) async {
    if (!payment.isActive || !payment.remind) return;
    await cancelPaymentReminder(payment.id);
    final now = tz.TZDateTime.now(tz.local);
    final scheduledDate = payment.nextDueDate;
    var scheduled = tz.TZDateTime(
      tz.local,
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      9,
      0,
    );
    if (scheduled.isBefore(now)) {
      // Overdue: notify now.
      await showImmediate(
        payment.id.hashCode,
        'Платёж: ${payment.title}',
        'Сумма ${formatMoney(payment.amountMinor)}. Проверьте оплату.',
      );
      return;
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'finance_payments',
        'Платежи',
        channelDescription: 'Напоминания о регулярных платежах',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      payment.id.hashCode,
      'Платёж: ${payment.title}',
      'Сегодня платёж ${formatMoney(payment.amountMinor)}',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  static Future<void> cancelPaymentReminder(String id) async {
    await _plugin.cancel(id.hashCode);
  }

  static Future<void> scheduleDebtReminder(Debt debt) async {
    if (debt.isClosed || debt.dueDate == null) return;
    await cancelDebtReminder(debt.id);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      debt.dueDate!.year,
      debt.dueDate!.month,
      debt.dueDate!.day,
      9,
      0,
    );
    if (scheduled.isBefore(now)) {
      await showImmediate(
        debt.id.hashCode,
        'Долг: ${debt.title}',
        'Срок ${formatFullDate(debt.dueDate!)}. Осталось ${formatMoney(debt.remainingMinor)}',
      );
      return;
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'finance_debts',
        'Долги',
        channelDescription: 'Напоминания о долгах',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      debt.id.hashCode,
      'Долг: ${debt.title}',
      'Срок ${formatFullDate(debt.dueDate!)}. Осталось ${formatMoney(debt.remainingMinor)}',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  static Future<void> cancelDebtReminder(String id) async {
    await _plugin.cancel(id.hashCode);
  }
}
