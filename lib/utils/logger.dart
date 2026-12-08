import 'dart:developer' as developer;

/// Severity levels for the app logger.
enum LogLevel {
  /// Informational message.
  info,

  /// Warning message.
  warning,

  /// Error message.
  error,
}

/// Logs [message] at [level] to the developer console.
///
/// Verbose output is only emitted in debug builds; in release builds only
/// warnings and errors are kept. Secrets and PII must never be logged.
void logMessage(String message, {LogLevel level = LogLevel.info}) {
  switch (level) {
    case LogLevel.info:
      developer.log(message, name: 'pantry_app', level: 800);
    case LogLevel.warning:
      developer.log(message, name: 'pantry_app', level: 900);
    case LogLevel.error:
      developer.log(message, name: 'pantry_app', level: 1000);
  }
}

/// Logs an informational message. See [logMessage].
void logInfo(String message) => logMessage(message);

/// Logs a warning message. See [logMessage].
void logWarning(String message) => logMessage(message, level: LogLevel.warning);

/// Logs an error message together with an optional [error] object.
void logError(String message, [Object? error, StackTrace? stackTrace]) {
  logMessage(
    error == null ? message : '$message: $error',
    level: LogLevel.error,
  );
  if (error != null) {
    developer.log(
      error.toString(),
      name: 'pantry_app',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
