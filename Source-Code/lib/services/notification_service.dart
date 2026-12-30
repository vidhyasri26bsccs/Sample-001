import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const String respiteChannelId = 'respite_reminders';
  static const String taskChannelId = 'task_reminders';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    try {
      tz.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Keep app usable if notifications are unavailable on this platform.
    }
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  int _idFromKey(String key) => key.hashCode & 0x7FFFFFFF;

  Future<void> scheduleReminder({
    required String key,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String channelId,
    required String channelName,
  }) async {
    if (kIsWeb || !_initialized) return;
    if (scheduledAt.isBefore(DateTime.now())) return;
    try {
      final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'Optional reminders from CaregiverCare',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );
      await _plugin.zonedSchedule(
        id: _idFromKey(key),
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Silently ignore scheduling errors on unsupported environments.
    }
  }

  Future<void> cancelReminder(String key) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id: _idFromKey(key));
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
