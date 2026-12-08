import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/changelog_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/screens/manage_inventories_screen.dart';
import 'package:pantry_app/widgets/whats_new_sheet.dart';

/// Settings screen: theme, language, notifications and pantry management.
class SettingsScreen extends ConsumerWidget {
  /// Creates the settings screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final notificationsEnabled = ref.watch(notificationsEnabledProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.theme),
            trailing: DropdownButton<ThemeMode>(
              value: themeMode,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text(l10n.themeSystem),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text(l10n.themeLight),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text(l10n.themeDark),
                ),
              ],
              onChanged: (v) {
                if (v != null) ref.read(themeModeProvider.notifier).set(v);
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.language),
            trailing: DropdownButton<String>(
              value: locale?.languageCode ?? 'system',
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  value: 'system',
                  child: Text(l10n.themeSystem),
                ),
                const DropdownMenuItem(value: 'en', child: Text('English')),
                const DropdownMenuItem(value: 'pt', child: Text('Português')),
              ],
              onChanged: (v) {
                ref
                    .read(localeProvider.notifier)
                    .set(v == null || v == 'system' ? null : Locale(v));
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l10n.notifications),
            subtitle: Text(l10n.notificationsSubtitle),
            value: notificationsEnabled,
            onChanged: (v) async {
              await ref
                  .read(notificationsEnabledProvider.notifier)
                  .set(enabled: v);
              if (!v) {
                await ref.read(notificationServiceProvider).cancelAll();
              } else {
                await ref.read(notificationServiceProvider).requestPermission();
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.inventory_outlined),
            title: Text(l10n.pantries),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ManageInventoriesScreen(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined),
            title: Text(l10n.whatsNewTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final entries = await ref.read(
                allChangelogEntriesProvider.future,
              );
              if (context.mounted && entries.isNotEmpty) {
                await WhatsNewSheet.show(context, entries: entries);
              }
            },
          ),
        ],
      ),
    );
  }
}
