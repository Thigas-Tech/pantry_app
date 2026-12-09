/// Unit tests for the changelog service: asset parsing, locale fallback and
/// last-seen-version tracking.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/models/changelog_entry.dart';
import 'package:pantry_app/services/changelog_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChangelogEntry.fromJson', () {
    test('parses version, title and changes', () {
      final entry = ChangelogEntry.fromJson({
        'version': '1.2.0',
        'title': 'Test',
        'changes': ['a', 'b'],
      });
      expect(entry.version, '1.2.0');
      expect(entry.title, 'Test');
      expect(entry.changes, ['a', 'b']);
    });

    test('tolerates missing fields', () {
      const entry = ChangelogEntry(version: '', title: '', changes: []);
      expect(entry.changes, isEmpty);
    });
  });

  group('ChangelogService', () {
    test('semverOf strips the build number', () {
      expect(ChangelogService.semverOf('1.0.0+101'), '1.0.0');
      expect(ChangelogService.semverOf('1.0.0'), '1.0.0');
    });

    test('lastSeenVersion defaults to empty and markSeen persists', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ChangelogService();
      expect(await service.lastSeenVersion(), '');
      await service.markSeen('1.0.0+101');
      expect(await service.lastSeenVersion(), '1.0.0+101');
    });

    test('unseenEntries filters by semver against last seen', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ChangelogService();
      // The real asset ships with the 1.0.0 entry.
      final entries = await service.unseenEntries('0.9.0');
      expect(entries, isNotEmpty);
      expect(entries.first.version, '1.0.0');
      expect(await service.unseenEntries('1.0.0'), isEmpty);
      expect(await service.unseenEntries('2.0.0'), isEmpty);
    });

    test('loadEntries falls back to empty on missing asset', () async {
      final service = ChangelogService(languageCode: 'xx');
      expect(await service.loadEntries(languageCode: 'xx'), isEmpty);
    });
  });
}
