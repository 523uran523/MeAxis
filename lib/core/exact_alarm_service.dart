import 'package:flutter/services.dart';

class ExactAlarmService {
  static const _channel = MethodChannel('focus/dnd');

  static Future<bool> canScheduleExactAlarms() async {
    try {
      return await _channel.invokeMethod<bool>('exactAlarm.canSchedule') ??
          true;
    } on PlatformException {
      return true;
    }
  }

  static Future<void> requestExactAlarmPermission() async {
    try {
      await _channel.invokeMethod<void>('exactAlarm.request');
    } on PlatformException {
      // ignore
    }
  }
}
