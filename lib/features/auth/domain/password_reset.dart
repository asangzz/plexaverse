/// Asking for a password-reset link (web parity, Dec 2026 —
/// `POST /mobile/v1/auth/password-reset/request`).
///
/// The server answers the same for every address (no account enumeration),
/// so the app can only ever say "if an account uses it, we sent a link".
/// The link opens the web's set-new-password page: the app has no app links
/// to catch it.
abstract interface class PasswordResetRepository {
  /// Asks the server to email a reset link to [email].
  /// Throws [PasswordResetRefusal] with the words to show.
  Future<void> requestLink(String email);
}

/// Why a reset request did not go: a title and a line, as the web shows them.
class PasswordResetRefusal implements Exception {
  const PasswordResetRefusal(this.title, this.detail, {this.field = false});

  final String title;
  final String detail;

  /// The email itself was refused — show it under the field.
  final bool field;

  static const PasswordResetRefusal tooMany = PasswordResetRefusal(
    'Too many requests.',
    'Wait a minute, then try again.',
  );
  static const PasswordResetRefusal offline = PasswordResetRefusal(
    'Cannot reach Plexaverse.',
    'Check your connection and try again. What you typed is kept.',
  );

  @override
  String toString() => '$title $detail';
}

/// The web's email check: something, an @, something, a dot, something.
bool looksLikeEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
