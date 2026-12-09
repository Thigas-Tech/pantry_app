/// Bottom sheet listing changelog entries; shown automatically on the first
/// launch after an update, or manually from Settings.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/changelog_entry.dart';
import 'package:pantry_app/providers/changelog_provider.dart';

/// Bottom sheet listing changelog entries. Shown automatically on the first
/// launch after an update, or manually from Settings.
class WhatsNewSheet extends ConsumerWidget {
  /// Creates the sheet showing [entries].
  const WhatsNewSheet({required this.entries, super.key});

  /// The entries to display, oldest first.
  final List<ChangelogEntry> entries;

  /// Shows the sheet for [entries]. Dismissing it marks the current app
  /// version as seen.
  static Future<void> show(
    BuildContext context, {
    required List<ChangelogEntry> entries,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => WhatsNewSheet(entries: entries),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.whatsNewTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final entry in entries) ...[
                    Text(
                      'v${entry.version} — ${entry.title}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    for (final change in entry.changes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• '),
                            Expanded(child: Text(change)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
            FilledButton(
              onPressed: () async {
                final version = await ref.read(appVersionProvider.future);
                await ref.read(markChangelogSeenProvider)(version);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(l10n.whatsNewDismiss),
            ),
          ],
        ),
      ),
    );
  }
}
