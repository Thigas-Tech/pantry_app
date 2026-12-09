/// Loads the localized what's-new entries from assets and tracks the last seen
/// app version in SharedPreferences, so the changelog sheet opens once per
/// update.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pantry_app/models/changelog_entry.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads the localized "what's new" entries and tracks which app version the
/// user has already seen, so the changelog sheet opens once per update.
class ChangelogService {
  /// Creates the service. [packageInfo], [prefs] and [languageCode] are
  /// injectable for tests; [languageCode] picks the changelog asset file
  /// (`en`, `pt`; unknown codes fall back to `en`).
  ChangelogService({
    PackageInfo? packageInfo,
    SharedPreferences? prefs,
    String languageCode = 'en',
  }) : _packageInfo = packageInfo,
       _prefs = prefs,
       _languageCode = languageCode;

  final PackageInfo? _packageInfo;
  final SharedPreferences? _prefs;
  final String _languageCode;

  /// The current app version as `version+buildNumber` (for example
  /// `1.0.0+101`).
  Future<String> currentVersion() async {
    final info = _packageInfo ?? await PackageInfo.fromPlatform();
    return '${info.version}+${info.buildNumber}';
  }

  /// The semver part of [version] (for example `1.0.0+101` → `1.0.0`).
  static String semverOf(String version) => version.split('+').first;

  /// Entries newer than [lastSeenSemver], oldest first.
  Future<List<ChangelogEntry>> unseenEntries(String lastSeenSemver) async {
    final all = await loadEntries(languageCode: _languageCode);
    return all
        .where((e) => _compareSemver(e.version, lastSeenSemver) > 0)
        .toList();
  }

  /// Loads and parses all entries from the asset for [languageCode].
  Future<List<ChangelogEntry>> loadEntries({
    required String languageCode,
  }) async {
    final path = 'assets/changelog/whats_new_$languageCode.json';
    try {
      final raw = await rootBundle.loadString(path);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final entries = json['entries'] as List<dynamic>? ?? [];
      return entries
          .map((e) => ChangelogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object catch (error, stackTrace) {
      // rootBundle throws FlutterError on missing assets, hence catch (Object).
      logError(
        'Failed to load changelog asset $path',
        tag: 'changelog',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// The version string the user last saw the changelog for, or '' on first
  /// install (meaning: show nothing automatically).
  Future<String> lastSeenVersion() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.getString(SettingsKeys.changelogLastSeenVersion) ?? '';
  }

  /// Persists [version] as the last seen one.
  Future<void> markSeen(String version) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(SettingsKeys.changelogLastSeenVersion, version);
  }

  /// Compares two semver strings numerically: returns > 0 when [a] is newer.
  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map(int.tryParse).toList();
    final pb = b.split('.').map(int.tryParse).toList();
    for (var i = 0; i < 3; i++) {
      final da = i < pa.length ? pa[i] ?? 0 : 0;
      final db = i < pb.length ? pb[i] ?? 0 : 0;
      if (da != db) return da.compareTo(db);
    }
    return 0;
  }
}
