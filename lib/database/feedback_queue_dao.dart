/// CRUD for the feedback_queue table, the offline outbox for in-app feedback
/// reports.
library;

import 'package:pantry_app/models/feedback_report.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the `feedback_queue` table — the offline outbox for
/// in-app feedback reports.
class FeedbackQueueDao {
  /// Creates the DAO.
  const FeedbackQueueDao();

  /// Enqueues a report with status 'pending' and returns it with its new id.
  Future<FeedbackReport> enqueue(DatabaseExecutor db, FeedbackReport r) async {
    final id = await db.insert('feedback_queue', r.toMap());
    return FeedbackReport(
      id: id,
      type: r.type,
      title: r.title,
      description: r.description,
      diagnostics: r.diagnostics,
      createdAt: r.createdAt,
    );
  }

  /// Lists reports that can be (re)tried — status 'pending' or dead-letter
  /// 'failed' — oldest first.
  Future<List<FeedbackReport>> retryable(DatabaseExecutor db) async {
    final rows = await db.query(
      'feedback_queue',
      where: "status IN ('pending', 'failed')",
      orderBy: 'created_at ASC',
    );
    return rows.map(FeedbackReport.fromMap).toList();
  }

  /// Lists pending reports, oldest first.
  Future<List<FeedbackReport>> pending(DatabaseExecutor db) async {
    final rows = await db.query(
      'feedback_queue',
      where: "status = 'pending'",
      orderBy: 'created_at ASC',
    );
    return rows.map(FeedbackReport.fromMap).toList();
  }

  /// Counts pending reports (for the Settings badge).
  Future<int> countPending(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS n FROM feedback_queue WHERE status = 'pending'",
    );
    return rows.isEmpty ? 0 : (rows.first['n'] as num? ?? 0).toInt();
  }

  /// Records a delivery attempt: increments [attempts], stamps
  /// [lastAttemptAt] and sets [status].
  Future<void> recordAttempt(
    DatabaseExecutor db,
    int id,
    String status, {
    required int attempts,
    required int lastAttemptAt,
  }) => db.update(
    'feedback_queue',
    {'status': status, 'attempts': attempts, 'last_attempt_at': lastAttemptAt},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Deletes a report from the queue (after successful delivery).
  Future<void> delete(DatabaseExecutor db, int id) =>
      db.delete('feedback_queue', where: 'id = ?', whereArgs: [id]);
}
