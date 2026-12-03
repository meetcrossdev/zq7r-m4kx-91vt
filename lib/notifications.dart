/// Notification permission (Android 13+). Without it there are no music
/// controls in the notification bar / lock screen, and this app does not play
/// music in the background.
library;

import 'dart:io';

import 'package:flutter/services.dart';

class Notifications {
  static const _channel = MethodChannel('ncs/notifications');

  static Future<bool> enabled() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('enabled') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Shows Android's "Allow notifications?" popup (if Android still allows it).
  static Future<bool> request() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('request') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens this app's notification settings.
  static Future<void> openSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('settings');
    } catch (_) {}
  }

  /// Test builds: Android's view of the music notification + this app's log.
  static Future<String> diagnostics() async {
    if (!Platform.isAndroid) return 'not Android';
    try {
      return await _channel.invokeMethod<String>('diag') ?? '';
    } catch (e) {
      return 'diagnostics failed: $e';
    }
  }
}
