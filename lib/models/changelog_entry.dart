/// One version's what's-new entry, parsed from
/// `assets/changelog/whats_new_<lang>.json`.
library;

/// One version's changelog entry, parsed from
/// `assets/changelog/whats_new_<lang>.json`.
class ChangelogEntry {
  /// Creates an entry.
  const ChangelogEntry({
    required this.version,
    required this.title,
    required this.changes,
  });

  /// Parses the JSON schema shared by all locale files.
  factory ChangelogEntry.fromJson(Map<String, dynamic> json) => ChangelogEntry(
    version: json['version'] as String? ?? '',
    title: json['title'] as String? ?? '',
    changes: (json['changes'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
  );

  /// Semver-ish version, for example "1.0.0" (build number stripped).
  final String version;

  /// Localized headline for the version.
  final String title;

  /// Localized bullet points.
  final List<String> changes;
}
