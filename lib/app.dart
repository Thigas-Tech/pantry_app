/// Root widget of the app: MaterialApp with theme, locale resolution (en/pt
/// with system-locale fallback) and the [PantryShell] navigation.
/// Also wires diagnostics — a NavigatorObserver recording route breadcrumbs and
/// an AppLifecycleListener flushing the log file on pause.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/ads_provider.dart';
import 'package:pantry_app/providers/diagnostics_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/screens/pantry_shell.dart';
import 'package:pantry_app/utils/logger.dart';

/// Root widget of the Pantry App: theme (Material You capable), locale and
/// the navigation shell.
///
/// Also wires diagnostics: a [NavigatorObserver] recording route names as
/// breadcrumbs and an [AppLifecycleListener] recording lifecycle transitions
/// and flushing the log file when the app goes to the background.
class PantryApp extends ConsumerStatefulWidget {
  /// Creates the root widget.
  const PantryApp({super.key});

  @override
  ConsumerState<PantryApp> createState() => _PantryAppState();
}

class _PantryAppState extends ConsumerState<PantryApp> {
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Re-ask Play Billing for past purchases on every launch (required for
    // non-consumables); the notifier never throws and no-ops off Android.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(entitlementProvider.notifier).restore());
        // Consent first, then ads SDK (no-op when consent is missing).
        unawaited(ref.read(adsBootProvider.future));
      }
    });
    _lifecycleListener = AppLifecycleListener(
      onStateChange: (state) {
        addBreadcrumb('lifecycle:${state.name}');
        if (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden ||
            state == AppLifecycleState.detached) {
          // Guarantee pending log lines reach the disk in the background.
          unawaited(ref.read(logFileWriterProvider).flush());
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    const seed = Color(0xFF6750A4);
    return MaterialApp(
      title: 'Pantry App',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [_LoggingNavigatorObserver()],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Fall back to English when the device locale is not supported yet.
      localeResolutionCallback: (deviceLocale, supported) {
        if (deviceLocale == null) return const Locale('en');
        for (final locale in supported) {
          if (locale.languageCode == deviceLocale.languageCode) return locale;
        }
        return const Locale('en');
      },
      home: const PantryShell(),
    );
  }
}

/// Records navigation events as breadcrumbs.
///
/// Only route *names* are recorded — never route arguments, which may carry
/// user data.
class _LoggingNavigatorObserver extends NavigatorObserver {
  String _name(Route<dynamic> route) =>
      route.settings.name ?? route.runtimeType.toString();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    addBreadcrumb('nav:push ${_name(route)}');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    addBreadcrumb('nav:pop ${_name(route)}');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) addBreadcrumb('nav:replace ${_name(newRoute)}');
  }
}
