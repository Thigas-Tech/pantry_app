/// Schedules and cancels local expiry reminders (one day before and one on the
/// expiry date, 9:00 local) via flutter_local_notifications.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Schedules and cancels local notifications for inventory item expiry.
///
/// Each item gets two reminders: one day before the expiry date and one on
/// the expiry day, both at 9:00 local time.
class NotificationService {
  /// Creates the service and initializes the plugin.
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const int _idBase = 100000;

  /// Notification channel id for expiry reminders.
  static const String channelId = 'expiry_reminders';

  /// Notification channel name for expiry reminders.
  static const String channelName = 'Expiry reminders';

  /// Initializes the plugin, timezone database and Android channel.
  Future<void> initialize() async {
    tz.initializeTimeZones();
    try {
      final timeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZone.identifier));
    } on Exception catch (error, stackTrace) {
      logError(
        'Could not resolve local timezone, falling back to UTC',
        tag: 'notifications',
        error: error,
        stackTrace: stackTrace,
      );
      tz.setLocalLocation(tz.UTC);
    }
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_notification',
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings),
    );
    const androidChannel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: 'Reminders when pantry items are about to expire',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);
  }

  /// Requests notification permission (Android 13+). Returns whether granted.
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission() ?? false;
    logInfo('Notification permission granted: $granted');
    return granted;
  }

  /// Schedules the two expiry reminders for an inventory item.
  Future<void> scheduleExpiryReminders({
    required int itemId,
    required DateTime expiryDate,
    required String oneDayBeforeTitle,
    required String oneDayBeforeBody,
    required String expiryDayTitle,
    required String expiryDayBody,
  }) async {
    await cancelForItem(itemId);
    final dayBefore = expiryDate.subtract(const Duration(days: 1));
    await _schedule(
      id: _notificationId(itemId, 0),
      title: oneDayBeforeTitle,
      body: oneDayBeforeBody,
      at: _at9am(dayBefore),
    );
    await _schedule(
      id: _notificationId(itemId, 1),
      title: expiryDayTitle,
      body: expiryDayBody,
      at: _at9am(expiryDate),
    );
  }

  /// Cancels all reminders for an inventory item.
  Future<void> cancelForItem(int itemId) async {
    await _plugin.cancel(_notificationId(itemId, 0));
    await _plugin.cancel(_notificationId(itemId, 1));
  }

  /// Cancels every scheduled notification.
  Future<void> cancelAll() => _plugin.cancelAll();

  int _notificationId(int itemId, int which) => _idBase + itemId * 2 + which;

  static tz.TZDateTime _at9am(DateTime d) =>
      tz.TZDateTime(tz.local, d.year, d.month, d.day, 9);

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    if (at.isBefore(now)) {
      logInfo('Skipping notification $id: scheduled time already passed');
      return;
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
