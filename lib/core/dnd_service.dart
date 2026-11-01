import 'package:flutter/services.dart';

class DndService {
  static const _channel = MethodChannel('focus/dnd');

  static Future<bool> isAccessGranted() async {
    try {
      return await _channel.invokeMethod<bool>('isAccessGranted') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> requestAccess() async {
    try {
      await _channel.invokeMethod<void>('requestAccess');
    } on PlatformException {
      // ignore
    }
  }

  static Future<bool> enable() async {
    try {
      return await _channel.invokeMethod<bool>('enable') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> disable() async {
    try {
      await _channel.invokeMethod<void>('disable');
    } on PlatformException {
      // ignore
    }
  }
}
