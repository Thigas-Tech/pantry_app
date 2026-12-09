/// A feedback report in the offline outbox: type, message, optional redacted
/// diagnostics bundle, status and retry counter.
library;

/// Kind of feedback report. Each value maps to an issue form template on
/// GitHub (see `.github/ISSUE_TEMPLATE/`).
enum FeedbackType {
  /// Bug report (`bug_report.yml`, label `bug`).
  bug,

  /// Feature request (`feature_request.yml`, label `enhancement`).
  feature,

  /// General feedback (`feedback.yml`, label `from-app`).
  other;

  /// The issue form template file for this type.
  String get issueTemplate => switch (this) {
    FeedbackType.bug => 'bug_report.yml',
    FeedbackType.feature => 'feature_request.yml',
    FeedbackType.other => 'feedback.yml',
  };

  /// Parses a stored string back into a [FeedbackType], defaulting to
  /// [FeedbackType.other] for unknown values.
  static FeedbackType parse(String? value) {
    for (final type in FeedbackType.values) {
      if (type.name == value) return type;
    }
    return FeedbackType.other;
  }
}

/// A user feedback report (bug / feature request / other), queued locally
/// until it can be delivered to the developer as a pre-filled GitHub issue.
class FeedbackReport {
  /// Creates a report.
  const FeedbackReport({
    required this.type,
    required this.title,
    required this.description,
    required this.createdAt,
    this.diagnostics,
    this.id,
    this.status = 'pending',
    this.attempts = 0,
    this.lastAttemptAt = 0,
  });

  /// Creates a report from a SQLite row.
  factory FeedbackReport.fromMap(Map<String, Object?> map) => FeedbackReport(
    id: map['id'] as int?,
    type: FeedbackType.parse(map['type'] as String?),
    title: map['title'] as String? ?? '',
    description: map['description'] as String? ?? '',
    diagnostics: map['diagnostics'] as String?,
    status: map['status'] as String? ?? 'pending',
    attempts: map['attempts'] as int? ?? 0,
    lastAttemptAt: map['last_attempt_at'] as int? ?? 0,
    createdAt: map['created_at'] as int? ?? 0,
  );

  /// Database id (null before the first insert).
  final int? id;

  /// The kind of report.
  final FeedbackType type;

  /// Short summary (min 5 chars).
  final String title;

  /// Long description (min 10 chars).
  final String description;

  /// Optional diagnostics block (app version, OS, device, recent logs),
  /// included only with explicit user consent (LGPD opt-in).
  final String? diagnostics;

  /// Queue status: 'pending', 'sent' or 'failed' (dead letter).
  final String status;

  /// How many delivery attempts were made.
  final int attempts;

  /// Unix epoch milliseconds of the last delivery attempt (0 = never).
  final int lastAttemptAt;

  /// Unix epoch milliseconds when the report was created.
  final int createdAt;

  /// Converts the report to a SQLite row (without the id on insert).
  Map<String, Object?> toMap() => {
    'type': type.name,
    'title': title,
    'description': description,
    'diagnostics': diagnostics,
    'status': status,
    'attempts': attempts,
    'last_attempt_at': lastAttemptAt,
    'created_at': createdAt,
  };
}
