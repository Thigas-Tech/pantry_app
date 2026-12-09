/// Riverpod providers for local notifications (expiry reminders) backed by
/// flutter_local_notifications.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/services/notification_service.dart';

/// Provides the shared [FlutterLocalNotificationsPlugin].
final localNotificationsPluginProvider =
    Provider<FlutterLocalNotificationsPlugin>(
      (ref) => FlutterLocalNotificationsPlugin(),
    );

/// Provides the shared [NotificationService].
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.watch(localNotificationsPluginProvider)),
);
