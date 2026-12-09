/// Settings: theme, locale, notifications, ads consent, Pro and backup,
/// changelog, feedback and privacy (wipe fiscal data).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/config.dart';
import 'package:pantry_app/database/receipt_dao.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/ads_provider.dart';
import 'package:pantry_app/providers/backup_provider.dart';
import 'package:pantry_app/providers/changelog_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/feedback_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/screens/feedback_screen.dart';
import 'package:pantry_app/screens/manage_inventories_screen.dart';
import 'package:pantry_app/screens/pro_screen.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';
import 'package:pantry_app/widgets/whats_new_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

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
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: Text(l10n.sendFeedback),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(l10n.settingsPro),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ProScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: Text(l10n.settingsRestorePurchases),
            onTap: () async {
              final ok = await ref.read(entitlementProvider.notifier).restore();
              if (context.mounted) {
                SnackbarHelper.show(
                  context,
                  ok ? l10n.proRestoreDone : l10n.proRestoreUnavailable,
                );
              }
            },
          ),
          ref
              .watch(pendingFeedbackCountProvider)
              .when(
                data: (count) => count > 0
                    ? ListTile(
                        leading: const Icon(Icons.cloud_off_outlined),
                        title: Text(l10n.pendingFeedback(count)),
                        trailing: TextButton(
                          onPressed: () async {
                            final delivered = await ref.read(
                              flushFeedbackQueueProvider,
                            )();
                            if (context.mounted) {
                              SnackbarHelper.show(
                                context,
                                l10n.pendingFeedback(count - delivered),
                              );
                            }
                          },
                          child: Text(l10n.retryNow),
                        ),
                      )
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.privacyPolicy),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => launchUrl(Uri.parse(AppConfig.privacyPolicyUrl)),
          ),
          ListTile(
            leading: const Icon(Icons.ads_click_outlined),
            title: Text(l10n.adsPreferences),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await ref.read(reopenConsentFormProvider.future);
              ref
                ..invalidate(adsConsentProvider)
                ..invalidate(adsBootProvider);
            },
          ),
          if (ref.watch(backupAvailableProvider)) ...[
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: Text(l10n.exportBackup),
              onTap: () async {
                final result = await ref.read(exportBackupProvider.future);
                if (context.mounted && result is BackupExported) {
                  SnackbarHelper.show(context, l10n.backupExported);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore_page_outlined),
              title: Text(l10n.importBackup),
              onTap: () async {
                final result = await ref.read(importBackupProvider.future);
                if (!context.mounted) return;
                SnackbarHelper.show(
                  context,
                  result is BackupImported
                      ? l10n.backupImported
                      : l10n.backupFailed,
                );
              },
            ),
          ],
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(l10n.clearFiscalData),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text(l10n.clearFiscalData),
                  content: Text(l10n.clearFiscalDataConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(l10n.delete),
                    ),
                  ],
                ),
              );
              if (confirm != true || !context.mounted) return;
              final db = await ref.read(databaseProvider.future);
              await const ReceiptDao().clearAllFiscalData(db);
              if (context.mounted) {
                SnackbarHelper.show(context, l10n.fiscalDataCleared);
              }
            },
          ),
        ],
      ),
    );
  }
}
