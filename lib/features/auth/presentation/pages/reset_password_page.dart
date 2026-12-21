import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/password_reset_controller.dart';
import '../../domain/password_reset.dart';
import '../widgets/auth_parts.dart';

/// "Forgot password?" in the app (LandingAuthReset's first two states; the
/// live web's words). The link itself opens the web's set-new-password page
/// — the app has no app links — so "Set a new password", "changed" and
/// "expired" stay on the web.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({this.initialEmail = '', super.key});

  /// What was typed on Sign in, carried over.
  final String initialEmail;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail.trim(),
  );

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  PasswordResetController get _controller =>
      ref.read(passwordResetControllerProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final PasswordResetState state = ref.watch(passwordResetControllerProvider);
    void back() => Navigator.of(context).maybePop();
    return LandingScaffold(
      header: AuthBackHeader(onBack: back),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        children: switch (state) {
          PasswordResetAsking() => _asking(state),
          PasswordResetSent() => _sent(state, back),
        },
      ),
    );
  }

  List<Widget> _asking(PasswordResetAsking s) {
    final PasswordResetRefusal? r = s.refusal;
    return <Widget>[
      const AuthTitle('Reset your password'),
      const SizedBox(height: 10),
      Text(
        'Type the email you sign in with. We send a link to set a new '
        'password.',
        style: LandingType.body(16, lineHeight: 24, color: LandingColors.ink62),
      ),
      const SizedBox(height: 24),
      if (r != null && !r.field) ...<Widget>[
        AuthNotice(
          notice: AuthNoticeData(
            r == PasswordResetRefusal.offline
                ? AuthNoticeKind.offline
                : AuthNoticeKind.error,
            r.title,
            body: r.detail,
          ),
        ),
        const SizedBox(height: 16),
      ],
      AuthField(
        label: 'Email address',
        icon: AuthFieldIcon.email,
        controller: _email,
        placeholder: 'you@example.com',
        error: r != null && r.field ? r.detail : null,
        invalid: r != null && r.field,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.send,
        autofillHints: const <String>[AutofillHints.email],
        autocorrect: false,
        onSubmitted: (_) => _controller.send(_email.text),
      ),
      const SizedBox(height: 20),
      AuthPrimaryPill(
        label: 'Send reset link',
        busy: s.sending,
        onPressed: s.sending ? null : () => _controller.send(_email.text),
      ),
    ];
  }

  List<Widget> _sent(PasswordResetSent s, VoidCallback back) {
    final PasswordResetRefusal? r = s.refusal;
    return <Widget>[
      const AuthTitle('Check your email'),
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        child: Text(
          'If an account uses ${s.email}, we have sent it a link to set a new '
          'password. The link works for 30 minutes.',
          style: LandingType.body(
            16,
            lineHeight: 24,
            color: LandingColors.ink62,
          ),
        ),
      ),
      const SizedBox(height: 24),
      if (r != null) ...<Widget>[
        AuthNotice(
          notice: AuthNoticeData(
            r == PasswordResetRefusal.offline
                ? AuthNoticeKind.offline
                : AuthNoticeKind.error,
            r.title,
            body: r.detail,
          ),
        ),
        const SizedBox(height: 16),
      ],
      AuthPrimaryPill(label: 'Back to sign in', onPressed: back),
      const SizedBox(height: 8),
      Center(
        child: AuthQuietLink(
          label: 'Did not get it? Send it again',
          busy: s.resending,
          onPressed: s.resending ? null : _controller.resend,
        ),
      ),
      if (s.resent && r == null)
        Semantics(
          liveRegion: true,
          child: Text(
            'Sent again.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              13,
              height: 1.5,
              color: LandingColors.ink62,
            ),
          ),
        ),
    ];
  }
}
