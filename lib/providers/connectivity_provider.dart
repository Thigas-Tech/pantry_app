/// Riverpod providers for internet connectivity; every change is recorded as a
/// breadcrumb and drives the offline outboxes (receipt fetch, feedback queue).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:pantry_app/utils/logger.dart';

/// Provides the shared [InternetConnectionChecker] instance.
final connectionCheckerProvider = Provider<InternetConnectionChecker>(
  (ref) => InternetConnectionChecker.instance,
);

/// Streams whether the device currently has internet connectivity.
final connectivityProvider = StreamProvider<bool>(
  (ref) => ref.watch(connectionCheckerProvider).onStatusChange.map((status) {
    final connected = status == InternetConnectionStatus.connected;
    addBreadcrumb(connected ? 'connectivity:online' : 'connectivity:offline');
    return connected;
  }),
);

/// One-shot connectivity check used before hitting the network.
final isOnlineProvider = FutureProvider<bool>(
  (ref) async => ref.watch(connectionCheckerProvider).hasConnection,
);
