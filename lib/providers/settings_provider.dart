/// Riverpod providers for user settings persisted in SharedPreferences: theme
/// mode, locale, notifications, Pro state and related flags.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/models/pro_entitlement.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keys used in [SharedPreferences].
class SettingsKeys {
  SettingsKeys._();

  /// Theme mode: 'system', 'light' or 'dark'.
  static const themeMode = 'settings_theme_mode';

  /// App locale: 'en' or 'pt'; absent means system locale.
  static const locale = 'settings_locale';

  /// Whether expiry notifications are enabled.
  static const notificationsEnabled = 'settings_notifications_enabled';

  /// Active pantry id.
  static const activeInventoryId = 'active_inventory_id';

  /// App version (`version+build`) for which the changelog was last shown.
  static const changelogLastSeenVersion = 'changelog_last_seen_version';

  /// JSON-serialized [ProEntitlement] (local Pro purchase cache).
  static const entitlementPro = 'entitlement_pro';
}

/// Exposes [SharedPreferences] as a provider.
final sharedPreferencesProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);

/// The current theme mode, persisted across launches.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Notifier backing [themeModeProvider].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    state = _fromString(prefs.getString(SettingsKeys.themeMode));
  }

  /// Sets and persists a new theme mode.
  Future<void> set(ThemeMode mode) async {
    state = mode;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(SettingsKeys.themeMode, _toString(mode));
  }

  static ThemeMode _fromString(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static String _toString(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
}

/// The current app locale, persisted across launches. Null = system locale.
final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
);

/// Notifier backing [localeProvider].
class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final code = prefs.getString(SettingsKeys.locale);
    state = code == null ? null : Locale(code);
  }

  /// Sets and persists a new locale (null restores the system locale).
  Future<void> set(Locale? locale) async {
    state = locale;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (locale == null) {
      await prefs.remove(SettingsKeys.locale);
    } else {
      await prefs.setString(SettingsKeys.locale, locale.languageCode);
    }
  }
}

/// Whether expiry notifications are enabled, persisted across launches.
final notificationsEnabledProvider =
    NotifierProvider<NotificationsEnabledNotifier, bool>(
      NotificationsEnabledNotifier.new,
    );

/// Notifier backing [notificationsEnabledProvider].
class NotificationsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    state = prefs.getBool(SettingsKeys.notificationsEnabled) ?? true;
  }

  /// Sets and persists the flag.
  Future<void> set({required bool enabled}) async {
    state = enabled;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(SettingsKeys.notificationsEnabled, enabled);
  }
}
