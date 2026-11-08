import 'package:flutter/services.dart';

class BatteryOptimizationService {
  static const _channel = MethodChannel('meaxis/battery');

  /// Returns true if battery optimization is disabled for the app (i.e., app is
  /// whitelisted from battery optimizations).
  static Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens system dialog to request battery optimization exemption.
  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } on PlatformException {
      // ignore
    }
  }
}