/// Unit tests for the feedback offline outbox DAO (enqueue, due retries, status
/// transitions).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/feedback_queue_dao.dart';
import 'package:pantry_app/models/feedback_report.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late DatabaseHelper helper;
  late FeedbackQueueDao dao;

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    dao = const FeedbackQueueDao();
  });

  FeedbackReport report({String title = 'Crash on scan'}) => FeedbackReport(
    type: FeedbackType.bug,
    title: title,
    description: 'It crashes when I scan',
    createdAt: 1,
  );

  test('fresh database has schema v5 with the feedback_queue table', () async {
    final db = await helper.database;
    expect(await db.getVersion(), 5);
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='feedback_queue'",
    );
    expect(rows, hasLength(1));
  });

  test('enqueue assigns an id and countPending reflects it', () async {
    final db = await helper.database;
    final queued = await dao.enqueue(db, report());
    expect(queued.id, isNotNull);
    expect(await dao.countPending(db), 1);
    expect((await dao.pending(db)).single.title, 'Crash on scan');
  });

  test('retryable returns pending and failed, oldest first', () async {
    final db = await helper.database;
    final first = await dao.enqueue(db, report(title: 'A'));
    final second = await dao.enqueue(
      db,
      const FeedbackReport(
        type: FeedbackType.bug,
        title: 'B',
        description: 'Second report',
        createdAt: 2,
      ),
    );
    await dao.recordAttempt(
      db,
      second.id!,
      'failed',
      attempts: 5,
      lastAttemptAt: 99,
    );
    final retryable = await dao.retryable(db);
    expect(retryable.map((r) => r.title), ['A', 'B']);
    expect(retryable.singleWhere((r) => r.title == 'B').status, 'failed');
    expect(await dao.countPending(db), 1);
    expect(first.id, isNotNull);
  });

  test('recordAttempt updates status, attempts and last_attempt_at', () async {
    final db = await helper.database;
    final queued = await dao.enqueue(db, report());
    await dao.recordAttempt(
      db,
      queued.id!,
      'pending',
      attempts: 1,
      lastAttemptAt: 12345,
    );
    final stored = (await dao.retryable(db)).single;
    expect(stored.attempts, 1);
    expect(stored.lastAttemptAt, 12345);
    expect(stored.status, 'pending');
  });

  test('delete removes the row (after successful delivery)', () async {
    final db = await helper.database;
    final queued = await dao.enqueue(db, report());
    await dao.delete(db, queued.id!);
    expect(await dao.countPending(db), 0);
    expect(await dao.retryable(db), isEmpty);
  });

  test('FeedbackType.parse falls back to other for unknown values', () {
    expect(FeedbackType.parse('bug'), FeedbackType.bug);
    expect(FeedbackType.parse('nonsense'), FeedbackType.other);
    expect(FeedbackType.parse(null), FeedbackType.other);
    expect(FeedbackType.feature.issueTemplate, 'feature_request.yml');
  });
}
