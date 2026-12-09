/// Riverpod providers for the what's-new changelog: current app version, unseen
/// entries for the active locale, and the mark-as-seen action.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/models/changelog_entry.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/services/changelog_service.dart';

/// Provides the shared [ChangelogService] for the app's current locale.
final changelogServiceProvider = Provider<ChangelogService>((ref) {
  final locale = ref.watch(localeProvider);
  return ChangelogService(languageCode: locale?.languageCode ?? 'en');
});

/// The current app version (`version+build`), e.g. `1.0.0+101`.
final appVersionProvider = FutureProvider<String>(
  (ref) => ref.watch(changelogServiceProvider).currentVersion(),
);

/// Entries newer than the last seen version — what the "what's new" sheet
/// shows after an update. Empty on first install (lastSeen == '').
final unseenChangelogProvider = FutureProvider<List<ChangelogEntry>>((
  ref,
) async {
  final service = ref.watch(changelogServiceProvider);
  final lastSeen = await service.lastSeenVersion();
  // First install (lastSeen ''): nothing to show automatically.
  if (lastSeen.isEmpty) return const [];
  return service.unseenEntries(ChangelogService.semverOf(lastSeen));
});

/// All changelog entries for the manual "What's new" entry in Settings.
final allChangelogEntriesProvider = FutureProvider<List<ChangelogEntry>>((
  ref,
) async {
  final service = ref.watch(changelogServiceProvider);
  return service.loadEntries(
    languageCode: ref.watch(localeProvider)?.languageCode ?? 'en',
  );
});

/// Marks the given version as seen, dismissing the sheet for it.
final markChangelogSeenProvider = Provider<Future<void> Function(String)>(
  (ref) => (version) async {
    await ref.read(changelogServiceProvider).markSeen(version);
    ref.invalidate(unseenChangelogProvider);
  },
);
