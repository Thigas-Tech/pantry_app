import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

/// Provides the shared [InternetConnectionChecker] instance.
final connectionCheckerProvider = Provider<InternetConnectionChecker>(
  (ref) => InternetConnectionChecker.instance,
);

/// Streams whether the device currently has internet connectivity.
final connectivityProvider = StreamProvider<bool>(
  (ref) => ref
      .watch(connectionCheckerProvider)
      .onStatusChange
      .map((status) => status == InternetConnectionStatus.connected),
);

/// One-shot connectivity check used before hitting the network.
final isOnlineProvider = FutureProvider<bool>(
  (ref) async => ref.watch(connectionCheckerProvider).hasConnection,
);
