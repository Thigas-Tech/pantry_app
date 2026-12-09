/// In-app feedback form (bug / feature / other) with an optional redacted
/// diagnostics attachment; delivered as a pre-filled GitHub issue in the user's
/// browser (mailto fallback), queued offline when needed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/feedback_report.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/diagnostics_provider.dart';
import 'package:pantry_app/providers/feedback_provider.dart';
import 'package:pantry_app/services/feedback_service.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// In-app feedback form: bug reports and feature requests, delivered as a
/// pre-filled GitHub issue opened by the user's own browser (no tokens, no
/// proxy). Reports that cannot be handed off right now are kept in the
/// offline queue and flushed automatically. See
/// `docs/plans/feedback-impl-plan.md`.
class FeedbackScreen extends ConsumerStatefulWidget {
  /// Creates the feedback screen.
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  FeedbackType _type = FeedbackType.bug;

  // LGPD: diagnostics are opt-in per submission, default OFF.
  bool _includeDiagnostics = false;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final l10n = AppLocalizations.of(context);
      final db = await ref.read(databaseProvider.future);
      final online = await ref.read(isOnlineProvider.future);
      final diagnostics = _includeDiagnostics
          ? await ref.read(diagnosticsBundleProvider.future)
          : null;
      final report = FeedbackReport(
        type: _type,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        diagnostics: diagnostics,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      final result = await ref
          .read(feedbackServiceProvider)
          .submit(db, report, online: online);
      if (!mounted) return;
      switch (result) {
        case FeedbackSubmitResult.delivered:
          SnackbarHelper.show(context, l10n.feedbackDelivered);
        case FeedbackSubmitResult.queuedOffline:
          SnackbarHelper.show(context, l10n.feedbackQueuedOffline);
        case FeedbackSubmitResult.queuedFailed:
          SnackbarHelper.show(context, l10n.feedbackQueuedFailed);
      }
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (error, stackTrace) {
      logError(
        'Feedback submit failed',
        tag: 'feedback',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackbarHelper.showError(
          context,
          AppLocalizations.of(context).feedbackError,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sendFeedback)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.feedbackType,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SegmentedButton<FeedbackType>(
              segments: [
                ButtonSegment(
                  value: FeedbackType.bug,
                  label: Text(l10n.feedbackTypeBug),
                  icon: const Icon(Icons.bug_report_outlined),
                ),
                ButtonSegment(
                  value: FeedbackType.feature,
                  label: Text(l10n.feedbackTypeFeature),
                  icon: const Icon(Icons.lightbulb_outline),
                ),
                ButtonSegment(
                  value: FeedbackType.other,
                  label: Text(l10n.feedbackTypeOther),
                  icon: const Icon(Icons.chat_outlined),
                ),
              ],
              selected: <FeedbackType>{_type},
              onSelectionChanged: (selection) =>
                  setState(() => _type = selection.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(labelText: l10n.feedbackTitleLabel),
              maxLength: 120,
              validator: (value) => value == null || value.trim().length < 5
                  ? l10n.feedbackTitleTooShort
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: l10n.feedbackDescriptionLabel,
              ),
              maxLines: 6,
              maxLength: 2000,
              validator: (value) => value == null || value.trim().length < 10
                  ? l10n.feedbackDescriptionTooShort
                  : null,
            ),
            SwitchListTile(
              title: Text(l10n.feedbackIncludeDiagnostics),
              subtitle: Text(l10n.feedbackIncludeDiagnosticsSubtitle),
              value: _includeDiagnostics,
              onChanged: (v) => setState(() => _includeDiagnostics = v),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.feedbackPrivacyNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _submitting ? l10n.feedbackSending : l10n.feedbackSend,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
