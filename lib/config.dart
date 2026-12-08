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

  /// Play Billing product id for the monthly Pro subscription.
  ///
  /// Product ids are public values shipped in the binary, so they come from
  /// `--dart-define` build flags (set by CI for release builds), never from
  /// secrets. Empty means monetization is disabled for this build.
  static const String proMonthlyId =
      // ignore: do_not_use_environment — intentional --dart-define usage.
      String.fromEnvironment('PRO_MONTHLY_ID');

  /// Play Billing product id for the yearly Pro subscription.
  static const String proYearlyId =
      // ignore: do_not_use_environment — intentional --dart-define usage.
      String.fromEnvironment('PRO_YEARLY_ID');

  /// Play Billing product id for the lifetime Pro one-time purchase
  /// (a non-consumable).
  static const String proLifetimeId =
      // ignore: do_not_use_environment — intentional --dart-define usage.
      String.fromEnvironment('PRO_LIFETIME_ID');

  /// All Pro product ids; empty entries are filtered out by [proProductIds].
  static List<String> get proProductIds => [
    proMonthlyId,
    proYearlyId,
    proLifetimeId,
  ].where((id) => id.isNotEmpty).toList();
}
