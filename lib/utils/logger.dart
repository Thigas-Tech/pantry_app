import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:pantry_app/utils/log_redactor.dart';

/// Severity levels for the app logger.
enum LogLevel {
  /// Verbose debugging detail (console output in debug builds only).
  debug,

  /// Informational message.
  info,

  /// Warning message.
  warning,

  /// Error message.
  error,

  /// Fatal, unhandled error (crash capture).
  fatal,
}

/// A single structured, redacted log entry kept in memory.
class LogEntry {
  /// Creates a log entry.
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
    this.error,
    this.stackTrace,
  });

  /// When the entry was recorded.
  final DateTime timestamp;

  /// Severity of the entry.
  final LogLevel level;

  /// Short component tag, e.g. `network`, `db`, `nav`, `crash`.
  final String tag;

  /// Redacted, truncated message.
  final String message;

  /// Redacted `toString()` of the error object, if any.
  final String? error;

  /// Redacted, line-limited stack trace, if any.
  final String? stackTrace;

  /// Serializes the entry as a JSON-ready map (one line in the log file).
  Map<String, Object?> toJson() => {
    'ts': timestamp.toIso8601String(),
    'level': level.name,
    'tag': tag,
    'message': message,
    if (error != null) 'error': error,
    if (stackTrace != null) 'stack': stackTrace,
  };

  @override
  String toString() {
    final buffer = StringBuffer(
      '${timestamp.toIso8601String()} [${level.name.toUpperCase()}] $tag: '
      '$message',
    );
    if (error != null) buffer.write(' | error: $error');
    if (stackTrace != null) buffer.write(' | stack: $stackTrace');
    return buffer.toString();
  }
}

/// Maximum number of entries kept in the in-memory ring buffer.
const int logBufferMaxEntries = 200;

/// Maximum number of breadcrumbs kept in memory.
const int breadcrumbMaxEntries = 100;

/// Maximum characters kept per message/error field.
const int maxLogFieldLength = 500;

/// Default tag used when a log call does not specify one.
const String defaultLogTag = 'general';

final List<LogEntry> _logBuffer = <LogEntry>[];
final List<String> _breadcrumbs = <String>[];

/// Optional sink (for example the rotating log file writer) that receives
/// every structured entry, in addition to the console and the ring buffer.
typedef LogEntrySink = void Function(LogEntry entry);

LogEntrySink? _entrySink;

/// Installs (or clears, with `null`) the [LogEntrySink] receiving every entry.
void setLogEntrySink(LogEntrySink? sink) {
  _entrySink = sink;
}

int _consoleLevel(LogLevel level) => switch (level) {
  LogLevel.debug => 500,
  LogLevel.info => 800,
  LogLevel.warning => 900,
  LogLevel.error => 1000,
  LogLevel.fatal => 1200,
};

void _emit(
  LogLevel level,
  String tag,
  String message, {
  Object? error,
  StackTrace? stackTrace,
}) {
  final entry = LogEntry(
    timestamp: DateTime.now(),
    level: level,
    tag: tag,
    message: truncate(redact(message), maxLogFieldLength),
    error: error == null
        ? null
        : truncate(redact(error.toString()), maxLogFieldLength),
    stackTrace: stackTrace == null
        ? null
        : redactStackTrace(stackTrace.toString()),
  );
  _logBuffer.add(entry);
  if (_logBuffer.length > logBufferMaxEntries) {
    _logBuffer.removeRange(0, _logBuffer.length - logBufferMaxEntries);
  }
  // Console: everything in debug builds, warnings and above in release.
  if (kDebugMode || level.index >= LogLevel.warning.index) {
    developer.log(
      entry.toString(),
      name: 'pantry_app',
      level: _consoleLevel(level),
    );
  }
  _entrySink?.call(entry);
}

/// Logs a debug message (console output in debug builds only).
void logDebug(String message, {String tag = defaultLogTag}) =>
    _emit(LogLevel.debug, tag, message);

/// Logs an informational message.
void logInfo(String message, {String tag = defaultLogTag}) =>
    _emit(LogLevel.info, tag, message);

/// Logs a warning message, optionally with an [error] and [stackTrace].
void logWarning(
  String message, {
  String tag = defaultLogTag,
  Object? error,
  StackTrace? stackTrace,
}) =>
    _emit(LogLevel.warning, tag, message, error: error, stackTrace: stackTrace);

/// Logs an error message together with an optional [error] and [stackTrace].
///
/// The message and error are redacted (secrets/PII) and truncated before
/// being stored.
void logError(
  String message, {
  String tag = defaultLogTag,
  Object? error,
  StackTrace? stackTrace,
}) => _emit(LogLevel.error, tag, message, error: error, stackTrace: stackTrace);

/// Logs a fatal, unhandled error (crash capture). Defaults to the `crash` tag.
void logFatal(
  String message, {
  String tag = 'crash',
  Object? error,
  StackTrace? stackTrace,
}) => _emit(LogLevel.fatal, tag, message, error: error, stackTrace: stackTrace);

/// Records a breadcrumb (navigation, lifecycle, connectivity, network
/// status) for context around later errors. Redacted and capped at
/// [breadcrumbMaxEntries].
void addBreadcrumb(String breadcrumb) {
  final line = truncate(redact(breadcrumb), maxLogFieldLength);
  _breadcrumbs.add(line);
  if (_breadcrumbs.length > breadcrumbMaxEntries) {
    _breadcrumbs.removeRange(0, _breadcrumbs.length - breadcrumbMaxEntries);
  }
}

/// Returns an unmodifiable snapshot of the in-memory log ring buffer.
List<LogEntry> snapshotLogBuffer() => List<LogEntry>.unmodifiable(_logBuffer);

/// Returns an unmodifiable snapshot of the breadcrumbs.
List<String> snapshotBreadcrumbs() => List<String>.unmodifiable(_breadcrumbs);

/// Clears the ring buffer, breadcrumbs and sink. Used by tests.
void clearLogState() {
  _logBuffer.clear();
  _breadcrumbs.clear();
  _entrySink = null;
}
