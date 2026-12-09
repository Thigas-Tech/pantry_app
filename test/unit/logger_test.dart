/// Unit tests for the structured in-memory logger (levels, buffer cap,
/// breadcrumbs).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/utils/logger.dart';

void main() {
  setUp(clearLogState);
  tearDown(clearLogState);

  group('structured entries', () {
    test('logError stores a redacted entry with tag, error and stack', () {
      logError(
        'login failed for a@b.com',
        tag: 'auth',
        error: Exception('password=secret123'),
        stackTrace: StackTrace.current,
      );
      final entries = snapshotLogBuffer();
      expect(entries, hasLength(1));
      final entry = entries.single;
      expect(entry.level, LogLevel.error);
      expect(entry.tag, 'auth');
      expect(entry.message, contains(redactedMarker));
      expect(entry.message, isNot(contains('a@b.com')));
      expect(entry.error, contains(redactedMarker));
      expect(entry.error, isNot(contains('secret123')));
      expect(entry.stackTrace, isNotNull);
      expect(entry.toJson()['level'], 'error');
    });

    test('log levels map to distinct LogLevel values', () {
      logDebug('d');
      logInfo('i');
      logWarning('w');
      logFatal('f');
      final levels = snapshotLogBuffer().map((e) => e.level).toList();
      expect(levels, [
        LogLevel.debug,
        LogLevel.info,
        LogLevel.warning,
        LogLevel.fatal,
      ]);
    });

    test('messages are truncated to maxLogFieldLength', () {
      logInfo('a' * 1000);
      expect(
        snapshotLogBuffer().single.message.length,
        lessThanOrEqualTo(maxLogFieldLength + '[truncated]'.length + 1),
      );
    });
  });

  group('ring buffer caps', () {
    test('log buffer is capped at logBufferMaxEntries', () {
      for (var i = 0; i < logBufferMaxEntries + 50; i++) {
        logInfo('m$i');
      }
      final entries = snapshotLogBuffer();
      expect(entries, hasLength(logBufferMaxEntries));
      expect(entries.first.message, 'm50');
      expect(entries.last.message, 'm${logBufferMaxEntries + 49}');
    });

    test('breadcrumbs are redacted and capped at breadcrumbMaxEntries', () {
      for (var i = 0; i < breadcrumbMaxEntries + 10; i++) {
        addBreadcrumb('nav:push screen$i user$i@mail.com');
      }
      final crumbs = snapshotBreadcrumbs();
      expect(crumbs, hasLength(breadcrumbMaxEntries));
      expect(crumbs.first, contains('screen10'));
      expect(crumbs.every((c) => !c.contains('@mail.com')), isTrue);
    });
  });

  group('sink', () {
    test('installed sink receives every entry, clear removes it', () {
      LogEntry? received;
      setLogEntrySink((entry) => received = entry);
      logWarning('hello', tag: 'test');
      expect(received?.message, 'hello');
      expect(received?.tag, 'test');
      setLogEntrySink(null);
      logWarning('ignored');
      expect(received?.message, 'hello');
    });
  });
}

const String redactedMarker = '[REDACTED]';
