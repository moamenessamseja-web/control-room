/// The real Android notifications (flutter_local_notifications).
///
/// The plugin is only reached through [NotificationBackend], so the inbox never depends on it
/// and a plugin that fails to start never breaks a sync.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'notification_backend.dart';

class PluginNotificationBackend implements NotificationBackend {
  PluginNotificationBackend._();

  static const String _channelId = 'control_room_inbox';
  static const String _channelName = 'Control Room inbox - صندوق غرفة العمليات';
  static const String _channelDescription =
      'Items that need the owner - عناصر تحتاج المالك';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// Starts the plugin and opens the channel. The caller falls back to the no-op backend when
  /// this throws, so a missing plugin never stops the app.
  static Future<PluginNotificationBackend> create() async {
    tzdata.initializeTimeZones();
    final backend = PluginNotificationBackend._();
    await backend._plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await backend._android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );
    return backend;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  Future<bool> permissionGranted() async => await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<void> showNow(int id, String title, String body) =>
      _plugin.show(id, title, body, _details);
}
