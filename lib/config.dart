/// Public, non-secret configuration constants.
///
/// Only values that are safe to ship inside the app live here. Credentials
/// never belong in this file — they come from `--dart-define` build flags
/// set by CI (see `off_submit_service.dart`).
class AppConfig {
  AppConfig._();

  /// GitHub repository owner that receives in-app feedback issues.
  static const String githubOwner = 'Thigas-Tech';

  /// GitHub repository that receives in-app feedback issues.
  static const String githubRepo = 'pantry_app';

  /// Public contact email used as the `mailto:` fallback for feedback.
  static const String feedbackEmail = 'pantry-feedback@thigas.tech';

  /// Base URL for creating a new issue in the feedback repository.
  static String get githubNewIssueUrl =>
      'https://github.com/$githubOwner/$githubRepo/issues/new';

  /// URL of the privacy policy shown from the Settings screen.
  static const String privacyPolicyUrl =
      'https://github.com/$githubOwner/$githubRepo/blob/main/PRIVACY_POLICY.md';
}
