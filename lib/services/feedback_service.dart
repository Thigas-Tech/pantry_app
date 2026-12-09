/// Delivers in-app feedback as a pre-filled GitHub issue URL via url_launcher
/// (mailto fallback), with an offline queue and exponential-backoff retries on
/// connectivity restore.
library;

import 'package:pantry_app/config.dart';
import 'package:pantry_app/database/feedback_queue_dao.dart';
import 'package:pantry_app/models/feedback_report.dart';
import 'package:pantry_app/utils/log_redactor.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abstraction over the `url_launcher` plugin so tests can inject a fake.
// ignore: one_member_abstracts — kept as a class so mocktail can mock it.
abstract class UrlLauncher {
  /// Opens [uri] in an external application (browser / mail client).
  /// Returns whether the launch succeeded.
  Future<bool> launchExternal(Uri uri);
}

/// Production [UrlLauncher] backed by the `url_launcher` plugin.
class PlatformUrlLauncher implements UrlLauncher {
  /// Creates the platform launcher.
  const PlatformUrlLauncher();

  @override
  Future<bool> launchExternal(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Outcome of a [FeedbackService.submit] call.
enum FeedbackSubmitResult {
  /// The pre-filled issue/mail was opened; the user completes it outside.
  delivered,

  /// No connectivity: the report was saved to the offline queue.
  queuedOffline,

  /// Online but the handoff failed: the report was saved to the queue.
  queuedFailed,
}

/// Delivers user feedback reports as pre-filled GitHub issues (opened by the
/// user's own browser, so no tokens or proxies are involved), with a
/// `mailto:` fallback and a persistent offline queue.
///
/// Privacy rules: report titles/descriptions are user input and are NEVER
/// logged; labels are applied by the issue form frontmatter on GitHub, never
/// via `labels=` in the URL (which 404s for unprivileged users); the issue
/// body is capped to avoid GitHub's 414 URI Too Long.
class FeedbackService {
  /// Creates the service with an injectable [launcher] (mockable in tests).
  FeedbackService({required UrlLauncher launcher, FeedbackQueueDao? dao})
    : _launcher = launcher,
      _dao = dao ?? const FeedbackQueueDao();

  /// Maximum characters sent as issue-field values. GitHub returns
  /// 414 URI Too Long for very long URLs (nginx-class limit ~8 KB), so the
  /// description and diagnostics are truncated to stay well under it.
  static const int maxFieldChars = 6000;

  /// Delivery attempts before a queued report becomes a dead letter
  /// (status 'failed'); it can still be retried manually from Settings.
  static const int maxAttempts = 5;

  /// Maximum backoff between automatic retries: 2 hours.
  static const Duration maxBackoff = Duration(hours: 2);

  final UrlLauncher _launcher;
  final FeedbackQueueDao _dao;

  /// Builds the pre-filled GitHub issue form URL for [report].
  ///
  /// Pure function (no I/O) so it can be unit tested. Query params map to the
  /// issue form fields by id (`description`, `diagnostics`) plus `title`;
  /// labels come from the form's frontmatter, never from the URL.
  Uri buildIssueUri(FeedbackReport report) {
    final description = truncate(report.description, maxFieldChars);
    final diagnostics = report.diagnostics == null
        ? null
        : truncate(report.diagnostics!, maxFieldChars);
    return Uri.parse(AppConfig.githubNewIssueUrl).replace(
      queryParameters: {
        'template': report.type.issueTemplate,
        'title': report.title,
        'description': description,
        if (diagnostics != null) 'diagnostics': diagnostics,
      },
    );
  }

  /// Builds the `mailto:` fallback URI (RFC 6068) for [report].
  Uri buildMailtoUri(FeedbackReport report) {
    final body = truncate(_buildMailBody(report), maxFieldChars);
    return Uri(
      scheme: 'mailto',
      path: AppConfig.feedbackEmail,
      queryParameters: {
        'subject': '[${report.type.name}] ${report.title}',
        'body': body,
      },
    );
  }

  String _buildMailBody(FeedbackReport report) {
    final buffer = StringBuffer()
      ..writeln('Type: ${report.type.name}')
      ..writeln()
      ..writeln(report.description);
    final diagnostics = report.diagnostics;
    if (diagnostics != null && diagnostics.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('---')
        ..writeln('Diagnostics (review/remove before sending):')
        ..writeln()
        ..writeln(diagnostics);
    }
    return buffer.toString();
  }

  /// Tries to hand [report] off right now: GitHub issue URL first, then the
  /// `mailto:` fallback. Returns true when a URL was opened successfully.
  Future<bool> _deliver(FeedbackReport report) async {
    try {
      if (await _launcher.launchExternal(buildIssueUri(report))) return true;
    } on Exception catch (error, stackTrace) {
      // Generic message only: the report content is user input, never logged.
      logWarning(
        'Could not open the GitHub issue URL, trying mailto',
        tag: 'feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
    try {
      if (await _launcher.launchExternal(buildMailtoUri(report))) return true;
    } on Exception catch (error, stackTrace) {
      logWarning(
        'Could not open the mailto URL',
        tag: 'feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return false;
  }

  /// Submits [report]: delivers immediately when [online], otherwise (or on
  /// handoff failure) enqueues it in the offline outbox.
  Future<FeedbackSubmitResult> submit(
    Database db,
    FeedbackReport report, {
    required bool online,
  }) async {
    if (online && await _deliver(report)) {
      logInfo(
        'Feedback report handed off for the user to submit',
        tag: 'feedback',
      );
      return FeedbackSubmitResult.delivered;
    }
    await _dao.enqueue(db, report);
    logInfo(
      'Feedback report queued locally (online: $online)',
      tag: 'feedback',
    );
    return online
        ? FeedbackSubmitResult.queuedFailed
        : FeedbackSubmitResult.queuedOffline;
  }

  /// Flushes the offline queue: delivers every retryable report whose backoff
  /// has elapsed. Delivered reports are deleted (retention: they leave the
  /// device); failed ones get an incremented attempt counter and eventually
  /// become dead letters ('failed') after [maxAttempts].
  ///
  /// Returns how many reports were delivered.
  Future<int> flushQueue(Database db, {int? nowMillis}) async {
    final now = nowMillis ?? DateTime.now().millisecondsSinceEpoch;
    final queued = await _dao.retryable(db);
    var delivered = 0;
    for (final report in queued) {
      final id = report.id;
      if (id == null) continue;
      if (!_backoffElapsed(report, now)) continue;
      if (await _deliver(report)) {
        await _dao.delete(db, id);
        delivered++;
        continue;
      }
      final attempts = report.attempts + 1;
      final status = attempts >= maxAttempts ? 'failed' : 'pending';
      await _dao.recordAttempt(
        db,
        id,
        status,
        attempts: attempts,
        lastAttemptAt: now,
      );
    }
    if (delivered > 0) {
      logInfo('Flushed $delivered queued feedback report(s)', tag: 'feedback');
    }
    return delivered;
  }

  /// Exponential backoff with a cap: 5 min, 20 min, 80 min, … max 2 h.
  bool _backoffElapsed(FeedbackReport report, int nowMillis) {
    if (report.lastAttemptAt == 0) return true;
    final minutes = 5 * (1 << (report.attempts.clamp(0, 5)));
    final backoff = Duration(minutes: minutes) > maxBackoff
        ? maxBackoff
        : Duration(minutes: minutes);
    return nowMillis - report.lastAttemptAt >= backoff.inMilliseconds;
  }
}
