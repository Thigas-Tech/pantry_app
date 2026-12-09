/// Unit tests for the feedback delivery service: issue-URL building, mailto
/// fallback and offline queueing (mocktail).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/feedback_queue_dao.dart';
import 'package:pantry_app/models/feedback_report.dart';
import 'package:pantry_app/services/feedback_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockLauncher extends Mock implements UrlLauncher {}

void main() {
  setUpAll(sqfliteFfiInit);

  late DatabaseHelper helper;
  late _MockLauncher launcher;
  late FeedbackService service;

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    launcher = _MockLauncher();
    service = FeedbackService(launcher: launcher);
  });

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.invalid'));
  });

  FeedbackReport report({
    String? diagnostics,
    String title = 'Crash on scan',
  }) => FeedbackReport(
    type: FeedbackType.bug,
    title: title,
    description: 'It crashes when I scan a barcode',
    diagnostics: diagnostics,
    createdAt: 1000,
  );

  group('buildIssueUri', () {
    test('maps type to the issue form template and fills fields by id', () {
      final uri = service.buildIssueUri(report(diagnostics: 'app 1.0.0'));
      expect(
        uri.toString(),
        startsWith('https://github.com/Thigas-Tech/pantry_app/issues/new?'),
      );
      expect(uri.queryParameters['template'], 'bug_report.yml');
      expect(uri.queryParameters['title'], 'Crash on scan');
      expect(
        uri.queryParameters['description'],
        'It crashes when I scan a barcode',
      );
      expect(uri.queryParameters['diagnostics'], 'app 1.0.0');
      // Labels must NEVER be in the query string (404 for regular users).
      expect(uri.queryParameters.containsKey('labels'), isFalse);
    });

    test('feature type uses the feature_request template', () {
      final uri = service.buildIssueUri(
        const FeedbackReport(
          type: FeedbackType.feature,
          title: 'Dark theme',
          description: 'Please add a dark theme option',
          createdAt: 1,
        ),
      );
      expect(uri.queryParameters['template'], 'feature_request.yml');
      expect(uri.queryParameters.containsKey('diagnostics'), isFalse);
    });

    test('long fields are truncated to maxFieldChars (414 protection)', () {
      final uri = service.buildIssueUri(report(diagnostics: 'd' * 10000));
      expect(
        uri.queryParameters['diagnostics']!.length,
        lessThanOrEqualTo(FeedbackService.maxFieldChars + 20),
      );
    });
  });

  group('buildMailtoUri', () {
    test('builds an RFC 6068 mailto with encoded subject and body', () {
      final uri = service.buildMailtoUri(report());
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'pantry-feedback@thigas.tech');
      expect(uri.queryParameters['subject'], '[bug] Crash on scan');
      expect(
        uri.queryParameters['body'],
        contains('It crashes when I scan a barcode'),
      );
    });
  });

  group('submit', () {
    test('online + launch succeeds -> delivered, nothing queued', () async {
      when(() => launcher.launchExternal(any())).thenAnswer((_) async => true);
      final db = await helper.database;
      final result = await service.submit(db, report(), online: true);
      expect(result, FeedbackSubmitResult.delivered);
      expect(await const FeedbackQueueDao().countPending(db), 0);
      verify(() => launcher.launchExternal(any())).called(1);
    });

    test('online but issue URL fails -> falls back to mailto', () async {
      var calls = 0;
      when(() => launcher.launchExternal(any())).thenAnswer((_) async {
        calls++;
        return calls == 2; // first (issue) fails, second (mailto) works
      });
      final db = await helper.database;
      final result = await service.submit(db, report(), online: true);
      expect(result, FeedbackSubmitResult.delivered);
      verify(() => launcher.launchExternal(any())).called(2);
    });

    test('offline -> queuedOffline and enqueued as pending', () async {
      final db = await helper.database;
      final result = await service.submit(db, report(), online: false);
      expect(result, FeedbackSubmitResult.queuedOffline);
      expect(await const FeedbackQueueDao().countPending(db), 1);
      verifyNever(() => launcher.launchExternal(any()));
    });

    test(
      'online but both launches fail -> queuedFailed and enqueued',
      () async {
        when(
          () => launcher.launchExternal(any()),
        ).thenAnswer((_) async => false);
        final db = await helper.database;
        final result = await service.submit(db, report(), online: true);
        expect(result, FeedbackSubmitResult.queuedFailed);
        expect(await const FeedbackQueueDao().countPending(db), 1);
      },
    );
  });

  group('flushQueue', () {
    test('delivers queued reports and deletes them', () async {
      when(() => launcher.launchExternal(any())).thenAnswer((_) async => true);
      final db = await helper.database;
      const dao = FeedbackQueueDao();
      await dao.enqueue(db, report());
      await dao.enqueue(db, report(title: 'Second'));
      final delivered = await service.flushQueue(db);
      expect(delivered, 2);
      expect(await dao.retryable(db), isEmpty);
    });

    test(
      'respects backoff: a recently attempted report is not retried',
      () async {
        var launchCalls = 0;
        when(() => launcher.launchExternal(any())).thenAnswer((_) async {
          launchCalls++;
          return false;
        });
        final db = await helper.database;
        const dao = FeedbackQueueDao();
        await dao.enqueue(db, report());
        final now = DateTime.now().millisecondsSinceEpoch;
        // First flush attempt fails (issue URL + mailto = 2 launch calls) and
        // stamps attempts=1, lastAttemptAt=now.
        expect(await service.flushQueue(db, nowMillis: now), 0);
        expect(launchCalls, 2);
        // Immediately after: backoff not elapsed -> no new attempt.
        expect(await service.flushQueue(db, nowMillis: now + 1000), 0);
        expect(launchCalls, 2);
        // Backoff for attempts=1 is 10 minutes: at +6 min still no retry.
        expect(await service.flushQueue(db, nowMillis: now + 6 * 60 * 1000), 0);
        expect(launchCalls, 2);
        // After the backoff elapsed (+11 min) the report is retried.
        expect(
          await service.flushQueue(db, nowMillis: now + 11 * 60 * 1000),
          0,
        );
        expect(launchCalls, 4);
      },
    );

    test('dead-letters after maxAttempts failures', () async {
      when(() => launcher.launchExternal(any())).thenAnswer((_) async => false);
      final db = await helper.database;
      const dao = FeedbackQueueDao();
      final queued = await dao.enqueue(db, report());
      var now = 1000000;
      for (var i = 0; i < FeedbackService.maxAttempts; i++) {
        await service.flushQueue(db, nowMillis: now);
        now += 3 * 60 * 60 * 1000; // well past any backoff
      }
      final stored = (await dao.retryable(
        db,
      )).singleWhere((r) => r.id == queued.id);
      expect(stored.status, 'failed');
      expect(stored.attempts, FeedbackService.maxAttempts);
    });
  });
}
