/// Centralized snackbar feedback (AGENTS.md rule 5) so styling and duration
/// stay consistent, with undo support for destructive actions.
library;

import 'package:flutter/material.dart';

/// Centralized snackbar helper: every user-facing feedback goes through here
/// so styling and duration stay consistent.
class SnackbarHelper {
  SnackbarHelper._();

  /// Shows a plain informational snackbar.
  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Shows an error snackbar.
  static void showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  /// Shows a snackbar with an action (for example Undo after a destructive
  /// action). The snackbar stays visible until the action is pressed or the
  /// duration elapses.
  static void showWithAction(
    BuildContext context,
    String message, {
    required String actionLabel,
    required VoidCallback onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        action: SnackBarAction(label: actionLabel, onPressed: onAction),
      ),
    );
  }
}
