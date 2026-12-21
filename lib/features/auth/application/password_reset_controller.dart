import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/password_reset_repository.dart';
import '../domain/password_reset.dart';

part 'password_reset_controller.g.dart';

/// Where the "Reset your password" screen is.
sealed class PasswordResetState {
  const PasswordResetState();
}

/// The email form; [refusal] when the last send did not go.
final class PasswordResetAsking extends PasswordResetState {
  const PasswordResetAsking({this.sending = false, this.refusal});

  final bool sending;
  final PasswordResetRefusal? refusal;
}

/// "Check your email" for [email].
final class PasswordResetSent extends PasswordResetState {
  const PasswordResetSent(
    this.email, {
    this.resending = false,
    this.resent = false,
    this.refusal,
  });

  final String email;
  final bool resending;

  /// A resend went: "Sent again." under the link, as the web says it.
  final bool resent;
  final PasswordResetRefusal? refusal;
}

/// The reset-request flow: one send at a time, and a resend from "Check
/// your email" that stays on it.
@riverpod
class PasswordResetController extends _$PasswordResetController {
  @override
  PasswordResetState build() => const PasswordResetAsking();

  Future<void> send(String email) async {
    final PasswordResetState now = state;
    if (now is PasswordResetAsking && now.sending) return;
    final String typed = email.trim();
    if (!looksLikeEmail(typed)) {
      state = const PasswordResetAsking(
        refusal: PasswordResetRefusal(
          'Check the email.',
          'Enter the email you sign in with.',
          field: true,
        ),
      );
      return;
    }
    state = const PasswordResetAsking(sending: true);
    try {
      await ref.read(passwordResetRepositoryProvider).requestLink(typed);
      if (ref.mounted) state = PasswordResetSent(typed);
    } on PasswordResetRefusal catch (r) {
      if (ref.mounted) state = PasswordResetAsking(refusal: r);
    }
  }

  /// "Did not get it? Send it again".
  Future<void> resend() async {
    final PasswordResetState now = state;
    if (now is! PasswordResetSent || now.resending) return;
    state = PasswordResetSent(now.email, resending: true);
    try {
      await ref.read(passwordResetRepositoryProvider).requestLink(now.email);
      if (ref.mounted) state = PasswordResetSent(now.email, resent: true);
    } on PasswordResetRefusal catch (r) {
      if (ref.mounted) state = PasswordResetSent(now.email, refusal: r);
    }
  }

  /// Back to the form, to use another email.
  void edit() => state = const PasswordResetAsking();
}
