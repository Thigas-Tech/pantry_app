/// Riverpod providers for in-app feedback: the delivery service, the offline
/// queue count (Settings badge) and the send action.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/feedback_queue_dao.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/services/feedback_service.dart';

/// Provides the production [UrlLauncher] (url_launcher plugin).
final urlLauncherProvider = Provider<UrlLauncher>(
  (ref) => const PlatformUrlLauncher(),
);

/// Provides the feedback delivery service.
final feedbackServiceProvider = Provider<FeedbackService>(
  (ref) => FeedbackService(launcher: ref.watch(urlLauncherProvider)),
);

/// Number of reports waiting in the offline queue (Settings badge).
final pendingFeedbackCountProvider = FutureProvider<int>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return const FeedbackQueueDao().countPending(db);
});

/// Imperative queue flush: delivers every retryable queued report and
/// invalidates the pending count. Returns how many were delivered.
final flushFeedbackQueueProvider = Provider<Future<int> Function()>(
  (ref) => () async {
    final db = await ref.read(databaseProvider.future);
    final delivered = await ref.read(feedbackServiceProvider).flushQueue(db);
    ref.invalidate(pendingFeedbackCountProvider);
    return delivered;
  },
);
