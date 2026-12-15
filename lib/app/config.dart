/// Static product configuration.
abstract final class AppConfig {
  static const supportEmail = 'contact@torcdigital.fr';
  static const privacyUrl = 'https://torcdigital.fr/privacy-policy/';
  static const termsUrl = 'https://torcdigital.fr/terms-and-conditions/';
  static const inviteBaseUrl = 'https://prepcivic.com';

  /// Sign in with Apple / Google need provider setup in the Firebase console,
  /// an Apple Services ID and the Google reversed client ID in Info.plist.
  /// Keep disabled until that configuration exists (see docs/ARCHITECTURE.md).
  /// App Store rule 4.8: if Google is enabled, Apple must be enabled too.
  static const socialSignInEnabled = false;

  /// Daily practice goal shown on Home.
  static const dailyGoal = 10;
}
