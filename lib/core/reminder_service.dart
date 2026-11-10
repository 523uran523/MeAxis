import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_localizations.dart';
import '../l10n/app_localizations_en.dart';
import '../l10n/app_localizations_ru.dart';
import '../data/models/debt.dart';
import '../data/models/recurring_payment.dart';

AppLocalizations _l10nFor(Locale locale) =>
    locale.languageCode == 'en' ? AppLocalizationsEn() : AppLocalizationsRu();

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

  static Future<void> scheduleDaily(
    int hour,
    int minute, {
    Locale locale = const Locale('ru'),
  }) async {
    final l10n = _l10nFor(locale);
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
      l10n.remReadingTitle,
      l10n.remReadingBody,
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

  static Future<void> schedulePaymentReminder(
    RecurringPayment payment, {
    Locale locale = const Locale('ru'),
  }) async {
    if (!payment.isActive || !payment.remind) return;
    await cancelPaymentReminder(payment.id);
    final l10n = _l10nFor(locale);
    final amount = NumberFormat.currency(
      locale: locale.toString(),
      symbol: '₽',
      decimalDigits: 2,
    ).format(payment.amountMinor / 100.0);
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
        l10n.remPaymentTitle(payment.title),
        l10n.remPaymentOverdueBody(amount),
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
      l10n.remPaymentTitle(payment.title),
      l10n.remPaymentTodayBody(amount),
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

  static Future<void> scheduleDebtReminder(
    Debt debt, {
    Locale locale = const Locale('ru'),
  }) async {
    if (debt.isClosed || debt.dueDate == null) return;
    await cancelDebtReminder(debt.id);
    final l10n = _l10nFor(locale);
    final dateFmt = DateFormat('d MMMM y', locale.toString())
        .format(debt.dueDate!);
    final amount = NumberFormat.currency(
      locale: locale.toString(),
      symbol: '₽',
      decimalDigits: 2,
    ).format(debt.remainingMinor / 100.0);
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
        l10n.remDebtTitle(debt.title),
        l10n.remDebtBody(dateFmt, amount),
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
      l10n.remDebtTitle(debt.title),
      l10n.remDebtBody(dateFmt, amount),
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
