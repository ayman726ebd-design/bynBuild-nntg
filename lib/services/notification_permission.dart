import 'dart:io';

import 'package:flutter/services.dart';

class NotificationHelper {
  NotificationHelper._();

  static const MethodChannel _channel =
      MethodChannel('sermons_almawi/notifications');

  static Future<void> requestPermissionIfNeeded() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('requestNotificationPermission');
    } catch (_) {}
  }
}
